extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var story=root.get_node("StoryManager")
	var factory=root.get_node("CharacterFactory")
	for number in range(2,7):
		story.load_chapter(number)
		story.prepare_combat_for_current_chapter()
		var stage=load(factory.get_map_scene_path(story.current_chapter.map_id)).instantiate()
		root.add_child(stage)
		current_scene=stage
		await process_frame
		var presentation: Node
		for child in stage.get_children():
			if child.get_script()==load("res://scripts/story/chapter_presentation.gd"): presentation=child
		assert(presentation and paused)
		while presentation.manga.visible: presentation._next_line()
		assert(not paused)
		presentation._result(false,story.current_chapter)
		while presentation.cursor<presentation.lines.size(): presentation._next_line()
		presentation._next_line()
		assert(paused and presentation.actions.get_child_count()==3)
		presentation.handled=false
		presentation._result(true,story.current_chapter)
		while presentation.cursor<presentation.lines.size(): presentation._next_line()
		presentation._next_line()
		assert(paused and presentation.actions.get_child_count()>0)
		stage.free()
		assert(not paused)
	print("STORY: chapters 2-6 intro, defeat, victory and choices passed")
	quit()
