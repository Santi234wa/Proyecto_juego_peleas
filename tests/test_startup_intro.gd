extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok: failures+=1
func wait(seconds: float) -> void: await create_timer(seconds,true,false,true).timeout
func spawn_intro() -> Node:
	var node = load("res://scenes/cinematics/intro_cinematic.tscn").instantiate()
	root.add_child(node)
	current_scene=node
	return node
func run() -> void:
	root.size=Vector2i(1152,648)
	var story=root.get_node("StoryManager")
	var before=[story.current_chapter_index,story.decisions.duplicate(true),story.unlocked_endings.duplicate(),story.is_completed]
	var save=root.get_node("SaveManager")
	var save_before=FileAccess.get_file_as_bytes(save.save_path) if FileAccess.file_exists(save.save_path) else PackedByteArray()
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://scenes/cinematics/intro_cinematic.tscn","Project boots into opening")
	var intro=spawn_intro()
	var checkpoints := [
		[1.70, "01_grieta_dimensional"],
		[4.60, "02_valle_del_fin"],
		[8.20, "03_torneo"],
		[10.80, "04_goku_vs_madara"],
		[15.40, "05_colision_energia"],
		[18.60, "06_shenlong"],
		[21.20, "07_logo"]
	]
	for entry in checkpoints:
		intro.timeline.seek(entry[0],true)
		await wait(0.05)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://intro_"+entry[1]+".png")
	intro.timeline.seek(0,true)
	var start=Time.get_ticks_msec()
	await wait(24.8)
	check(not is_instance_valid(intro),"Full opening frees its scene")
	check(current_scene.scene_file_path=="res://scenes/ui/main_menu.tscn","Full opening reaches main menu")
	check(Time.get_ticks_msec()-start>=23500,"Full timeline plays at real duration")
	if DisplayServer.get_name()!="headless":
		await wait(0.45)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://intro_08_menu_principal.png")
	current_scene.free()
	for phase in [1.0, 5.2, 8.2, 11.2, 15.6, 22.8]:
		intro=spawn_intro()
		intro.timeline.seek(phase,true)
		await wait(0.05)
		intro._update_skip(0.3,true)
		intro._update_skip(0.1,false)
		check(intro.hold==0,"Releasing Enter cancels skip")
		intro._update_skip(0.59,true)
		check(not intro.leaving,"Short press cannot skip")
		intro._update_skip(0.02,true)
		intro.finish()
		await wait(0.7)
		check(not is_instance_valid(intro),"Skip phase %.1f cleans intro"%phase)
		check(current_scene.scene_file_path=="res://scenes/ui/main_menu.tscn","Skip phase %.1f reaches menu"%phase)
		check(current_scene.is_processing_input() and current_scene.is_processing_unhandled_input(),"Menu input restored")
		var index: int=current_scene._current_index
		current_scene._navigate_vertical(1)
		check(current_scene._current_index!=index,"Menu navigates after skip")
		check(root.get_child_count()==7,"Only six autoloads and one menu remain")
		current_scene.free()
	intro=spawn_intro()
	for dimensions in [Vector2i(960,540),Vector2i(1920,1080),Vector2i(1024,768)]:
		root.size=dimensions
		await wait(0.05)
		check(is_equal_approx(intro.art.scale.x,intro.art.scale.y),"Uniform fit %s"%dimensions)
	intro.free()
	var menu=load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await wait(0.1)
	check(root.find_children("IntroCinematic","",true,false).is_empty(),"Returning directly to menu never replays intro")
	check(before==[story.current_chapter_index,story.decisions,story.unlocked_endings,story.is_completed],"Story state unchanged")
	var save_after=FileAccess.get_file_as_bytes(save.save_path) if FileAccess.file_exists(save.save_path) else PackedByteArray()
	check(save_before==save_after,"Save bytes unchanged")
	check(not paused and Engine.time_scale==1,"No pause or slow motion left behind")
	print("STARTUP INTRO failures=",failures)
	quit(failures)
