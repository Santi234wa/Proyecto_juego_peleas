## Pantalla manga de victoria con resultados reales de la sesión actual.
class_name VictoryScreenUI
extends CanvasLayer

signal back_to_menu_requested()

const INK := Color("151019")
const PANEL := Color("1c142b")
const PURPLE := Color("3a2f55")
const ORANGE := Color("f28c28")
const YELLOW := Color("ffd23f")
const PAPER := Color("f4eee5")
const MUTED := Color("b9b1c3")
const CHARACTER_SELECT_SCENE := "res://scenes/ui/character_select.tscn"

@export var main_menu_scene_path: String = "res://scenes/ui/main_menu.tscn"

var _winner_key := ""
var _has_setup := false
var _busy := false
var _panel: Control
var _btn_rematch: Button
var _btn_characters: Button
var _btn_menu: Button
var _victory_title: Label
var _winner_group: Control
var _stats_group: Control
var _button_group: Control
var _stat_row_groups: Array[Control] = []

func _ready() -> void:
	layer = 130
	_connect_to_game_data()

func _connect_to_game_data() -> void:
	var game_data := get_node_or_null("/root/GameData")
	if game_data and game_data.has_signal("match_finished"):
		if not game_data.match_finished.is_connected(setup_victory):
			game_data.match_finished.connect(setup_victory)

func setup_victory(winner_key: String) -> void:
	if _has_setup or winner_key not in ["player1", "player2"]:
		return
	_has_setup = true
	_winner_key = winner_key
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_ui_cue"):
		am.play_ui_cue("reward")
	_freeze_combatants()
	_build_ui()

func _freeze_combatants() -> void:
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	for node in tree.current_scene.find_children("*", "CharacterBase", true, false):
		if node is CharacterBody2D:
			node.velocity = Vector2.ZERO
			node.set_physics_process(false)
			node.set_process_unhandled_input(false)

func _build_ui() -> void:
	var game_data := get_node_or_null("/root/GameData")
	var viewport_size := get_viewport().get_visible_rect().size
	var fit := minf(1.0, minf((viewport_size.x - 28.0) / 800.0, (viewport_size.y - 24.0) / 540.0))
	fit = maxf(0.55, fit)
	var overlay := Control.new()
	overlay.name = "VictoryOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.018, 0.045, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)

	_panel = Control.new()
	_panel.name = "VictoryMangaPanel"
	_panel.size = Vector2(800, 540)
	_panel.scale = Vector2.ONE * fit
	_panel.position = (viewport_size - _panel.size * fit) * 0.5
	_panel.pivot_offset = _panel.size * 0.5
	_panel.draw.connect(_draw_panel)
	overlay.add_child(_panel)

	_panel.modulate.a = 0.0
	var header_tag := _label("ECOS  •  RESULTADO FINAL", 10, PAPER)
	header_tag.position = Vector2(235, 7)
	header_tag.size = Vector2(330, 17)
	header_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(header_tag)
	_victory_title = _label("VICTORIA", 49, YELLOW)
	_victory_title.position = Vector2(175, 17)
	_victory_title.size = Vector2(450, 66)
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_color_override("font_outline_color", INK)
	_victory_title.add_theme_constant_override("outline_size", 7)
	_victory_title.modulate.a = 0.0
	_victory_title.pivot_offset = _victory_title.size * 0.5
	_victory_title.scale = Vector2(0.86, 0.86)
	_panel.add_child(_victory_title)
	_victory_title.add_theme_font_override("font", preload("res://assets/ui/brand/ecos.fnt"))
	_victory_title.add_theme_color_override("font_color", Color.WHITE)

	var winner_id := _get_winner_character_id(game_data)
	var loser_key := "player2" if _winner_key == "player1" else "player1"
	_winner_group = Control.new()
	_winner_group.name = "WinnerCelebration"
	_winner_group.position = Vector2(28, 78)
	_winner_group.size = Vector2(744, 158)
	_winner_group.modulate.a = 0.0
	_panel.add_child(_winner_group)
	_winner_group.draw.connect(_draw_winner_splash.bind(_winner_group))
	_add_winner_banner(_winner_group, winner_id)
	_add_winner_sprite(_winner_group, winner_id)
	var winner_name := "JUGADOR 1" if _winner_key == "player1" else "JUGADOR 2"
	if game_data and game_data.has_method("get_character_display_name"):
		winner_name = game_data.get_character_display_name(_winner_key).to_upper()
	var champion := _label("★  CAMPEÓN  ★", 13, ORANGE)
	champion.position = Vector2(292, 25)
	champion.size = Vector2(420, 22)
	_winner_group.add_child(champion)
	var winner := _label(winner_name, 34, PAPER)
	winner.name = "WinnerName"
	winner.position = Vector2(290, 47)
	winner.size = Vector2(430, 47)
	winner.add_theme_color_override("font_outline_color", INK)
	winner.add_theme_constant_override("outline_size", 4)
	_winner_group.add_child(winner)
	var wins: Dictionary = game_data.round_wins if game_data and game_data.get("round_wins") is Dictionary else {}
	var win_count := int(wins.get(_winner_key, 0))
	var loss_count := int(wins.get(loser_key, 0))
	var result_line := _label("GANÓ %d RONDA%s A %d" % [win_count, "" if win_count == 1 else "S", loss_count], 16, YELLOW)
	result_line.position = Vector2(293, 96)
	result_line.size = Vector2(420, 27)
	_winner_group.add_child(result_line)

	var stats: Dictionary = game_data.combat_stats if game_data and game_data.get("combat_stats") is Dictionary else {}
	_stats_group = Control.new()
	_stats_group.name = "CombatComparison"
	_stats_group.position = Vector2.ZERO
	_stats_group.size = _panel.size
	_stats_group.modulate.a = 0.0
	_panel.add_child(_stats_group)
	_draw_stats_table(game_data, stats)
	_build_buttons()
	_btn_rematch.disabled = true
	_btn_characters.disabled = true
	_btn_menu.disabled = true
	_button_group.modulate.a = 0.0

	_panel.position.x += 18.0 * fit
	var entrance := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrance.tween_property(_panel, "position:x", (viewport_size.x - _panel.size.x * fit) * 0.5, 0.24)
	entrance.parallel().tween_property(_panel, "modulate:a", 1.0, 0.18)
	entrance.tween_property(_victory_title, "modulate:a", 1.0, 0.18)
	entrance.parallel().tween_property(_victory_title, "scale", Vector2.ONE, 0.22)
	entrance.tween_property(_winner_group, "modulate:a", 1.0, 0.24)
	entrance.tween_property(_stats_group, "modulate:a", 1.0, 0.10)
	for row_group in _stat_row_groups:
		entrance.tween_interval(0.045)
		entrance.tween_property(row_group, "modulate:a", 1.0, 0.075)
	entrance.tween_property(_button_group, "modulate:a", 1.0, 0.16)
	entrance.tween_callback(_enable_action_buttons)

func _draw_panel() -> void:
	var w := _panel.size.x
	var h := _panel.size.y
	var shape := PackedVector2Array([Vector2(30, 0), Vector2(w - 2, 0), Vector2(w - 30, h), Vector2(0, h), Vector2(0, 30)])
	var shadow := PackedVector2Array([Vector2(38, 8), Vector2(w, 8), Vector2(w - 24, h), Vector2(8, h), Vector2(8, 38)])
	_panel.draw_colored_polygon(shadow, Color("08060c"))
	_panel.draw_colored_polygon(shape, PANEL)
	_panel.draw_polyline(PackedVector2Array([Vector2(30, 1), Vector2(w - 2, 1), Vector2(w - 30, h - 1), Vector2(1, h - 1), Vector2(1, 30), Vector2(30, 1)]), Color("050408"), 7.0, false)
	_panel.draw_polyline(PackedVector2Array([Vector2(30, 2), Vector2(w - 4, 2), Vector2(w - 32, h - 2), Vector2(3, h - 2), Vector2(3, 30), Vector2(30, 2)]), YELLOW, 2.0, false)
	_panel.draw_colored_polygon(PackedVector2Array([Vector2(35, 5), Vector2(212, 5), Vector2(203, 11), Vector2(31, 11)]), ORANGE)
	# Speed cuts frame the title and echo the game's manga panel language.
	_panel.draw_colored_polygon(PackedVector2Array([Vector2(48, 82), Vector2(246, 82), Vector2(218, 88), Vector2(43, 88)]), ORANGE)
	_panel.draw_colored_polygon(PackedVector2Array([Vector2(w - 246, 82), Vector2(w - 48, 82), Vector2(w - 43, 88), Vector2(w - 218, 88)]), YELLOW)
	for index in range(5):
		var y := 101.0 + index * 14.0
		_panel.draw_line(Vector2(16, y), Vector2(43 + index * 4, y - 8), Color(ORANGE, 0.65), 2.0, false)
		_panel.draw_line(Vector2(w - 16, y), Vector2(w - 43 - index * 4, y - 8), Color(YELLOW, 0.6), 2.0, false)

func _draw_winner_splash(target: Control) -> void:
	var w := target.size.x
	var h := target.size.y
	target.draw_colored_polygon(PackedVector2Array([Vector2(0, 13), Vector2(w, 0), Vector2(w - 16, h - 9), Vector2(15, h), Vector2(0, h - 17)]), Color("25152f"))
	target.draw_colored_polygon(PackedVector2Array([Vector2(0, 13), Vector2(65, 8), Vector2(227, h - 8), Vector2(15, h), Vector2(0, h - 17)]), Color("622b26"))
	target.draw_colored_polygon(PackedVector2Array([Vector2(11, 18), Vector2(37, 16), Vector2(196, h - 11), Vector2(167, h - 10)]), Color("f28c28"))
	target.draw_colored_polygon(PackedVector2Array([Vector2(w - 150, 8), Vector2(w - 13, 1), Vector2(w - 18, 8), Vector2(w - 153, 17)]), Color("8a50b8"))
	target.draw_polyline(PackedVector2Array([Vector2(0, 13), Vector2(w, 0), Vector2(w - 16, h - 9), Vector2(15, h), Vector2(0, h - 17), Vector2(0, 13)]), YELLOW, 2.0, false)
	for index in range(7):
		target.draw_line(Vector2(14 + index * 20, 20), Vector2(53 + index * 20, 9), Color(1.0, 0.82, 0.25, 0.24), 1.0, false)

func _draw_stats_table(game_data: Node, stats: Dictionary) -> void:
	var p1_name := "JUGADOR 1"
	var p2_name := "JUGADOR 2"
	if game_data and game_data.has_method("get_character_display_name"):
		p1_name = game_data.get_character_display_name("player1").to_upper()
		p2_name = game_data.get_character_display_name("player2").to_upper()
	var stats_title := _label("DATOS DEL COMBATE", 12, YELLOW)
	stats_title.position = Vector2(41, 244)
	stats_title.size = Vector2(270, 20)
	_stats_group.add_child(stats_title)
	var duration_label := _label("DURACIÓN  %s" % _format_duration(float(stats.get("duration", 0.0))), 12, PAPER)
	duration_label.position = Vector2(535, 244)
	duration_label.size = Vector2(224, 20)
	duration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_group.add_child(duration_label)
	var p1_header := _label("J1  " + p1_name, 12, ORANGE)
	p1_header.position = Vector2(45, 267)
	p1_header.size = Vector2(210, 21)
	p1_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_group.add_child(p1_header)
	var center_header := _label("DUELO ESTADÍSTICO", 10, MUTED)
	center_header.position = Vector2(278, 267)
	center_header.size = Vector2(244, 21)
	center_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_group.add_child(center_header)
	var p2_header := _label("J2  " + p2_name, 12, Color("67d8f4"))
	p2_header.position = Vector2(545, 267)
	p2_header.size = Vector2(210, 21)
	p2_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_group.add_child(p2_header)
	var line := ColorRect.new()
	line.position = Vector2(38, 289)
	line.size = Vector2(724, 2)
	line.color = ORANGE
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_group.add_child(line)
	var hits: Dictionary = stats.get("hits", {})
	var damage: Dictionary = stats.get("damage", {})
	var max_combo: Dictionary = stats.get("max_combo", {})
	var wins: Dictionary = game_data.round_wins if game_data and game_data.get("round_wins") is Dictionary else stats.get("round_wins", {})
	var metrics := [
		["GOLPES CONECTADOS", float(hits.get("player1", 0)), float(hits.get("player2", 0)), str(int(hits.get("player1", 0))), str(int(hits.get("player2", 0)))],
		["DAÑO CAUSADO", float(damage.get("player1", 0.0)), float(damage.get("player2", 0.0)), "%.1f" % float(damage.get("player1", 0.0)), "%.1f" % float(damage.get("player2", 0.0))],
		["COMBO MÁXIMO", float(max_combo.get("player1", 0)), float(max_combo.get("player2", 0)), "%d HITS" % int(max_combo.get("player1", 0)), "%d HITS" % int(max_combo.get("player2", 0))],
		["RONDAS GANADAS", float(wins.get("player1", 0)), float(wins.get("player2", 0)), str(int(wins.get("player1", 0))), str(int(wins.get("player2", 0)))]
	]
	_stat_row_groups.clear()
	for index in range(metrics.size()):
		var y := 293.0 + index * 39.0
		var row_group := Control.new()
		row_group.name = "StatDuelRow%d" % index
		row_group.position = Vector2(0, y)
		row_group.size = Vector2(800, 38)
		row_group.modulate.a = 0.0
		_stats_group.add_child(row_group)
		_stat_row_groups.append(row_group)
		var row_name := _label(metrics[index][0], 11, PAPER)
		row_name.position = Vector2(275, 0)
		row_name.size = Vector2(250, 23)
		row_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row_group.add_child(row_name)
		var p1_value := _label(metrics[index][3], 14, YELLOW)
		p1_value.position = Vector2(45, -1)
		p1_value.size = Vector2(108, 25)
		p1_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row_group.add_child(p1_value)
		var comparison_max := maxf(float(metrics[index][1]), float(metrics[index][2]))
		_add_stat_bar(row_group, 156, 9, 112, float(metrics[index][1]), comparison_max, ORANGE, true)
		_add_stat_bar(row_group, 532, 9, 112, float(metrics[index][2]), comparison_max, Color("67d8f4"))
		var p2_value := _label(metrics[index][4], 14, Color("67d8f4"))
		p2_value.position = Vector2(647, -1)
		p2_value.size = Vector2(108, 25)
		p2_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row_group.add_child(p2_value)
		if index < metrics.size() - 1:
			var separator := ColorRect.new()
			separator.position = Vector2(42, 32)
			separator.size = Vector2(716, 1)
			separator.color = Color(0.48, 0.36, 0.63, 0.55)
			separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_group.add_child(separator)

func _add_stat_bar(parent: Control, x: float, y: float, width: float, value: float, maximum: float, color: Color, from_right: bool = false) -> void:
	var track := ColorRect.new()
	track.position = Vector2(x, y)
	track.size = Vector2(width, 8)
	track.color = Color("30263d")
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(track)
	var fill := ColorRect.new()
	var ratio := clampf(value / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	var fill_width := width * ratio
	fill.position = Vector2(x + (width - fill_width if from_right else 0.0), y)
	fill.size = Vector2(fill_width, 8)
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(fill)
	var shine := ColorRect.new()
	shine.position = Vector2(fill.position.x, y)
	shine.size = Vector2(fill_width, 2)
	shine.color = color.lightened(0.28)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shine)

func _build_buttons() -> void:
	_button_group = Control.new()
	_button_group.name = "VictoryActions"
	_button_group.size = _panel.size
	_panel.add_child(_button_group)
	_btn_rematch = _create_styled_button("»  REVANCHA  «", YELLOW, true, Vector2(39, 478), Vector2(210, 42))
	_btn_rematch.name = "RematchButton"
	_btn_rematch.pressed.connect(_on_rematch_pressed)
	_button_group.add_child(_btn_rematch)
	_btn_characters = _create_styled_button("PERSONAJES", ORANGE, false, Vector2(295, 478), Vector2(210, 42), "back")
	_btn_characters.name = "CharacterSelectButton"
	_btn_characters.pressed.connect(_on_character_select_pressed)
	_button_group.add_child(_btn_characters)
	_btn_menu = _create_styled_button("MENÚ PRINCIPAL", Color("67d8f4"), false, Vector2(551, 478), Vector2(210, 42), "back")
	_btn_menu.name = "MenuButton"
	_btn_menu.pressed.connect(_on_menu_pressed)
	_button_group.add_child(_btn_menu)

func _create_styled_button(button_text: String, accent: Color, primary: bool, at: Vector2, dimensions: Vector2, press_cue: String = "confirm") -> Button:
	var button := Button.new()
	button.text = button_text
	button.position = at
	button.size = dimensions
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", INK if primary else PAPER)
	button.add_theme_color_override("font_hover_color", INK if primary else YELLOW)
	button.add_theme_color_override("font_pressed_color", INK)
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", empty)
	var graphic := _add_angular_button_graphic(button.position, button.size, accent, primary)
	button.mouse_entered.connect(func():
		graphic.color = accent if primary else Color("3a2f55")
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("move"))
	button.mouse_exited.connect(func(): graphic.color = YELLOW if primary else Color("261a37"))
	button.focus_entered.connect(func():
		graphic.color = YELLOW.lightened(0.12) if primary else accent
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue") and button.is_visible_in_tree():
			am.play_ui_cue("move"))
	button.focus_exited.connect(func(): graphic.color = YELLOW if primary else Color("261a37"))
	button.pressed.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue(press_cue))
	return button

func _add_angular_button_graphic(at: Vector2, dimensions: Vector2, accent: Color, primary: bool) -> Polygon2D:
	var points := PackedVector2Array([Vector2(12, 0), Vector2(dimensions.x, 0), Vector2(dimensions.x - 12, dimensions.y), Vector2(0, dimensions.y)])
	var shadow := Polygon2D.new()
	shadow.position = at + Vector2(5, 5)
	shadow.polygon = points
	shadow.color = Color("08060c")
	_button_group.add_child(shadow)
	var graphic := Polygon2D.new()
	graphic.position = at
	graphic.polygon = points
	graphic.color = YELLOW if primary else Color("261a37")
	_button_group.add_child(graphic)
	var outline := Line2D.new()
	outline.position = at
	outline.points = PackedVector2Array([Vector2(12, 1), Vector2(dimensions.x - 1, 1), Vector2(dimensions.x - 13, dimensions.y - 1), Vector2(1, dimensions.y - 1), Vector2(12, 1)])
	outline.width = 3.0
	outline.default_color = Color("08060c") if primary else accent
	_button_group.add_child(outline)
	var accent_cut := Line2D.new()
	accent_cut.position = at
	accent_cut.points = PackedVector2Array([Vector2(22, 5), Vector2(7, dimensions.y - 4)])
	accent_cut.width = 3.0
	accent_cut.default_color = ORANGE if primary else accent
	_button_group.add_child(accent_cut)
	return graphic

func _enable_action_buttons() -> void:
	if is_instance_valid(_btn_rematch):
		_btn_rematch.disabled = false
		_btn_rematch.grab_focus()
	if is_instance_valid(_btn_characters):
		_btn_characters.disabled = false
	if is_instance_valid(_btn_menu):
		_btn_menu.disabled = false

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 2)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _get_winner_character_id(game_data: Node) -> String:
	if not game_data:
		return ""
	var data = game_data.player1_data if _winner_key == "player1" else game_data.player2_data
	return data.id if data else ""

func _add_winner_sprite(parent: Control, character_id: String) -> void:
	var normalized_id := "goku" if character_id == "goku_echo" else character_id
	var scene_path := "res://scenes/characters/%s.tscn" % normalized_id
	if not ResourceLoader.exists(scene_path):
		return
	var packed := load(scene_path) as PackedScene
	if not packed:
		return
	var character := packed.instantiate()
	var source_sprite := character.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if not source_sprite or not source_sprite.sprite_frames:
		character.free()
		return
	var victory_sprite := AnimatedSprite2D.new()
	victory_sprite.name = "WinnerCharacterSprite"
	victory_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	victory_sprite.sprite_frames = source_sprite.sprite_frames.duplicate()
	victory_sprite.centered = true
	victory_sprite.position = Vector2(137, 50)
	victory_sprite.scale = Vector2(3.0, 3.0)
	var animation := "idle" if victory_sprite.sprite_frames.has_animation("idle") else "stand"
	if not victory_sprite.sprite_frames.has_animation(animation):
		var names := victory_sprite.sprite_frames.get_animation_names()
		if names.is_empty():
			character.free()
			return
		animation = names[0]
	parent.add_child(victory_sprite)
	victory_sprite.play(animation)
	character.free()

func _add_winner_banner(parent: Control, character_id: String) -> void:
	var normalized_id := "goku" if character_id == "goku_echo" else character_id
	var banner_path := "res://assets/ui/menu/banner_%s.png" % normalized_id
	if not ResourceLoader.exists(banner_path):
		return
	var art := TextureRect.new()
	art.name = "WinnerMangaBanner"
	art.position = Vector2(264, 7)
	art.size = Vector2(470, 143)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.texture = load(banner_path)
	art.modulate = Color(1.0, 1.0, 1.0, 0.28)
	parent.add_child(art)
	var tint := ColorRect.new()
	tint.position = art.position
	tint.size = art.size
	tint.color = Color(0.12, 0.07, 0.22, 0.48)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tint)

func _format_duration(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	return "%02d:%02d" % [total / 60, total % 60]

func _on_rematch_pressed() -> void:
	if _busy:
		return
	_busy = true
	var game_data := get_node_or_null("/root/GameData")
	if game_data and game_data.has_method("reset_match"):
		game_data.reset_match()
	queue_free()
	var tree := get_tree()
	if tree:
		tree.reload_current_scene()

func _on_character_select_pressed() -> void:
	if _busy:
		return
	_busy = true
	var game_data := get_node_or_null("/root/GameData")
	if game_data and game_data.has_method("reset_match"):
		game_data.reset_match()
	var tree := get_tree()
	if tree and ResourceLoader.exists(CHARACTER_SELECT_SCENE):
		queue_free()
		tree.change_scene_to_file(CHARACTER_SELECT_SCENE)
	else:
		_busy = false

func _on_menu_pressed() -> void:
	if _busy:
		return
	_busy = true
	emit_signal("back_to_menu_requested")
	var game_data := get_node_or_null("/root/GameData")
	if game_data and game_data.has_signal("back_to_menu_requested"):
		game_data.emit_signal("back_to_menu_requested")
	var tree := get_tree()
	if tree and ResourceLoader.exists(main_menu_scene_path):
		if game_data and game_data.has_method("reset_match"):
			game_data.reset_match()
		queue_free()
		tree.change_scene_to_file(main_menu_scene_path)
	else:
		_busy = false
