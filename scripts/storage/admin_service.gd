extends RefCounted
## Local development operations. All public mutations require authorization.
var repo: RefCounted
var actor := ""
var error := ""
var backup_path := ""

func sid() -> String:
	var output := []
	if OS.execute("whoami",["/user","/fo","csv","/nh"],output)!=0: return ""
	var found := RegEx.create_from_string("S-1-[0-9-]+").search(str(output[0]))
	return found.get_string() if found else ""

func authorized() -> bool:
	if not OS.has_feature("editor") or "--ecos-manager" not in OS.get_cmdline_user_args(): return false
	var config := ConfigFile.new()
	if config.load("user://admin_access.cfg")!=OK: return false
	var identity := sid()
	if identity.is_empty() or identity!=str(config.get_value("owner","sid","")): return false
	actor = identity
	return true

func open(database: RefCounted) -> bool:
	if not authorized():
		error = "Acceso restringido a la cuenta Windows autorizada."
		return false
	repo = database
	return repo.open()

func rows(sql: String, params := []) -> Array:
	if not authorized() or not repo: return []
	return repo.db.query_result if repo.query(sql,params) else []

func backup() -> bool:
	if not authorized() or not repo: return false
	var directory: String = repo.path.get_base_dir().path_join("admin_backups")
	if DirAccess.make_dir_recursive_absolute(directory)!=OK: return false
	backup_path = directory.path_join("ecos_"+str(Time.get_ticks_usec())+"_"+Crypto.new().generate_random_bytes(4).hex_encode()+".sqlite")
	return repo.query("VACUUM INTO ?",[ProjectSettings.globalize_path(backup_path)])

func transaction(statements: Array, operation: String, target: String, item: String, previous, value) -> bool:
	if not authorized() or not repo: return false
	if not backup():
		error = "No se pudo crear el respaldo. Operación cancelada."
		return false
	if not repo.query("BEGIN IMMEDIATE"): return false
	var success := true
	for statement in statements:
		if success: success = repo.query(statement[0],statement[1])
	if success:
		success = repo.query("INSERT INTO admin_audit(operation,target,item,previous,value,created_at,actor) VALUES(?,?,?,?,?,?,?)",[operation,target,item,JSON.stringify(previous),JSON.stringify(value),Time.get_datetime_string_from_system(true),actor])
	if success: success = repo.query("COMMIT")
	if not success:
		repo.query("ROLLBACK")
		error = "La operación se revirtió."
	return success

func profile_valid(name_: String, avatar: String, except_id := "") -> bool:
	if not authorized(): return false
	if not Profiles.valid_name(name_) or avatar not in Profiles.AVATARS:
		error = "Usa de 2 a 20 letras, espacios o guiones, sin números. Elige un avatar válido."
		return false
	for profile in rows("SELECT id,name FROM profiles"):
		if profile.id!=except_id and str(profile.name).to_lower()==name_.to_lower():
			error = "Ese nombre ya existe."
			return false
	return true

func create(name_: String, avatar: String) -> String:
	name_ = name_.strip_edges()
	if not profile_valid(name_,avatar): return ""
	var id := Crypto.new().generate_random_bytes(16).hex_encode()
	return id if transaction([
		["INSERT INTO profiles(id,name,avatar) VALUES(?,?,?)",[id,name_,avatar]],
		["INSERT INTO wallets VALUES(?,0)",[id]]
	],"create",id,"profile",null,{"name":name_,"avatar":avatar}) else ""

func edit(id: String, name_: String, avatar: String) -> bool:
	name_ = name_.strip_edges()
	if not profile_valid(name_,avatar,id): return false
	var old := rows("SELECT * FROM profiles WHERE id=?",[id])
	if old.is_empty(): return false
	return transaction([["UPDATE profiles SET name=?,avatar=?,revision=revision+1 WHERE id=?",[name_,avatar,id]]],"edit",id,"profile",old[0],{"name":name_,"avatar":avatar})

func delete(id: String, confirmed: bool) -> bool:
	if not authorized() or not confirmed: return false
	if id==Profiles.remembered() or id==Profiles.active:
		error = "Este perfil está activo o fue el último usado. Cambia de perfil en el juego antes de eliminarlo."
		return false
	var old := rows("SELECT * FROM profiles WHERE id=?",[id])
	if old.is_empty(): return false
	var statements := []
	for table in ["imports","coin_movements","matches"]:
		statements.append(["DELETE FROM "+table+" WHERE profile_id=?",[id]])
	statements.append(["DELETE FROM profiles WHERE id=?",[id]])
	statements.append(["INSERT INTO deleted_profiles VALUES(?,?)",[id,Time.get_datetime_string_from_system(true)]])
	return transaction(statements,"delete",id,"profile",old[0],null)

func entitlement(id: String, product: String, grant: bool, confirmed: bool) -> bool:
	if not authorized() or not confirmed: return false
	if rows("SELECT id FROM profiles WHERE id=?",[id]).is_empty(): return false
	if rows("SELECT id FROM shop_products WHERE id=?",[product]).is_empty(): return false
	var owned := not rows("SELECT 1 FROM unlocks WHERE profile_id=? AND category='shop/owned' AND resource_id=?",[id,product]).is_empty()
	var administrative := not rows("SELECT 1 FROM admin_grants WHERE profile_id=? AND product_id=?",[id,product]).is_empty()
	if grant and owned:
		error = "Ya desbloqueado."
		return false
	if not grant and (not owned or not administrative):
		error = "Solo se revocan concesiones administrativas registradas."
		return false
	var statements := [["UPDATE profiles SET revision=revision+1 WHERE id=?",[id]]]
	if grant:
		statements.append(["INSERT INTO unlocks VALUES(?,'shop/owned',?)",[id,product]])
		statements.append(["INSERT INTO admin_grants VALUES(?,?)",[id,product]])
	else:
		statements.append(["DELETE FROM unlocks WHERE profile_id=? AND category='shop/owned' AND resource_id=?",[id,product]])
		statements.append(["DELETE FROM admin_grants WHERE profile_id=? AND product_id=?",[id,product]])
	return transaction(statements,"grant" if grant else "revoke",id,product,owned,grant)

func catalog(product: String, price: int, enabled: bool, confirmed: bool) -> bool:
	if not authorized() or not confirmed or price<0: return false
	var previous := rows("SELECT * FROM shop_products WHERE id=?",[product])
	if previous.is_empty(): return false
	return transaction([["UPDATE shop_products SET price=?,enabled=? WHERE id=?",[price,int(enabled),product]]],"catalog","shop",product,previous[0],{"price":price,"enabled":enabled})

