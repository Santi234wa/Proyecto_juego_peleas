extends Node

var failures := 0
var output := ""
var original := ""

func check(value: bool, title: String) -> void:
	print("PASS " if value else "FAIL ", title)
	if not value: failures += 1

func screenshot(name_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(output.path_join(name_ + ".png")) == OK,"Captura " + name_)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if "--verify-restart" in OS.get_cmdline_user_args():
		var last := Profiles.remembered()
		check(Profiles.prepare() and Profiles.choose(last), "Reabrir el perfil tras reiniciar Godot")
		check(SaveManager.get_total_coins()==100 and SaveManager.owns_shop_character("goku_ui"), "Recuperar saldo y compra")
		var login = load(Profiles.LOGIN).instantiate()
		add_child(login)
		var tree := get_tree()
		if tree.current_scene == self:
			tree.current_scene = null
		login.enter(last)
		await tree.scene_changed
		check(get_tree().current_scene.scene_file_path==Profiles.MENU,"Entrada desde el selector al menú")
		get_tree().quit(failures)
		return
	# Tests must use a fresh disposable user-data directory.
	if FileAccess.file_exists(SaveManager.DEFAULT_SAVE_PATH) or DirAccess.dir_exists_absolute(Profiles.ROOT):
		push_error("Se requiere un directorio user:// de prueba vacío.")
		get_tree().quit(1)
		return
	output = "user://captures"
	DirAccess.make_dir_recursive_absolute(output)
	var legacy := ConfigFile.new()
	legacy.set_value("economy","total_coins",755)
	legacy.set_value("story","ecos_chapter_index",3)
	legacy.set_value("rival","matches",5)
	legacy.save(SaveManager.DEFAULT_SAVE_PATH)
	original = FileAccess.get_sha256(SaveManager.DEFAULT_SAVE_PATH)
	check(Profiles.prepare() and Profiles.prepare(),"Migración repetible")
	check(FileAccess.get_sha256(Profiles.ROOT.path_join("original.bak")) == original,"Respaldo exacto")
	check(Profiles.choose("legacy") and SaveManager.get_total_coins()==755 and StoryManager.current_chapter_index==3,"Perfil migrado")
	check(not Profiles.create_profile("../escape","goku"),"Validación de nombre")
	check(not Profiles.create_profile("1234","goku"),"Rechazar nombre numérico")
	check(not Profiles.create_profile("Astra7","goku"),"Rechazar números mezclados con letras")
	check(not Profiles.create_profile("Astra٧","goku"),"Rechazar dígitos Unicode")
	check(Profiles.valid_name("José Ángel"),"Aceptar letras con tildes y espacios")
	check(Profiles.create_profile("Astra","vegetto"),"Crear perfil")
	var id := Profiles.active
	check(not Profiles.edit_identity("Astra2","vegetto"),"Rechazar números al editar un perfil")
	check(Profiles.edit_identity("Astra", "vegetto"),"Editar identidad del perfil")
	SaveManager.grant_reward("chapter_01",700)
	SaveManager.purchase_character("goku_ui")
	Profiles.volume(0.35)
	SaveManager.save_ecos_progress(2,[{"option":"A"}],[],false)
	Profiles._record_result("player1")
	check(Profiles.choose("guest") and SaveManager.get_total_coins()==0 and not SaveManager.owns_shop_character("goku_ui"),"Invitado independiente")
	check(Profiles.choose(id) and SaveManager.get_total_coins()==100 and SaveManager.owns_shop_character("goku_ui"),"Monedas y compras separadas")
	check(Profiles.remembered()==id and StoryManager.current_chapter_index==2 and SaveManager.get_ecos_decisions().size()==1,"Selección y narrativa")
	check(is_equal_approx(AudioManager.get_bus_volume("Master"),0.35) and Profiles.data().get_value("stats","wins",0)==1,"Preferencias y estadísticas")
	check(not Profiles.choose("../save_data"),"Rutas restringidas")
	var hash_before := FileAccess.get_sha256(SaveManager.save_path)
	var screen := load(Profiles.LOGIN).instantiate() as Control
	add_child(screen)
	await screenshot("perfiles")
	screen.free()
	if OS.get_cmdline_user_args().has("--ecos-admin"):
		check(Profiles.can_admin(),"Permiso de desarrollo explícito")
		var panel := load(Profiles.ADMIN).instantiate() as Control
		add_child(panel)
		await screenshot("administracion")
		for i in 7:
			panel.display(i)
		check(Profiles.testing and SaveManager.save_path.begins_with("user://ecos_lab/"),"Panel en copia")
		SaveManager.grant_reward("",600)
		panel.buy("vegetto_blue")
		check(SaveManager.owns_shop_character("vegetto_blue"),"Compra simulada")
		check(Profiles.reset_test_memory(),"Respaldo y reinicio de IA de prueba")
		panel.prototype.max_health = 1
		check(load("res://resources/characters/goku.tres").max_health==154,"Prototipo separado")
		var tree := get_tree()
		tree.current_scene = null
		panel.seconds = 45
		panel.trial()
		await tree.scene_changed
		for frame in 3:
			await tree.process_frame
		var arena := tree.current_scene as CombatStage
		check(arena.player1.data.max_health == 1 and arena.player2.data.id == "naruto","Combate con balance temporal")
		var timers := arena.find_children("*","RoundTimerUI",true,false)
		check(not timers.is_empty() and timers[0].round_time == 45,"Reloj de prueba en HUD")
		panel.try_chapter("chapter_02")
		await tree.scene_changed
		check(GameData.current_mode == GameData.GameMode.STORY and StoryManager.current_chapter_index == 2,"Capítulo ejecutado en el laboratorio")
		arena = null
		tree.current_scene.free()
		panel.free()
		Profiles.end_test()
		check(FileAccess.get_sha256(SaveManager.save_path)==hash_before,"Perfil intacto tras pruebas")
	else:
		check(not Profiles.can_admin() and not Profiles.begin_test() and not Profiles.reset_test_memory(),"Acciones administrativas rechazadas")
	check(FileAccess.get_sha256(SaveManager.DEFAULT_SAVE_PATH)==original,"Original intacto")
	print("PROFILE failures=",failures)
	get_tree().quit(failures)
