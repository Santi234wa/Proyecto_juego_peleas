extends Node
## Launch-only 24-second polished opening. Returning to main_menu.tscn never enters this scene again.
const MENU := preload("res://scenes/ui/profiles.tscn")
const DURATION := 24.0

@export var reduced_effects := false
var clock := 0.0
var hold := 0.0
var leaving := false
var menu: Control
var transition: Tween
var _menu_revealed := false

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
	animation.track_set_path(track, NodePath(".:clock"))
	animation.track_insert_key(track, 0.0, 0.0)
	animation.track_insert_key(track, DURATION, DURATION)

	var cues := animation.add_track(Animation.TYPE_METHOD)
	animation.track_set_path(cues, NodePath("."))
	var cue_table := [
		[0.05, "wake"],       # Apert. grieta dimensional
		[1.50, "clash"],      # Encendido de esfera 4 estrellas
		[3.05, "charge"],     # Ascenso y portal
		[3.80, "slash"],      # Valle del Fin
		[5.40, "clash"],      # Choque Goku vs Naruto
		[6.80, "panel"],      # Torneo de Artes Marciales
		[8.15, "clash"],      # Vegetto vs Madara
		[9.80, "panel"],      # Paneles manga Goku base vs Madara
		[11.65, "charge"],    # Tensión previa
		[12.60, "clash"],     # Disparo simultáneo
		[13.40, "clash"],     # Aproximación colisión
		[14.90, "clash"],     # Contacto de energías
		[16.65, "climax"],    # Dispersión / pico breve
		[17.35, "wake"],      # Revelación de Shenlong
		[17.85, "radar"],     # Radar del Dragón
		[20.31, "logo"],      # Impacto Logo ECOS
		[22.35, "menu"]       # Entrada suave al Menú Principal
	]
	for entry in cue_table:
		animation.track_insert_key(cues, entry[0], {"method": "_cue", "args": [entry[1]]})

	var library := AnimationLibrary.new()
	library.add_animation("opening", animation)
	timeline.add_animation_library("", library)
	timeline.animation_finished.connect(func(_name: String): finish())
	timeline.play("opening")

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var factor := minf(viewport.x / 1152.0, viewport.y / 648.0)
	art.scale = Vector2.ONE * factor
	art.position = ((viewport - Vector2(1152.0, 648.0) * factor) / 2.0).round()

	# The final logo lands on the receiving profile screen's logo.
	var ms := minf(viewport.x / 960.0, viewport.y / 540.0)
	var mpos := (viewport - Vector2(960, 540) * ms) * 0.5
	var screen_center := mpos + Vector2(106, 39.5) * ms
	var screen_width := 152.0 * ms
	art.menu_logo_stage_center = (screen_center - art.position) / maxf(factor, 0.001)
	art.menu_logo_stage_width = screen_width / maxf(factor, 0.001)

func _shake_offset() -> Vector2:
	if reduced_effects or leaving:
		return Vector2.ZERO
	var strength := 0.0
	if clock >= 1.50 and clock < 1.82:
		strength = 7.5 * (1.0 - (clock - 1.50) / 0.32)
	elif clock >= 5.40 and clock < 5.74:
		strength = 7.2 * (1.0 - (clock - 5.40) / 0.34)
	elif clock >= 6.06 and clock < 6.32:
		strength = 6.2 * (1.0 - (clock - 6.06) / 0.26)
	elif clock >= 8.05 and clock < 8.42:
		strength = 7.4 * (1.0 - (clock - 8.05) / 0.37)
	elif clock >= 9.27 and clock < 9.52:
		strength = 6.4 * (1.0 - (clock - 9.27) / 0.25)
	elif clock >= 12.60 and clock < 12.92:
		strength = 7.5 * (1.0 - (clock - 12.60) / 0.32)
	elif clock >= 14.90 and clock < 16.40:
		strength = lerpf(3.0, 8.5, (clock - 14.90) / 1.50)
	elif clock >= 16.40 and clock < 16.95:
		strength = 13.0 * (1.0 - (clock - 16.40) / 0.55)
	elif clock >= 20.31 and clock < 20.62:
		strength = 7.0 * (1.0 - (clock - 20.31) / 0.31)
	if strength <= 0.05:
		return Vector2.ZERO
	return Vector2(sin(clock * 117.0), cos(clock * 97.0)) * strength

func _process(delta: float) -> void:
	_layout()
	art.clock = clock
	art.set_shake_offset(_shake_offset())
	if leaving:
		return
	_update_skip(delta, Input.is_physical_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ENTER))
	if leaving:
		return
	if clock >= 22.25:
		_begin_menu(true)
	if clock >= 22.35:
		var p := clampf((clock - 22.35) / 1.25, 0.0, 1.0)
		$Presentation/Backdrop.modulate.a = 1.0 - p
		if clock >= 23.58 and not _menu_revealed:
			_menu_revealed = true
			art.handoff_logo_swapped = true
			if is_instance_valid(menu) and menu.has_method("complete_seamless_intro_entry"):
				menu.complete_seamless_intro_entry()

func _update_skip(delta: float, pressed: bool) -> void:
	if leaving:
		return
	hold = hold + delta if pressed else 0.0
	art.skip_progress = minf(1.0, hold / 0.6)
	if hold >= 0.6:
		finish()

func _input(_event: InputEvent) -> void:
	# Consume startup input before the menu can act on the skip key.
	get_viewport().set_input_as_handled()

func _cue(id: String) -> void:
	if not leaving:
		sound.play_cue(id)

func _begin_menu(seamless := false) -> void:
	if is_instance_valid(menu):
		return
	menu = MENU.instantiate()
	if seamless:
		menu.set_meta("from_intro_cinematic", true)
	get_tree().root.add_child(menu)
	menu.process_mode = Node.PROCESS_MODE_DISABLED
	menu.set_process_input(false)
	menu.set_process_unhandled_input(false)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE

func finish() -> void:
	if leaving:
		return
	leaving = true
	art.post_fx_suppressed = true
	timeline.stop()
	sound.stop_all()
	_begin_menu(false)
	if not _menu_revealed and is_instance_valid(menu) and menu.has_method("complete_seamless_intro_entry"):
		_menu_revealed = true
		art.handoff_logo_swapped = true
		menu.complete_seamless_intro_entry()
	if clock >= DURATION - 0.05:
		$Presentation/Stage.modulate.a = 0.0
		$Presentation/Backdrop.modulate.a = 0.0
		_handoff()
		return
	transition = create_tween().set_trans(Tween.TRANS_QUAD)
	transition.tween_property($Presentation/Stage, "modulate:a", 0.0, 0.22)
	transition.parallel().tween_property($Presentation/Backdrop, "modulate:a", 0.0, 0.22)
	transition.tween_callback(_handoff)

func _handoff() -> void:
	if not is_instance_valid(menu):
		return
	menu.process_mode = Node.PROCESS_MODE_INHERIT
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.set_process_input(true)
	menu.set_process_unhandled_input(true)
	get_tree().current_scene = menu
	AudioManager.sync_scene_music()
	menu.call_deferred("focus_first")
	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(transition):
		transition.kill()
	if is_instance_valid(sound):
		sound.stop_all()
