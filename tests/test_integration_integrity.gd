extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok: failures += 1
func scan(path: String) -> void:
	for file in DirAccess.get_files_at(path):
		if file.get_extension() in ["tscn","tres","gd"]:
			var resource := load(path.path_join(file))
			check(resource != null,"Load "+path.path_join(file))
	for folder in DirAccess.get_directories_at(path): scan(path.path_join(folder))
func run() -> void:
	for singleton in ["GameData","SaveManager","CharacterFactory","InputManager","StoryManager"]:
		check(root.has_node(singleton),"Autoload "+singleton)
	for path in ["res://scenes","res://resources","res://scripts"]: scan(path)
	for fighter in ["goku","naruto","madara","vegetto"]:
		var texture = load("res://assets/ui/ultimates/cutin_%s.jpg" % fighter)
		check(texture is Texture2D and texture.get_width()>0,"Cut-in "+fighter)
	var data = root.get_node("GameData")
	data.current_mode = data.GameMode.LOCAL
	for path in ["res://scenes/ui/main_menu.tscn","res://scenes/ui/character_select.tscn","res://scenes/ui/map_select.tscn","res://scenes/ui/shop.tscn","res://scenes/maps/valle_del_fin.tscn","res://scenes/maps/torneo.tscn","res://scenes/maps/dimension_ecos.tscn"]:
		if not ResourceLoader.exists(path):
			check(false,"Missing scene "+path)
			continue
		var scene = load(path).instantiate()
		root.add_child(scene)
		current_scene=scene
		for i in range(8): await process_frame
		check(is_instance_valid(scene),"Open "+path)
		scene.free()
		paused=false
		Engine.time_scale=1.0
	print("INTEGRITY failures=",failures)
	quit(failures)
