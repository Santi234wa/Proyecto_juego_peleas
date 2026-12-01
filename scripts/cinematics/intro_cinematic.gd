extends Node
## Launch-only scene. Returning to main_menu.tscn never enters this scene again.
const MENU := preload("res://scenes/ui/main_menu.tscn")
const DURATION := 11.4
@export var reduced_effects := false
var clock := 0.0
var hold := 0.0
var leaving := false
var menu: Control
var transition: Tween
@onready var art: Node2D = $Presentation/Stage
@onready var timeline: AnimationPlayer = $Timeline
@onready var sound: Node = $IntroAudio

func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	art.reduced_effects = reduced_effects
	var animation := Animation.new()
	animation.length = DURATION
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track,NodePath(".:clock"))
	animation.track_insert_key(track,0.0,0.0)
	animation.track_insert_key(track,DURATION,DURATION)
	var cues := animation.add_track(Animation.TYPE_METHOD)
	animation.track_set_path(cues,NodePath("."))
	for entry in [[0.3,"wake"],[2.0,"panel"],[2.43,"panel"],[2.86,"panel"],[3.29,"panel"],[6.25,"clash"],[7.0,"logo"]]:
		animation.track_insert_key(cues,entry[0],{"method":"_cue","args":[entry[1]]})
	var library := AnimationLibrary.new()
	library.add_animation("opening",animation)
	timeline.add_animation_library("",library)
	timeline.animation_finished.connect(func(_name: String): finish())
	timeline.play("opening")

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var factor := minf(viewport.x/1152.0,viewport.y/648.0)
	art.scale = Vector2.ONE*factor
	art.position = ((viewport-Vector2(1152,648)*factor)/2).round()

func _process(delta: float) -> void:
	art.clock = clock
	if clock>=6.25 and clock<6.48 and not reduced_effects:
		_layout()
		art.position += Vector2(sin(clock*94),cos(clock*81))*2
	elif clock>=6.48:
		_layout()
	if leaving: return
	_update_skip(delta,Input.is_physical_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ENTER))
	if leaving: return
	if clock>=10.0:
		_begin_menu()
		$Presentation/Stage.modulate.a = 1.0-clampf((clock-10.0)/1.4,0,1)
		$Presentation/Backdrop.modulate.a = $Presentation/Stage.modulate.a

func _update_skip(delta: float, pressed: bool) -> void:
	if leaving: return
	hold = hold+delta if pressed else 0.0
	art.skip_progress = minf(1,hold/0.6)
	if hold>=0.6: finish()

func _input(_event: InputEvent) -> void:
	# Consume startup input before the menu can act on the skip key.
	get_viewport().set_input_as_handled()

func _cue(id: String) -> void:
	if not leaving: sound.play_cue(id)

func _begin_menu() -> void:
	if is_instance_valid(menu): return
	menu = MENU.instantiate()
	get_tree().root.add_child(menu)
	menu.set_process_input(false)
	menu.set_process_unhandled_input(false)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE

func finish() -> void:
	if leaving: return
	leaving = true
	timeline.stop()
	sound.stop_all()
	_begin_menu()
	transition = create_tween().set_trans(Tween.TRANS_QUAD)
	transition.tween_property($Presentation/Stage,"modulate:a",0.0,0.25)
	transition.parallel().tween_property($Presentation/Backdrop,"modulate:a",0.0,0.25)
	transition.tween_callback(_handoff)

func _handoff() -> void:
	if not is_instance_valid(menu): return
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.set_process_input(true)
	menu.set_process_unhandled_input(true)
	get_tree().current_scene = menu
	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(transition): transition.kill()
	if is_instance_valid(sound): sound.stop_all()
