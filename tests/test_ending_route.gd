extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(value: bool,message: String) -> void:
	print("PASS " if value else "FAIL ",message)
	if not value: failures+=1
func run() -> void:
	var story = root.get_node("StoryManager")
	var game = root.get_node("GameData")
	for latest in ["ending_b","ending_a"]:
		story.unlocked_endings=["ending_a","ending_b"]
		story.decisions=[{"chapter_id":"chapter_05","ending_id":latest}]
		story.load_chapter(6)
		story.prepare_combat_for_current_chapter()
		var arena=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(arena)
		current_scene=arena
		await process_frame
		var pres: Node
		for child in arena.get_children():
			if child.get_script()==load("res://scripts/story/chapter_presentation.gd"): pres=child
		pres.phase="result"
		pres.won=true
		pres._end_dialogue()
		var label: Label=pres.result_card.subtitle_label
		check(label.text.contains("FINAL B" if latest=="ending_b" else "FINAL A"),"Latest route "+latest+" determines displayed ending")
		arena.free()
		await process_frame
	print("ENDING_ROUTE failures=",failures)
	quit(failures)
