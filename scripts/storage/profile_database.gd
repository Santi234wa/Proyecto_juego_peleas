extends RefCounted
## One transactional relational store per OS user-data directory.
const PATH := "user://ecos.sqlite"
var db: Object
var path := PATH

func query(sql: String, bindings: Array = []) -> bool:
	if not db: return false
	if not db.query_with_bindings(sql,bindings):
		push_error("SQLite: " + str(db.error_message))
		return false
	return true

func open() -> bool:
	if db: return true
	if not ClassDB.class_exists("SQLite"): return false
	db = ClassDB.instantiate("SQLite")
	db.path = path
	db.foreign_keys = true
	db.verbosity_level = 0
	if not db.open_db():
		db = null
		return false
	if not query("PRAGMA user_version"):
		close()
		return false
	var schema_version := int(db.query_result[0].user_version)
	if schema_version > 2:
		close()
		return false
	if schema_version == 1:
		var backup_dir := path.get_base_dir().path_join("admin_backups")
		if DirAccess.make_dir_recursive_absolute(backup_dir)!=OK or not query("VACUUM INTO ?",[ProjectSettings.globalize_path(backup_dir.path_join("before_schema_2_"+str(Time.get_ticks_usec())+".sqlite"))]):
			close()
			return false
	var schema := [
		"PRAGMA busy_timeout=3000",
		"CREATE TABLE IF NOT EXISTS profiles (id TEXT PRIMARY KEY, name TEXT NOT NULL, avatar TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0)",
		"CREATE TABLE IF NOT EXISTS wallets (profile_id TEXT PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE, coins INTEGER NOT NULL CHECK(coins>=0))",
		"CREATE TABLE IF NOT EXISTS profile_values (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, section TEXT, key TEXT, value BLOB NOT NULL, PRIMARY KEY(profile_id,section,key))",
		"CREATE TABLE IF NOT EXISTS statistics (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, metric TEXT, value REAL NOT NULL, PRIMARY KEY(profile_id,metric))",
		"CREATE TABLE IF NOT EXISTS unlocks (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, category TEXT, resource_id TEXT, PRIMARY KEY(profile_id,category,resource_id))",
		"CREATE TABLE IF NOT EXISTS chapter_rewards (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, chapter_id TEXT, claimed INTEGER NOT NULL CHECK(claimed IN (0,1)), PRIMARY KEY(profile_id,chapter_id))",
		"CREATE TABLE IF NOT EXISTS coin_movements (id INTEGER PRIMARY KEY, profile_id TEXT NOT NULL REFERENCES profiles(id), delta INTEGER NOT NULL, balance INTEGER NOT NULL CHECK(balance>=0), created_at TEXT NOT NULL)",
		"CREATE TABLE IF NOT EXISTS matches (id TEXT PRIMARY KEY, profile_id TEXT NOT NULL REFERENCES profiles(id), mode TEXT NOT NULL, fighter TEXT NOT NULL, winner TEXT NOT NULL, duration REAL, played_at TEXT NOT NULL)",
		"CREATE TABLE IF NOT EXISTS imports (profile_id TEXT PRIMARY KEY REFERENCES profiles(id), source_hash TEXT NOT NULL, backup_path TEXT NOT NULL)",
		"CREATE TABLE IF NOT EXISTS shop_products (id TEXT PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL, price INTEGER NOT NULL CHECK(price>=0), enabled INTEGER NOT NULL CHECK(enabled IN (0,1)), playable INTEGER NOT NULL DEFAULT 0)",
		"INSERT OR IGNORE INTO shop_products VALUES('goku_ui','Goku · Ultra Instinto','Forma',600,1,0)",
		"INSERT OR IGNORE INTO shop_products VALUES('vegetto_blue','Vegetto · Blue','Forma',600,1,0)",
		"CREATE TABLE IF NOT EXISTS admin_audit (id INTEGER PRIMARY KEY, operation TEXT NOT NULL, target TEXT NOT NULL, item TEXT NOT NULL, previous TEXT, value TEXT, created_at TEXT NOT NULL, actor TEXT NOT NULL)",
		"CREATE TABLE IF NOT EXISTS admin_grants (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, product_id TEXT REFERENCES shop_products(id), PRIMARY KEY(profile_id,product_id))",
		"CREATE TABLE IF NOT EXISTS deleted_profiles (id TEXT PRIMARY KEY, deleted_at TEXT NOT NULL)",
		"PRAGMA user_version=2"]
	for statement in schema:
		if not query(statement):
			db.close_db()
			db = null
			return false
	return true

func revision(id: String) -> int:
	if not open() or not query("SELECT revision FROM profiles WHERE id=?",[id]): return -2
	return int(db.query_result[0].revision) if not db.query_result.is_empty() else -1

func read_profile(id: String, cfg: ConfigFile) -> Error:
	if open() and query("SELECT id FROM deleted_profiles WHERE id=?",[id]) and not db.query_result.is_empty():
		return ERR_FILE_NOT_FOUND
	var version := revision(id)
	if version < 0: return ERR_FILE_NOT_FOUND if version == -1 else ERR_CANT_OPEN
	if not query("SELECT * FROM profiles WHERE id=?",[id]): return ERR_FILE_CANT_READ
	cfg.set_value("profile","name",db.query_result[0].name)
	cfg.set_value("profile","avatar",db.query_result[0].avatar)
	if not query("SELECT section,key,value FROM profile_values WHERE profile_id=?",[id]): return ERR_FILE_CANT_READ
	for row in db.query_result:
		cfg.set_value(row.section,row.key,bytes_to_var(row.value))
	if not query("SELECT coins FROM wallets WHERE profile_id=?",[id]): return ERR_FILE_CANT_READ
	if not db.query_result.is_empty(): cfg.set_value("economy","total_coins",int(db.query_result[0].coins))
	if not query("SELECT metric,value FROM statistics WHERE profile_id=?",[id]): return ERR_FILE_CANT_READ
	for row in db.query_result: cfg.set_value("stats",row.metric,row.value if row.metric=="seconds" else int(row.value))
	if not query("SELECT chapter_id,claimed FROM chapter_rewards WHERE profile_id=?",[id]): return ERR_FILE_CANT_READ
	for row in db.query_result: cfg.set_value("rewards",row.chapter_id,bool(row.claimed))
	if not query("SELECT category,resource_id FROM unlocks WHERE profile_id=? ORDER BY rowid",[id]): return ERR_FILE_CANT_READ
	for row in db.query_result:
		var parts: PackedStringArray = row.category.split("/")
		var items = cfg.get_value(parts[0],parts[1],[])
		items.append(row.resource_id)
		cfg.set_value(parts[0],parts[1],items)
	if not query("SELECT * FROM matches WHERE profile_id=?",[id]): return ERR_FILE_CANT_READ
	for row in db.query_result:
		cfg.set_value("match_history",row.id,{"mode":row.mode,"fighter":row.fighter,"winner":row.winner,"duration":row.duration,"played_at":row.played_at})
	return OK

func write_profile(id: String, cfg: ConfigFile, expected: int, imported := {}, product := {}) -> Error:
	if not open() or not query("BEGIN IMMEDIATE"): return ERR_CANT_OPEN
	var success := revision(id) == expected
	if success and not product.is_empty():
		success = query("SELECT price,enabled FROM shop_products WHERE id=?",[product.id])
		success = success and not db.query_result.is_empty() and bool(db.query_result[0].enabled) and int(db.query_result[0].price)==int(product.price)
	var previous := 0
	if success and expected >= 0:
		success = query("SELECT coins FROM wallets WHERE profile_id=?",[id])
		if success and not db.query_result.is_empty(): previous = int(db.query_result[0].coins)
	if success:
		success = query("INSERT INTO profiles(id,name,avatar,revision) VALUES(?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,avatar=excluded.avatar,revision=excluded.revision",[id,cfg.get_value("profile","name","Invitado"),cfg.get_value("profile","avatar","goku"),expected+1])
	for table in ["wallets","profile_values","statistics","unlocks","chapter_rewards"]:
		if success: success = query("DELETE FROM "+table+" WHERE profile_id=?",[id])
	var balance := int(cfg.get_value("economy","total_coins",0))
	if success: success = query("INSERT INTO wallets VALUES(?,?)",[id,balance])
	for section in cfg.get_sections():
		for key in cfg.get_section_keys(section):
			if not success: break
			var value = cfg.get_value(section,key)
			if section=="profile" and key in ["name","avatar"]: continue
			if section=="economy" and key=="total_coins": continue
			if section=="stats" and (value is int or value is float):
				success = query("INSERT INTO statistics VALUES(?,?,?)",[id,key,value])
			elif section=="rewards":
				success = query("INSERT INTO chapter_rewards VALUES(?,?,?)",[id,key,int(bool(value))])
			elif section=="match_history":
				success = query("INSERT OR IGNORE INTO matches VALUES(?,?,?,?,?,?,?)",[key,id,value.mode,value.fighter,value.winner,value.duration,value.played_at])
			elif (section=="progress" and key in ["unlocked_characters","unlocked_maps"]) or (section=="shop" and key=="owned"):
				var empty = PackedStringArray() if value is PackedStringArray else []
				success = query("INSERT INTO profile_values VALUES(?,?,?,?)",[id,section,key,var_to_bytes(empty)])
				for item in value:
					if success: success = query("INSERT OR IGNORE INTO unlocks VALUES(?,?,?)",[id,section+"/"+key,item])
			else:
				success = query("INSERT INTO profile_values VALUES(?,?,?,?)",[id,section,key,var_to_bytes(value)])
	if success:
		success = query("DELETE FROM admin_grants WHERE profile_id=? AND NOT EXISTS (SELECT 1 FROM unlocks WHERE unlocks.profile_id=admin_grants.profile_id AND unlocks.category='shop/owned' AND unlocks.resource_id=admin_grants.product_id)",[id])
	if success and balance != previous:
		success = query("INSERT INTO coin_movements(profile_id,delta,balance,created_at) VALUES(?,?,?,?)",[id,balance-previous,balance,Time.get_datetime_string_from_system(true)])
	if success and not imported.is_empty():
		success = query("INSERT INTO imports VALUES(?,?,?)",[id,imported.hash,imported.backup])
	if success: success = query("COMMIT")
	if not success:
		query("ROLLBACK")
		return ERR_CANT_CREATE
	return OK

func close() -> void:
	if db:
		db.close_db()
		db = null
