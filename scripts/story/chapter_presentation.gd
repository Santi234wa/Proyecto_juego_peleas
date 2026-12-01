extends CanvasLayer
var chapter: StoryChapter
var lines: Array[Dictionary]=[]
var cursor:=0
var phase:="intro"
var won:=false
var handled:=false
var panel: PanelContainer
var heading: Label
var speaker: Label
var dialogue: Label
var actions: VBoxContainer

func _ready() -> void:
	layer=140
	process_mode=Node.PROCESS_MODE_ALWAYS
	chapter=StoryManager.current_chapter
	panel=PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left=28
	panel.offset_right=-28
	panel.offset_top=-260
	panel.offset_bottom=-24
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("21172f")
	style.border_color=Color("ffd23f")
	style.set_border_width_all(3)
	style.content_margin_left=24
	style.content_margin_right=24
	style.content_margin_top=16
	style.content_margin_bottom=16
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	panel.add_child(column)
	heading=Label.new()
	heading.text="ECOS · CAPÍTULO %d — %s" % [chapter.chapter_number,chapter.title.to_upper()]
	heading.add_theme_color_override("font_color",Color("ffd23f"))
	column.add_child(heading)
	speaker=Label.new()
	speaker.add_theme_font_size_override("font_size",22)
	column.add_child(speaker)
	dialogue=Label.new()
	dialogue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	dialogue.add_theme_font_size_override("font_size",20)
	column.add_child(dialogue)
	actions=VBoxContainer.new()
	column.add_child(actions)
	StoryManager.story_match_finished.connect(_result)
	if GameData.round_wins.player1+GameData.round_wins.player2==0:
		_show_lines(chapter.intro_dialogue)
	else: panel.hide()

func _button(text: String,callback: Callable) -> void:
	var button:=Button.new()
	button.text=text
	button.custom_minimum_size.y=36
	actions.add_child(button)
	button.pressed.connect(callback)
	if actions.get_child_count()==1: button.grab_focus()

func _clear_actions() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()

func _show_lines(sequence: Array[Dictionary]) -> void:
	lines=sequence
	cursor=0
	panel.show()
	get_tree().paused=true
	_next_line()

func _next_line() -> void:
	_clear_actions()
	if cursor>=lines.size():
		_end_dialogue()
		return
	var entry:=lines[cursor]
	cursor+=1
	speaker.text=entry.get("speaker","")
	dialogue.text=entry.get("text","")
	_button("Continuar  ·  Enter",_next_line)

func _result(victory: bool,result_chapter: StoryChapter) -> void:
	if handled or result_chapter!=chapter: return
	handled=true
	won=victory
	phase="result"
	_show_lines(chapter.win_dialogue if won else chapter.lose_dialogue)

func _end_dialogue() -> void:
	if phase=="intro":
		panel.hide()
		get_tree().paused=false
		return
	speaker.text="CAPÍTULO SUPERADO" if won else "UN NUEVO INTENTO"
	if not won:
		dialogue.text="Puedes volver a intentarlo desde el comienzo de este encuentro."
		_button("Reintentar",StoryManager.open_current_chapter)
	elif chapter.has_decision:
		dialogue.text=chapter.decision_prompt
		for option in chapter.decision_options:
			_button(option.get("text","Continuar"),func():
				StoryManager.record_decision(chapter.chapter_id,option.id,option.get("target_chapter_id",""),option.get("ending_id",""))
				StoryManager.open_current_chapter())
	elif chapter.is_ending_chapter():
		dialogue.text="Has llegado al final de ECOS. Tu progreso está guardado."
	else:
		dialogue.text="El siguiente eco te espera."
		_button("Siguiente capítulo",func():
			if StoryManager.advance_chapter(): StoryManager.open_current_chapter())
	_button("Menú principal",func():
		get_tree().paused=false
		Engine.time_scale=1.0
		get_tree().change_scene_to_file.call_deferred("res://scenes/ui/main_menu.tscn"))

func _exit_tree() -> void:
	get_tree().paused=false
