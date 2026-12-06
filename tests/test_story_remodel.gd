extends Node
var folder := "user://story_captures"
func _ready() -> void: call_deferred("run")
func snap(name_: String) -> void:
	await get_tree().create_timer(0.2,true,false,true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(name_+".png"))
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	SaveManager.save_path = "user://story_test.cfg"
	var stage = load("res://scenes/story/story_stage.tscn").instantiate()
	add_child(stage)
	await get_tree().create_timer(2.5).timeout
	stage.dummy_instance.visible = true
	stage.manga.text_label.visible_characters = -1
	await snap("01_prologo")
	assert(not stage.goku_instance.is_physics_processing() and not stage.dummy_instance.is_physics_processing())
	stage._start_combat_phase()
	await get_tree().create_timer(1).timeout
	assert(stage.dummy_instance.get_node("AnimatedSprite2D").material != null)
	stage.dummy_instance.take_damage(10000,stage.goku_instance)
	await get_tree().create_timer(1).timeout
	assert(GameData.round_wins.player1==1)
	stage._show_chapter_completed_screen()
	await snap("02_completado")
	assert(StoryManager.current_chapter_index==2)
	var coins := SaveManager.get_total_coins()
	SaveManager.grant_reward("chapter_01",100)
	assert(coins==SaveManager.get_total_coins())
	stage.free()
	for number in range(2,7):
		StoryManager.load_chapter(number)
		StoryManager.prepare_combat_for_current_chapter()
		var arena = load(CharacterFactory.get_map_scene_path(StoryManager.current_chapter.map_id)).instantiate()
		add_child(arena)
		var presentation: Node
		for child in arena.get_children():
			if child.get_script()==load("res://scripts/story/chapter_presentation.gd"): presentation=child
		assert(get_tree().paused)
		presentation.manga.text_label.visible_characters=-1
		await snap("capitulo_%d"%number)
		while presentation.manga.visible: presentation._next_line()
		assert(not get_tree().paused)
		arena.free()
	var selector = load("res://scenes/story/chapter_select.tscn").instantiate()
	add_child(selector)
	await snap("selector")
	selector.free()
	print("STORY_REMODEL checks passed")
	get_tree().quit()
