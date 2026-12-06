extends "res://scripts/ui/admin_visual_layout.gd"
var service := preload("res://scripts/storage/admin_service.gd").new()
var selected_id := ""
var section := 0

func _ready() -> void:
	if not service.open(SaveManager.database):
		printerr(service.error)
		get_tree().quit(1)
		return
	DisplayServer.window_set_title("ECOS · Administración local")
	setup("ADMINISTRACIÓN DE ECOS")
	var navigation := VBoxContainer.new()
	place(navigation,Rect2(15,96,175,255))
	for i in 5:
		navigation_buttons.append(button(navigation,["⌂  Resumen","♟  Jugadores","◆  Desbloqueos","▣  Tienda","▤  Auditoría"][i],show_section.bind(i)))
	var exit_button := button(canvas,"⏻  Cerrar panel",func(): get_tree().quit())
	exit_button.position = Vector2(15,338)
	exit_button.size = Vector2(175,34)
	show_section(0)

func show_section(index: int) -> void:
	clear_column()
	section = index
	navigation_selected(index)
	animate_section()
	notice.text = "Cuenta Windows autorizada · Respaldos automáticos"
	match section:
		0:
			line(column,"RESUMEN GENERAL",GOLD,22)
			var metrics := HBoxContainer.new()
			metrics.add_theme_constant_override("separation",8)
			column.add_child(metrics)
			for row in service.rows("SELECT count(*) AS total FROM profiles"):
				metric(metrics,"Perfiles",str(row.total),BLUE)
			for row in service.rows("SELECT count(*) AS total FROM matches"):
				metric(metrics,"Partidas",str(row.total),ORANGE)
			for row in service.rows("SELECT SUM(CASE WHEN metric='wins' THEN value ELSE 0 END) AS wins,SUM(CASE WHEN metric='losses' THEN value ELSE 0 END) AS losses FROM statistics"):
				metric(metrics,"Victorias J1",str(int(row.wins) if row.wins!=null else 0),GOLD)
				metric(metrics,"Derrotas J1",str(int(row.losses) if row.losses!=null else 0),Color("#bc7fff"))
			for row in service.rows("SELECT count(*) AS total FROM admin_audit"):
				metric(metrics,"Cambios",str(row.total),BLUE)
			var middle := HBoxContainer.new()
			middle.add_theme_constant_override("separation",12)
			column.add_child(middle)
			var activity := surface(middle,"◷  Actividad reciente",ORANGE)
			activity.get_parent().custom_minimum_size.x = 385
			var events := service.rows("SELECT * FROM admin_audit ORDER BY id DESC LIMIT 100")
			for i in mini(events.size(),2):
				var event: Dictionary = events[i]
				var names := {"create":"Perfil creado","edit":"Perfil modificado","grant":"Desbloqueo concedido","revoke":"Concesión revocada","catalog":"Producto actualizado","delete":"Perfil eliminado"}
				line(activity,names.get(event.operation,event.operation)+" · "+str(event.item)+"  "+str(event.created_at).right(8),Color.WHITE,13)
			if events.is_empty(): line(activity,"Sin actividad registrada",MUTED,14)
			button(activity,"Ver auditoría completa  ›",show_section.bind(4))
			var distribution := surface(middle,"Avatares de perfiles")
			var chart := preload("res://scripts/ui/admin_avatar_chart.gd").new()
			chart.custom_minimum_size = Vector2(266,90)
			for profile in service.rows("SELECT p.*,w.coins FROM profiles p LEFT JOIN wallets w ON w.profile_id=p.id ORDER BY p.name"):
				chart.distribution[profile.avatar] = int(chart.distribution.get(profile.avatar,0))+1
			distribution.add_child(chart)
			var bottom := HBoxContainer.new()
			bottom.add_theme_constant_override("separation",12)
			column.add_child(bottom)
			var system := surface(bottom,"Estado del sistema")
			line(system,"● SQLite conectada" if service.repo.db else "SQLite sin conexión",BLUE,13)
			line(system,"● Cuenta local verificada" if service.authorized() else "Autorización pendiente",GOLD,13)
			var backups: String = service.repo.path.get_base_dir().path_join("admin_backups")
			var found := DirAccess.dir_exists_absolute(backups) and not DirAccess.get_files_at(backups).is_empty()
			line(system,"Respaldos · Copias disponibles" if found else "Respaldos · Se crean al confirmar cambios",MUTED,12)
			var info := surface(bottom,"Información de la base")
			var file := FileAccess.open(service.repo.path,FileAccess.READ)
			line(info,"ecos.sqlite · %d KB" % (file.get_length()/1024) if file else "Archivo no disponible",BLUE,14)
			var version := str(ProjectSettings.get_setting("application/config/version",""))
			line(info,"Versión · "+(version if not version.is_empty() else "Sin publicar"),MUTED,12)
			line(info,"Ubicación · Datos persistentes de Godot",MUTED,12)
		1:
			line(column,"JUGADORES",GOLD,24)
			for row in service.rows("SELECT p.*,w.coins FROM profiles p LEFT JOIN wallets w ON w.profile_id=p.id ORDER BY p.name"):
				var snapshot := ConfigFile.new()
				var loaded: Error = service.repo.read_profile(row.id,snapshot)
				var chapter := str(snapshot.get_value("story","ecos_chapter_index",1)) if loaded==OK else "Sin datos"
				var card := surface(column,"",BLUE)
				var original_column := column
				column = card
				button(column,"%s   ›   EDITAR" % row.name,profile_form.bind(row))
				line(column,"Avatar · %s     /     Historia · %s de 6     /     %d monedas" % [row.avatar,chapter,row.coins],MUTED,13)
				column = original_column
			button(column,"＋ Crear perfil",profile_form.bind({}))
		2: unlocks()
		3: catalog()
		4:
			line(column,"HISTORIAL ADMINISTRATIVO",GOLD,24)
			for row in service.rows("SELECT * FROM admin_audit ORDER BY id DESC LIMIT 100"):
				var entry := surface(column,"%s   ·   %s" % [row.created_at,row.operation],ORANGE)
				line(entry,"Destino · %s  /  %s" % [row.target,row.item],BLUE,13)
				line(entry,"%s → %s" % [row.previous,row.value],MUTED,13)
				line(entry,"Cambio confirmado · Cuenta Windows propietaria",Color.WHITE,12)
			if column.get_child_count()==1: line(column,"Sin operaciones registradas.")

func profile_form(row: Dictionary) -> void:
	clear_column()
	line(column,"CREAR PERFIL" if row.is_empty() else "EDITAR PERFIL",GOLD,24)
	line(column,"Nombre del jugador",MUTED,14)
	var name_ := LineEdit.new()
	name_.max_length = 20
	name_.text = row.get("name","")
	column.add_child(name_)
	line(column,"Avatar del perfil",MUTED,14)
	var avatar := choice(column,Profiles.AVATARS)
	avatar.select(maxi(0,Profiles.AVATARS.find(row.get("avatar","goku"))))
	if not row.is_empty():
		line(column,"Identificador · " + row.id,MUTED,14)
		for stat in service.rows("SELECT metric,value FROM statistics WHERE profile_id=?",[row.id]):
			line(column,"%s · %s" % [stat.metric,stat.value])
	button(column,"Guardar cambios",func():
		var ok := not service.create(name_.text,Profiles.AVATARS[avatar.selected]).is_empty() if row.is_empty() else service.edit(row.id,name_.text,Profiles.AVATARS[avatar.selected])
		if ok: show_section(1)
		else: notice.text = service.error)
	if not row.is_empty():
		button(column,"Eliminar perfil…",func(): confirm("Eliminar «%s» y sus datos relacionados. Se conservará un respaldo completo." % row.name,func(): finish(service.delete(row.id,true))))
	button(column,"Volver",show_section.bind(1))

func picker() -> bool:
	var profiles := service.rows("SELECT id,name FROM profiles ORDER BY name")
	if profiles.is_empty():
		line(column,"Crea un perfil primero.")
		return false
	var ids := profiles.map(func(row): return row.id)
	if selected_id not in ids: selected_id = ids[0]
	line(column,"SELECCIONAR JUGADOR",BLUE,15)
	var selector := choice(column,profiles.map(func(row): return row.name))
	selector.select(ids.find(selected_id))
	selector.item_selected.connect(func(i: int): selected_id = ids[i]; show_section(2))
	return true

func unlocks() -> void:
	line(column,"DESBLOQUEOS",GOLD,24)
	if not picker(): return
	var product_grid := GridContainer.new()
	product_grid.columns = 2
	product_grid.add_theme_constant_override("h_separation",12)
	column.add_child(product_grid)
	for item in service.rows("SELECT * FROM shop_products"):
		var original_column := column
		column = surface(product_grid,item.name,BLUE)
		var id: String = item.id
		var owned := not service.rows("SELECT 1 FROM unlocks WHERE profile_id=? AND category='shop/owned' AND resource_id=?",[selected_id,id]).is_empty()
		line(column,"Ya desbloqueado" if owned else "Disponible para concesión",BLUE,15)
		line(column,"En desarrollo · Aún no jugable",MUTED,15)
		button(column,"CONCEDER GRATIS",func(): confirm("Conceder %s. Las monedas se conservarán." % item.name,func(): finish(service.entitlement(selected_id,id,true,true)))).disabled = owned
		var grant := not service.rows("SELECT 1 FROM admin_grants WHERE profile_id=? AND product_id=?",[selected_id,id]).is_empty()
		if grant:
			button(column,"Revocar concesión…",func(): confirm("Revocar la concesión de "+item.name,func(): finish(service.entitlement(selected_id,id,false,true))))

		column = original_column

func catalog() -> void:
	line(column,"TIENDA",GOLD,24)
	var product_grid := GridContainer.new()
	product_grid.columns = 2
	product_grid.add_theme_constant_override("h_separation",12)
	column.add_child(product_grid)
	for item in service.rows("SELECT * FROM shop_products ORDER BY id"):
		var original_column := column
		column = surface(product_grid,item.name,ORANGE)
		var product: String = item.id
		
		line(column,"%s · %s · En desarrollo\nRequiere monedas o concesión administrativa" % [product,item.kind],MUTED,14)
		line(column,"Precio en monedas",MUTED,14)
		var price := SpinBox.new()
		price.min_value = 0
		price.max_value = 100000
		price.value = item.price
		column.add_child(price)
		var enabled := CheckBox.new()
		enabled.text = "Producto disponible"
		enabled.button_pressed = bool(item.enabled)
		column.add_child(enabled)
		button(column,"Aplicar…",func(): confirm("Actualizar precio y disponibilidad de "+item.name,func(): finish(service.catalog(product,int(price.value),enabled.button_pressed,true))))
		button(column,"Restaurar último cambio…",func():
			var history := service.rows("SELECT previous FROM admin_audit WHERE operation='catalog' AND item=? ORDER BY id DESC LIMIT 1",[product])
			if history.is_empty(): notice.text = "Sin cambios anteriores."
			else:
				var old = JSON.parse_string(history[0].previous)
				confirm("Restaurar el precio y disponibilidad anteriores.",func(): finish(service.catalog(product,int(old.price),bool(old.enabled),true))))
		var owners := service.rows("SELECT p.name FROM profiles p JOIN unlocks u ON u.profile_id=p.id WHERE u.category='shop/owned' AND u.resource_id=?",[product])
		line(column,"Propietarios · "+(", ".join(owners.map(func(owner): return owner.name)) if not owners.is_empty() else "Ninguno"),MUTED,14)

		column = original_column

func finish(ok: bool) -> void:
	if ok:
		show_section(section)
		notice.text = "Cambio guardado · Auditoría y respaldo registrados"
	else: notice.text = service.error if not service.error.is_empty() else "Operación rechazada."

func confirm(message: String, action: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Confirmar operación administrativa"
	dialog.dialog_text = message
	add_child(dialog)
	dialog.confirmed.connect(action)
	dialog.visibility_changed.connect(func(): if not dialog.visible: dialog.queue_free())
	dialog.popup_centered()
