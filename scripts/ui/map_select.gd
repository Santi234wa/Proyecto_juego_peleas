## Selector de escenario con presentacion manga y vista amplia del mapa.
extends Control

class MangaFightButton:
	extends Button

	func _has_point(point: Vector2) -> bool:
		var polygon := PackedVector2Array([Vector2(13, 0), Vector2(size.x - 13, 0), Vector2(size.x, size.y * 0.5), Vector2(size.x - 13, size.y), Vector2(13, size.y), Vector2(0, size.y * 0.5)])
		var inside := false
		var previous := polygon.size() - 1
		for current in range(polygon.size()):
			var a: Vector2 = polygon[current]
			var b: Vector2 = polygon[previous]
			if ((a.y > point.y) != (b.y > point.y)) and (point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x):
				inside = not inside
			previous = current
		return inside

const BASE_SIZE := Vector2(680.0, 400.0)
const MAPS: Array[Dictionary] = [
	{"id": "valle_del_fin", "name": "VALLE DEL FIN", "subtitle": "ESTATUAS  ·  ATARDECER", "texture": "res://assets/maps/valle_del_fin.png"},
	{"id": "torneo", "name": "TORNEO DE ARTES MARCIALES", "subtitle": "ARENA  ·  DIA", "texture": "res://assets/maps/torneo_artes_marciales.png"},
	{"id": "dimension_ecos", "name": "DIMENSION DE LOS ECOS", "subtitle": "RUPTURA  ·  COSMICA", "texture": "res://assets/maps/dimension_ecos.png"},
	{"id": "observatorio", "name": "EL ÚLTIMO OBSERVATORIO", "subtitle": "ECLIPSE  ·  TORMENTA", "texture": "res://assets/maps/observatorio.png"}
]

const INK := Color("100d19")
const PANEL := Color("1c142b")
const PAPER := Color("f4eee5")
const ORANGE := Color("f28c28")
const YELLOW := Color("ffd23f")
const PURPLE := Color("8b4bd1")
const MUTED := Color("c9c2d1")

var _canvas: Control
var _preview: TextureRect
var _map_counter: Label
var _cards: Array[Button] = []
var _thumbnails: Array[TextureRect] = []
var _selection_marker: Control
var _map_index: int = 0
var _busy := false
var _font: Font
var _fight_button: Button
var _fight_art: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = _load_pixel_font()
	_build_ui()
	_rescale_canvas()
	_sync_initial_selection()
	_update_selection(false)

func _load_pixel_font() -> Font:
	return preload("res://assets/ui/brand/game_text.tres")

func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "MapSelectCanvas"
	_canvas.custom_minimum_size = BASE_SIZE
	_canvas.size = BASE_SIZE
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	var background := ColorRect.new()
	background.color = INK
	background.size = BASE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(background)

	# Vista cinematica del escenario.
	_preview = TextureRect.new()
	_preview.name = "StagePreview"
	_preview.position = Vector2(0, 52)
	_preview.size = Vector2(680, 176)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_preview)
	var preview_shade := ColorRect.new()
	preview_shade.position = Vector2(0, 52)
	preview_shade.size = Vector2(680, 176)
	preview_shade.color = Color(0.06, 0.025, 0.14, 0.16)
	preview_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(preview_shade)
	var preview_top_line := ColorRect.new()
	preview_top_line.position = Vector2(0, 52)
	preview_top_line.size = Vector2(680, 2)
	preview_top_line.color = YELLOW
	preview_top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(preview_top_line)
	var preview_bottom_line := ColorRect.new()
	preview_bottom_line.position = Vector2(0, 226)
	preview_bottom_line.size = Vector2(680, 3)
	preview_bottom_line.color = PURPLE
	preview_bottom_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(preview_bottom_line)

	# Cabecera con logo, rotulo y contador de mapas.
	var masthead := Panel.new()
	masthead.name = "MangaMasthead"
	masthead.size = Vector2(680, 52)
	masthead.add_theme_stylebox_override("panel", _flat(Color("100d19"), Color("45365c"), 0, 1))
	_canvas.add_child(masthead)
	var title_plate := ColorRect.new()
	title_plate.position = Vector2(111, 5)
	title_plate.size = Vector2(455, 43)
	title_plate.color = Color("171020")
	title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masthead.add_child(title_plate)
	var logo := Sprite2D.new()
	logo.name = "DragonBallEcosLogo"
	logo.texture = load("res://assets/ui/brand/ecos.png") as Texture2D if ResourceLoader.exists("res://assets/ui/brand/ecos.png") else null
	logo.centered = true
	logo.position = Vector2(55, 26)
	logo.scale = Vector2(0.054, 0.054)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	masthead.add_child(logo)
	var eyebrow := _label("CAMPO DE BATALLA  /  SELECCION DE PERSONAJE", 7, MUTED)
	eyebrow.position = Vector2(124, 5)
	eyebrow.size = Vector2(420, 13)
	masthead.add_child(eyebrow)
	var headline := _label("ELIGE EL ESCENARIO", 20, PAPER)
	headline.position = Vector2(122, 17)
	headline.size = Vector2(432, 30)
	masthead.add_child(headline)
	headline.add_theme_font_override("font", preload("res://assets/ui/brand/ecos.fnt"))
	headline.add_theme_color_override("font_color", Color.WHITE)
	var badge := Panel.new()
	badge.position = Vector2(594, 0)
	badge.size = Vector2(86, 51)
	badge.add_theme_stylebox_override("panel", _flat(ORANGE, YELLOW, 0, 2))
	masthead.add_child(badge)
	var header_slashes := Control.new()
	header_slashes.position = Vector2(558, 5)
	header_slashes.size = Vector2(31, 42)
	header_slashes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_slashes.draw.connect(func():
		header_slashes.draw_colored_polygon(PackedVector2Array([Vector2(2, 35), Vector2(11, 35), Vector2(24, 4), Vector2(15, 4)]), ORANGE)
		header_slashes.draw_colored_polygon(PackedVector2Array([Vector2(15, 39), Vector2(21, 39), Vector2(30, 18), Vector2(24, 18)]), PURPLE)
	)
	masthead.add_child(header_slashes)
	var badge_title := _label("MAPA", 9, INK)
	badge_title.position = Vector2(6, 5)
	badge_title.size = Vector2(74, 14)
	badge_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(badge_title)
	_map_counter = _label("01 / 03", 15, PAPER)
	_map_counter.position = Vector2(4, 21)
	_map_counter.size = Vector2(78, 23)
	_map_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(_map_counter)

	# Enfrentamiento en una banda manga sobre el borde inferior del arte.
	var matchup := Control.new()
	matchup.name = "MatchupRibbon"
	matchup.position = Vector2(17, 177)
	matchup.size = Vector2(236, 43)
	matchup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	matchup.draw.connect(func():
		matchup.draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(236, 0), Vector2(224, 43), Vector2(0, 43)]), PANEL)
		matchup.draw_polyline(PackedVector2Array([Vector2(12, 1), Vector2(235, 1), Vector2(223, 42), Vector2(1, 42), Vector2(12, 1)]), ORANGE, 2.0, true)
		matchup.draw_colored_polygon(PackedVector2Array([Vector2(190, 2), Vector2(228, 2), Vector2(222, 9), Vector2(184, 9)]), YELLOW)
		matchup.draw_colored_polygon(PackedVector2Array([Vector2(201, 34), Vector2(212, 34), Vector2(218, 15), Vector2(207, 15)]), PURPLE)
	)
	_canvas.add_child(matchup)
	var gdata := get_node_or_null("/root/GameData")
	var name_one: String = gdata.player1_data.display_name if gdata and gdata.player1_data else "JUGADOR 1"
	var name_two: String = gdata.player2_data.display_name if gdata and gdata.player2_data else "JUGADOR 2"
	var versus := _label("%s  VS  %s" % [name_one.to_upper(), name_two.to_upper()], 11, YELLOW)
	versus.position = Vector2(8, 4)
	versus.size = Vector2(212, 18)
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	matchup.add_child(versus)
	var mode_name := "ENTRENAMIENTO" if gdata and gdata.current_mode == gdata.GameMode.TRAINING else ("VS CPU" if gdata and gdata.current_mode == gdata.GameMode.VS_AI else "COMBATE LOCAL")
	var mode_label := _label(mode_name, 8, PAPER)
	mode_label.position = Vector2(14, 24)
	mode_label.size = Vector2(184, 14)
	matchup.add_child(mode_label)

	# Banda de seleccion inferior.
	var selection_back := ColorRect.new()
	selection_back.position = Vector2(0, 229)
	selection_back.size = Vector2(680, 171)
	selection_back.color = Color("130e20")
	selection_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(selection_back)
	var selection_rule := ColorRect.new()
	selection_rule.position = Vector2(0, 229)
	selection_rule.size = Vector2(680, 2)
	selection_rule.color = Color("60408a")
	selection_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(selection_rule)
	var lower_slashes := Control.new()
	lower_slashes.size = Vector2(680, 171)
	lower_slashes.position = Vector2.ZERO
	lower_slashes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower_slashes.draw.connect(func():
		for i in range(4):
			var y := 263.0 + i * 10.0
			lower_slashes.draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(5, y), Vector2(13, y - 8), Vector2(8, y - 8)]), Color(PURPLE, 0.55))
			lower_slashes.draw_colored_polygon(PackedVector2Array([Vector2(680, y + 37), Vector2(675, y + 37), Vector2(667, y + 29), Vector2(672, y + 29)]), Color(ORANGE, 0.45))
	)
	_canvas.add_child(lower_slashes)
	var pick_label := _label("SELECCIONA TU ARENA", 8, MUTED)
	pick_label.position = Vector2(17, 233)
	pick_label.size = Vector2(220, 12)
	_canvas.add_child(pick_label)
	for index in range(MAPS.size()):
		var card := _create_map_card(index)
		card.position = Vector2(12 + index * 165, 248)
		_canvas.add_child(card)
		_cards.append(card)
		_thumbnails.append(card.get_node("Thumbnail") as TextureRect)
	_selection_marker = Control.new()
	_selection_marker.name = "SelectedMapMarker"
	_selection_marker.size = Vector2(12, 8)
	_selection_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection_marker.draw.connect(func():
		_selection_marker.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(12, 0), Vector2(6, 8)]), YELLOW)
	)
	_canvas.add_child(_selection_marker)

	_fight_art = Control.new()
	_fight_art.position = Vector2(231, 342)
	_fight_art.size = Vector2(218, 37)
	_fight_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_art.draw.connect(func():
		var shadow := PackedVector2Array([Vector2(14, 4), Vector2(205, 4), Vector2(218, 22), Vector2(204, 37), Vector2(13, 37), Vector2(0, 19)])
		var face := PackedVector2Array([Vector2(14, 0), Vector2(205, 0), Vector2(218, 18), Vector2(204, 33), Vector2(13, 33), Vector2(0, 15)])
		var inset := PackedVector2Array([Vector2(15, 3), Vector2(203, 3), Vector2(214, 18), Vector2(202, 30), Vector2(15, 30), Vector2(4, 15)])
		_fight_art.draw_colored_polygon(PackedVector2Array([Vector2(14, 4), Vector2(205, 4), Vector2(218, 22), Vector2(204, 37), Vector2(13, 37), Vector2(0, 19)]), Color("090710"))
		_fight_art.draw_colored_polygon(face, Color("090710"))
		_fight_art.draw_colored_polygon(inset, ORANGE)
		_fight_art.draw_colored_polygon(PackedVector2Array([Vector2(22, 6), Vector2(196, 6), Vector2(206, 17), Vector2(195, 17), Vector2(190, 11), Vector2(26, 11)]), YELLOW)
		for slash in range(3):
			var sx := 179.0 + slash * 8.0
			_fight_art.draw_colored_polygon(PackedVector2Array([Vector2(sx, 23), Vector2(sx + 4, 23), Vector2(sx + 9, 17), Vector2(sx + 5, 17)]), Color("090710"))
	)
	_canvas.add_child(_fight_art)
	_fight_button = MangaFightButton.new()
	_fight_button.name = "FightButton"
	_fight_button.text = "LUCHAR"
	_fight_button.position = Vector2(231, 342)
	_fight_button.size = Vector2(218, 37)
	_fight_button.focus_mode = Control.FOCUS_NONE
	_fight_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fight_button.add_theme_font_override("font", _font)
	_fight_button.add_theme_font_size_override("font_size", 15)
	_fight_button.add_theme_color_override("font_color", INK)
	_fight_button.add_theme_color_override("font_hover_color", INK)
	_fight_button.add_theme_stylebox_override("normal", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0))
	_fight_button.add_theme_stylebox_override("hover", _flat(Color(1, 1, 1, 0.035), Color(0, 0, 0, 0), 0, 0))
	_fight_button.add_theme_stylebox_override("pressed", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0))
	_fight_button.add_theme_stylebox_override("focus", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0))
	_fight_button.pressed.connect(_confirm_with_animation)
	_canvas.add_child(_fight_button)
	_create_control_hint("A / D", "CAMBIAR MAPA", Vector2(42, 380), 174)
	_create_control_hint("ENTER", "LUCHAR", Vector2(251, 380), 142)
	_create_control_hint("ESC", "VOLVER", Vector2(475, 380), 125)

func _create_control_hint(key_text: String, description: String, position: Vector2, width: float) -> void:
	var hint := Panel.new()
	hint.position = position
	hint.size = Vector2(width, 17)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_stylebox_override("panel", _flat(Color("21182f"), Color("57446c"), 0, 1))
	_canvas.add_child(hint)
	var key_label := _label(key_text, 7, YELLOW)
	key_label.position = Vector2(5, 1)
	key_label.size = Vector2(54, 14)
	hint.add_child(key_label)
	var description_label := _label(description, 7, PAPER)
	description_label.position = Vector2(59, 1)
	description_label.size = Vector2(width - 64, 14)
	hint.add_child(description_label)

func _confirm_with_animation() -> void:
	if _busy:
		return
	_fight_button.disabled = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(_fight_art, "position:y", 343.0, 0.05)
	tween.parallel().tween_property(_fight_button, "position:y", 343.0, 0.05)
	tween.tween_property(_fight_art, "position:y", 342.0, 0.10)
	tween.parallel().tween_property(_fight_button, "position:y", 342.0, 0.10)
	await tween.finished
	_confirm_selection()
	if not _busy:
		_fight_button.disabled = false

func _create_map_card(index: int) -> Button:
	var map: Dictionary = MAPS[index]
	var card := Button.new()
	card.name = "MapCard_%s" % map.id
	card.size = Vector2(157, 91)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.disabled = not _is_unlocked(map.id)
	card.add_theme_stylebox_override("normal", _flat(Color("20162f"), Color("58466d"), 0, 1))
	card.add_theme_stylebox_override("hover", _flat(Color("352349"), ORANGE, 0, 2))
	card.add_theme_stylebox_override("pressed", _flat(Color("352349"), YELLOW, 0, 2))
	card.add_theme_stylebox_override("disabled", _flat(Color("181320"), Color("514a5b"), 0, 1))
	var thumbnail := TextureRect.new()
	thumbnail.name = "Thumbnail"
	thumbnail.position = Vector2(4, 4)
	thumbnail.size = Vector2(149, 52)
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumbnail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumbnail.texture = load(map.texture)
	thumbnail.modulate = Color.WHITE if _is_unlocked(map.id) else Color(0.42, 0.38, 0.48, 1.0)
	card.add_child(thumbnail)
	var map_name := _label(map.name, 9, PAPER)
	map_name.position = Vector2(7, 59)
	map_name.size = Vector2(143, 14)
	map_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(map_name)
	var map_subtitle := _label(map.subtitle, 7, MUTED)
	map_subtitle.position = Vector2(7, 74)
	map_subtitle.size = Vector2(143, 11)
	map_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(map_subtitle)
	if not _is_unlocked(map.id):
		var locked := _label("BLOQUEADO", 7, MUTED)
		locked.position = Vector2(4, 18)
		locked.size = Vector2(149, 16)
		locked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(locked)
	card.pressed.connect(_on_map_pressed.bind(index))
	return card

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _flat(background: Color, border: Color, corners: int, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corners)
	return style

func _is_unlocked(map_id: String) -> bool:
	var gdata := get_node_or_null("/root/GameData")
	if not gdata or not gdata.has_method("is_map_unlocked"):
		return true
	if map_id == "valle_del_fin":
		return gdata.is_map_unlocked(map_id) or gdata.is_map_unlocked("valley_of_end")
	if map_id == "torneo":
		return gdata.is_map_unlocked(map_id) or gdata.is_map_unlocked("tournament")
	return gdata.is_map_unlocked(map_id)

func _sync_initial_selection() -> void:
	var gdata := get_node_or_null("/root/GameData")
	if gdata:
		var selected_id: String = gdata.selected_map_id
		if selected_id == "valley_of_end":
			selected_id = "valle_del_fin"
		elif selected_id == "tournament":
			selected_id = "torneo"
		for index in range(MAPS.size()):
			if MAPS[index].id == selected_id:
				_map_index = index
				return
	_map_index = 0

func _update_selection(animate: bool = true) -> void:
	if _map_index < 0 or _map_index >= MAPS.size():
		_map_index = 0
	var current: Dictionary = MAPS[_map_index]
	_preview.texture = load(current.texture)
	if animate:
		_preview.modulate.a = 0.55
		var fade := create_tween()
		fade.tween_property(_preview, "modulate:a", 1.0, 0.16)
	_map_counter.text = "%02d / %02d" % [_map_index + 1, MAPS.size()]
	if _selection_marker and _map_index < _cards.size():
		_selection_marker.position = Vector2(_cards[_map_index].position.x + 72.5, 240.0)
	for index in range(_cards.size()):
		var selected := index == _map_index
		var unlocked := _is_unlocked(MAPS[index].id)
		var border := YELLOW if selected else (Color("51465f") if not unlocked else Color("685777"))
		var background := Color("372140") if selected else Color("20162f")
		var style := _flat(background, border, 0, 3 if selected else 1)
		_cards[index].add_theme_stylebox_override("normal", style)
		_cards[index].add_theme_stylebox_override("hover", _flat(Color("40264c"), ORANGE, 0, 2))
		_thumbnails[index].modulate = Color.WHITE if selected else Color(0.68, 0.66, 0.76, 1.0)

func _on_map_pressed(index: int) -> void:
	if _busy or not _is_unlocked(MAPS[index].id):
		return
	_map_index = index
	_update_selection()
	_play_ui_sound("res://assets/sounds/sfx/menu_move.wav")

func _move_selection(direction: int) -> void:
	if _busy:
		return
	for offset in range(1, MAPS.size() + 1):
		var candidate := posmod(_map_index + direction * offset, MAPS.size())
		if _is_unlocked(MAPS[candidate].id):
			_map_index = candidate
			_update_selection()
			_play_ui_sound("res://assets/sounds/sfx/menu_move.wav")
			return

func _unhandled_input(event: InputEvent) -> void:
	if _busy or not event.is_pressed() or (event is InputEventKey and event.echo):
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode in [KEY_ESCAPE, KEY_BACKSPACE]):
		get_viewport().set_input_as_handled()
		_return_to_characters()
	elif event.is_action_pressed("ui_left") or (event is InputEventKey and event.keycode in [KEY_A, KEY_LEFT]):
		get_viewport().set_input_as_handled()
		_move_selection(-1)
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and event.keycode in [KEY_D, KEY_RIGHT]):
		get_viewport().set_input_as_handled()
		_move_selection(1)
	elif event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F]:
		get_viewport().set_input_as_handled()
		_confirm_selection()

func _confirm_selection() -> void:
	if _busy:
		return
	var choice: Dictionary = MAPS[_map_index]
	if not _is_unlocked(choice.id):
		return
	_busy = true
	var gdata := get_node_or_null("/root/GameData")
	if gdata:
		gdata.selected_map_id = choice.id
		gdata.reset_match()
	_play_ui_sound("res://assets/sounds/sfx/menu_select.wav")
	var factory := get_node_or_null("/root/CharacterFactory")
	var target := "res://scenes/maps/valle_del_fin.tscn"
	if factory and factory.has_method("get_map_scene_path"):
		target = factory.get_map_scene_path(choice.id)
	if not ResourceLoader.exists(target):
		push_error("MapSelect: no se encontro la escena del mapa '%s'." % choice.id)
		_busy = false
		return
	get_tree().change_scene_to_file(target)

func _return_to_characters() -> void:
	if _busy:
		return
	_busy = true
	_play_ui_sound("res://assets/sounds/sfx/menu_back.wav")
	get_tree().change_scene_to_file("res://scenes/ui/character_select.tscn")

func _play_ui_sound(path: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if not audio:
		return
	if audio.has_method("play_ui_cue"):
		if path.contains("back"):
			audio.play_ui_cue("back")
		elif path.contains("select"):
			audio.play_ui_cue("start")
		else:
			audio.play_ui_cue("move")
	elif audio.has_method("play_ui") and ResourceLoader.exists(path):
		audio.play_ui(path, -7.0)

func _rescale_canvas() -> void:
	if not _canvas:
		return
	var viewport := get_viewport_rect().size
	var factor := minf(viewport.x / BASE_SIZE.x, viewport.y / BASE_SIZE.y)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (viewport - BASE_SIZE * factor) * 0.5

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_rescale_canvas()
