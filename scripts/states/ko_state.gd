## Estado de derrota y secuencia cinematográfica del KO.
## El resultado de ronda se informa una vez, después del anuncio visual.
class_name KOState
extends CharacterState

const GRAVITY: float = 980.0
const INK := Color("151019")
const PURPLE := Color("3a2f55")
const ORANGE := Color("f28c28")
const YELLOW := Color("ffd23f")

enum EffectsIntensity { NORMAL, REDUCED }

@export_enum("Normal", "Reducida") var visual_intensity: int = EffectsIntensity.NORMAL

var _ko_ui: CanvasLayer = null
var _sequence_started := false
var _round_reported := false
var _hitstop_active := false
var _time_scale_before_hitstop := 1.0
var _camera: Camera2D = null
var _camera_offset_before_shake := Vector2.ZERO
var _impact_flash: Control = null

func enter() -> void:
	character.velocity = Vector2.ZERO
	_play_defeat_pose()
	character.modulate = Color(0.62, 0.56, 0.58, 1.0)

	var char_name: String = character.data.display_name if character.data else character.name
	print("[Combate] K.O.: %s ha sido derrotado." % char_name)

	# El Dummy de práctica conserva su propia lógica de reinicio.
	if character.name.to_lower().begins_with("dummy"):
		return
	if _sequence_started:
		return
	_sequence_started = true

	var winner_key: String = "player2" if character.player_id == 1 else "player1"
	call_deferred("_run_ko_sequence", winner_key, char_name)

func _play_defeat_pose() -> void:
	var sprite := character.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if not sprite or not sprite.sprite_frames:
		return
	if sprite.sprite_frames.has_animation("ko"):
		character.play_animation("ko")
		return

	# Goku y Naruto no tienen sprites KO. Usar el idle existente y una inclinación
	# corta del sprite, sin mover el cuerpo ni sus colisiones.
	if sprite.sprite_frames.has_animation("idle"):
		character.play_animation("idle")
	var fall_tween: Tween = character.create_tween()
	fall_tween.set_trans(Tween.TRANS_CUBIC)
	fall_tween.set_ease(Tween.EASE_OUT)
	var direction := -1.0 if character.is_facing_right else 1.0
	fall_tween.tween_property(sprite, "rotation", deg_to_rad(66.0 * direction), 0.18)
	fall_tween.parallel().tween_property(sprite, "position:y", sprite.position.y + 16.0, 0.18)

func _run_ko_sequence(winner_key: String, char_name: String) -> void:
	var tree := get_tree()
	if not tree or not tree.current_scene:
		print("[KO] Cinemática cancelada: no hay escena activa.")
		return
	print("[KO] Inicia secuencia para %s." % char_name)
	var reduced := visual_intensity == EffectsIntensity.REDUCED
	var hitstop_time := 0.075 if reduced else 0.11
	var shake_strength := 2.0 if reduced else 5.0

	# Detener el reloj de la ronda para que no reporte otro ganador a la vez.
	for timer_ui in tree.current_scene.find_children("*", "RoundTimerUI", true, false):
		if timer_ui.get("is_timer_active") != null:
			timer_ui.set("is_timer_active", false)

	_camera = tree.get_root().get_viewport().get_camera_2d()
	if _camera:
		_camera_offset_before_shake = _camera.offset

	_ko_ui = CanvasLayer.new()
	_ko_ui.name = "KOCinematicLayer"
	_ko_ui.layer = 125
	_ko_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.current_scene.add_child(_ko_ui)
	_show_impact_flash(reduced)
	_time_scale_before_hitstop = Engine.time_scale
	_hitstop_active = true
	Engine.time_scale = minf(_time_scale_before_hitstop, 0.045 if reduced else 0.025)
	await _wait_real_time(hitstop_time)
	if not is_inside_tree():
		return
	_restore_time_scale()
	_advance_impact_flash(reduced)

	await _shake_camera(shake_strength)
	if not is_inside_tree():
		return
	_show_ko_announcement()
	await _wait_real_time(0.66)
	if not is_inside_tree():
		return
	if is_instance_valid(_ko_ui):
		_ko_ui.queue_free()
	_ko_ui = null

	# Reportar aquí permite que el banner KO se lea antes de abrir el resultado.
	if not _round_reported:
		_round_reported = true
		var game_data := tree.root.get_node_or_null("GameData")
		if game_data and game_data.has_method("report_round_winner"):
			print("[KO] Reportando ganador %s." % winner_key)
			game_data.report_round_winner(winner_key)
			var wins = game_data.get("round_wins")
			var target_wins := int(game_data.get("rounds_to_win")) if game_data.get("rounds_to_win") != null else 2
			if not (wins is Dictionary and int(wins.get(winner_key, 0)) >= target_wins):
				_show_round_prompt(game_data, winner_key, char_name)
		else:
			_show_round_prompt(null, winner_key, char_name)

func _show_impact_flash(reduced: bool) -> void:
	if not is_instance_valid(_ko_ui):
		return
	var flash := Control.new()
	flash.name = "LocalizedImpact"
	flash.size = Vector2(118, 118)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * character.global_position
	flash.position = screen_pos - flash.size * 0.5
	flash.modulate.a = 0.84 if not reduced else 0.5
	flash.scale = Vector2.ONE * (0.45 if reduced else 0.6)
	flash.draw.connect(func():
		var center := flash.size * 0.5
		var rays := PackedVector2Array()
		for i in range(16):
			var angle := TAU * float(i) / 16.0
			var inner_radius := 25.0 if i % 2 == 0 else 34.0
			var outer_radius := 53.0 if i % 2 == 0 else 43.0
			rays.append(center + Vector2.from_angle(angle) * inner_radius)
			rays.append(center + Vector2.from_angle(angle + 0.11) * outer_radius)
		flash.draw_colored_polygon(rays, Color(YELLOW, 0.9))
		flash.draw_circle(center, 21.0, Color("fff6d0", 0.95))
		flash.draw_arc(center, 32.0, 0.0, TAU, 32, ORANGE, 4.0, true)
	)
	_ko_ui.add_child(flash)
	_impact_flash = flash

func _advance_impact_flash(reduced: bool) -> void:
	if not is_instance_valid(_impact_flash):
		return
	_impact_flash.scale = Vector2.ONE * (0.88 if reduced else 1.05)
	_impact_flash.modulate.a = 0.32 if reduced else 0.56
	await _wait_real_time(0.035)
	if not is_instance_valid(_impact_flash):
		return
	_impact_flash.scale = Vector2.ONE * 1.3
	_impact_flash.modulate.a = 0.0
	await _wait_real_time(0.11 if reduced else 0.16)
	if is_instance_valid(_impact_flash):
		_impact_flash.queue_free()
	_impact_flash = null

func _show_ko_announcement() -> void:
	if not is_instance_valid(_ko_ui):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var center_x := viewport_size.x * 0.5
	var label_shadow := _make_ko_label(ORANGE, 48)
	label_shadow.position = Vector2(center_x - 146.0 + 4.0, viewport_size.y * 0.43 + 5.0)
	label_shadow.modulate.a = 0.0
	_ko_ui.add_child(label_shadow)
	var label := _make_ko_label(YELLOW, 48)
	label.position = Vector2(center_x - 146.0 + viewport_size.x * 0.38, viewport_size.y * 0.43)
	label.modulate.a = 0.0
	label.scale = Vector2(0.86, 0.86)
	label.pivot_offset = Vector2(146.0, 36.0)
	_ko_ui.add_child(label)
	var tween := _ko_ui.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:x", center_x - 146.0, 0.15)
	tween.parallel().tween_property(label, "modulate:a", 1.0, 0.09)
	tween.parallel().tween_property(label_shadow, "position:x", center_x - 142.0, 0.15)
	tween.parallel().tween_property(label_shadow, "modulate:a", 1.0, 0.09)
	tween.tween_property(label, "scale", Vector2.ONE * 1.04, 0.10)
	tween.parallel().tween_property(label_shadow, "scale", Vector2.ONE * 1.04, 0.10)
	tween.tween_property(label, "scale", Vector2.ONE, 0.08)
	tween.parallel().tween_property(label_shadow, "scale", Vector2.ONE, 0.08)
	var fade_delay := create_tween()
	fade_delay.tween_interval(0.42)
	fade_delay.tween_property(label, "modulate:a", 0.0, 0.12)
	fade_delay.parallel().tween_property(label_shadow, "modulate:a", 0.0, 0.12)

func _make_ko_label(color: Color, outline_size: int) -> Label:
	var label := Label.new()
	label.text = "K.O."
	label.size = Vector2(292, 74)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font_path := "res://assets/fonts/PixelifySans-Regular.ttf"
	if ResourceLoader.exists(font_path):
		label.add_theme_font_override("font", load(font_path))
	label.add_theme_font_size_override("font_size", 52)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("09070d"))
	label.add_theme_constant_override("outline_size", outline_size)
	return label

func _shake_camera(strength: float) -> void:
	if not is_instance_valid(_camera):
		return
	for offset in [Vector2(-1.0, 0.5), Vector2(0.7, -0.6), Vector2(-0.35, -0.25), Vector2.ZERO]:
		if not is_instance_valid(_camera):
			return
		_camera.offset = _camera_offset_before_shake + offset * strength
		await _wait_real_time(0.028)
	if is_instance_valid(_camera):
		_camera.offset = _camera_offset_before_shake

func _show_round_prompt(game_data: Node, winner_key: String, defeated_name: String) -> void:
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var winner_name := "JUGADOR 1" if winner_key == "player1" else "JUGADOR 2"
	if game_data and game_data.has_method("get_character_display_name"):
		winner_name = game_data.get_character_display_name(winner_key).to_upper()
	_ko_ui = CanvasLayer.new()
	_ko_ui.name = "KOBannerLayer"
	_ko_ui.layer = 120
	var banner := Panel.new()
	banner.position = Vector2(0, 0)
	banner.size = Vector2(480, 84)
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.offset_left = -240
	banner.offset_top = -42
	banner.offset_right = 240
	banner.offset_bottom = 42
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.border_color = ORANGE
	style.set_border_width_all(3)
	style.set_corner_radius_all(0)
	banner.add_theme_stylebox_override("panel", style)
	_ko_ui.add_child(banner)
	var title := _make_ko_label(YELLOW, 4)
	title.text = "RONDA PARA %s" % winner_name
	title.position = Vector2(8, 4)
	title.size = Vector2(464, 40)
	title.add_theme_font_size_override("font_size", 22)
	banner.add_child(title)
	var hint := _make_ko_label(Color("f4eee5"), 2)
	hint.text = "%s FUERA  -  PRESIONA R PARA CONTINUAR" % defeated_name.to_upper()
	hint.position = Vector2(8, 43)
	hint.size = Vector2(464, 27)
	hint.add_theme_font_size_override("font_size", 10)
	banner.add_child(hint)
	tree.current_scene.add_child(_ko_ui)

func _wait_real_time(seconds: float) -> void:
	var tree := get_tree()
	if tree:
		await tree.create_timer(seconds, false, false, true).timeout

func _restore_time_scale() -> void:
	if _hitstop_active:
		Engine.time_scale = _time_scale_before_hitstop
		_hitstop_active = false

func physics_update(delta: float) -> void:
	# Un hitbox puede aplicar knockback después de que take_damage cambie a KO.
	# Limpiar X en cada tick evita que el derrotado se deslice indefinidamente.
	character.velocity.x = 0.0
	if not character.is_on_floor():
		character.velocity.y += GRAVITY * delta
	else:
		character.velocity.y = 0.0

func handle_input(event: InputEvent) -> String:
	if _round_reported and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		print("[Combate] Reiniciando escena por tecla [R]...")
		_restart_match()
	return ""

func _restart_match() -> void:
	if is_instance_valid(_ko_ui):
		_ko_ui.queue_free()
	_impact_flash = null
	var tree: SceneTree = get_tree()
	if tree:
		tree.reload_current_scene()

func _exit_tree() -> void:
	_restore_time_scale()
	if is_instance_valid(_camera):
		_camera.offset = _camera_offset_before_shake
	if is_instance_valid(_ko_ui):
		_ko_ui.queue_free()
