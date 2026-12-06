## shop_button.gd
## Botón estilo manga/arcade para la Tienda de Ecos.
## Soporta estados: normal (disponible), activo (hover/focus), deshabilitado (saldo insuficiente),
## adquirido (owned) y botón de retorno [ESC] · VOLVER.
extends Button

var owned: bool = false
var is_back_button: bool = false
var custom_font: Font = null
var label_font_size: int = 16

func polygon() -> PackedVector2Array:
	var slant := 12.0 if is_back_button else 14.0
	return PackedVector2Array([
		Vector2(slant, 0.0),
		Vector2(size.x, 0.0),
		Vector2(size.x - slant, size.y),
		Vector2(0.0, size.y)
	])

func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, polygon())

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color.TRANSPARENT)
	add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	add_theme_color_override("font_disabled_color", Color.TRANSPARENT)

func _draw() -> void:
	var w := size.x
	var h := size.y
	var slant := 12.0 if is_back_button else 14.0
	var p := polygon()
	var active := not disabled and (is_hovered() or has_focus())
	var font_to_use: Font = custom_font if custom_font else preload("res://assets/ui/brand/game_text.tres")

	# Sombra proyectada manga
	var shadow := PackedVector2Array()
	for pt in p:
		shadow.append(pt + Vector2(3.0, 4.0))
	draw_colored_polygon(shadow, Color("07040d"))

	if is_back_button:
		var bg_col := Color("ffd23f") if active else Color("1c122d")
		var border_col := Color("120b1c") if active else Color("f28c28")
		draw_colored_polygon(p, bg_col)
		var outline := p.duplicate()
		outline.append(p[0])
		draw_polyline(outline, border_col, 2.0, true)
		# Tecla [ESC] + texto VOLVER
		var key_rect := Rect2(26.0, 7.0, 42.0, h - 14.0)
		draw_rect(key_rect, Color("120b1c") if active else Color("f4eee5"), true)
		draw_rect(key_rect, Color("ffd23f") if active else Color("120b1c"), false, 1.5)
		draw_string(font_to_use, Vector2(key_rect.position.x, h * 0.5 + 5.0), "ESC", HORIZONTAL_ALIGNMENT_CENTER, key_rect.size.x, 12, Color("ffd23f") if active else Color("120b1c"))
		draw_string(font_to_use, Vector2(72.0, h * 0.5 + 6.0), "·  VOLVER", HORIZONTAL_ALIGNMENT_LEFT, w - 82.0, 14, Color("120b1c") if active else Color("f4eee5"))
		return

	# Botón de personaje en tienda
	var top_col: Color
	var bot_col: Color
	var edge_col: Color
	var txt_col: Color
	var icon_col: Color

	if active:
		top_col = Color("ffe666")
		bot_col = Color("f28c28")
		edge_col = Color("120b1c")
		txt_col = Color("120b1c")
		icon_col = Color("120b1c")
	elif owned:
		top_col = Color("2e2046")
		bot_col = Color("1d142e")
		edge_col = Color("ffd23f")
		txt_col = Color("ffd23f")
		icon_col = Color("ffd23f")
	elif disabled:
		top_col = Color("3a3347")
		bot_col = Color("292333")
		edge_col = Color("7b6e90")
		txt_col = Color("b6adc4")
		icon_col = Color("a298b2")
	else:
		top_col = Color("3d2761")
		bot_col = Color("22143a")
		edge_col = Color("ffd23f")
		txt_col = Color.WHITE
		icon_col = Color("ffd23f")

	var mid_l := Vector2(slant * 0.5, h * 0.5)
	var mid_r := Vector2(w - slant * 0.5, h * 0.5)
	draw_colored_polygon(PackedVector2Array([p[0], p[1], mid_r, mid_l]), top_col)
	draw_colored_polygon(PackedVector2Array([mid_l, mid_r, p[2], p[3]]), bot_col)

	# Línea sutil de bisel superior
	draw_line(p[0] + Vector2(3.0, 2.0), p[1] + Vector2(-3.0, 2.0), Color(1.0, 1.0, 1.0, 0.35 if active else 0.16), 1.5, true)

	# Franjas diagonales en ambos extremos
	for i in range(2):
		var lx := 22.0 + i * 7.0
		draw_line(Vector2(lx, 8.0), Vector2(lx - 9.0, h - 8.0), Color(edge_col, 0.65), 2.0, true)
		var rx := w - 22.0 - i * 7.0
		draw_line(Vector2(rx + 6.0, 8.0), Vector2(rx - 3.0, h - 8.0), Color(edge_col, 0.65), 2.0, true)

	# Contorno exterior
	var outline := p.duplicate()
	outline.append(p[0])
	draw_polyline(outline, edge_col, 2.5 if active else 2.0, true)

	# Centrar conjunto [icono + texto]
	var text_w := font_to_use.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size).x
	var icon_gap := 24.0
	var start_x := (w - (text_w + icon_gap)) * 0.5
	var icon_center := Vector2(start_x + 8.0, h * 0.5)

	if owned:
		# Ícono de verificación dorado
		draw_polyline(PackedVector2Array([
			icon_center + Vector2(-6.0, 0.0),
			icon_center + Vector2(-1.5, 5.0),
			icon_center + Vector2(7.0, -5.0)
		]), icon_col, 2.5, true)
	elif disabled:
		# Candado cerrado
		draw_arc(icon_center + Vector2(0.0, -3.5), 4.5, PI, TAU, 12, icon_col, 2.0, true)
		draw_rect(Rect2(icon_center + Vector2(-6.0, -2.0), Vector2(12.0, 10.0)), icon_col, true)
		draw_circle(icon_center + Vector2(0.0, 2.5), 1.6, bot_col)
	else:
		# Candado abierto / listo para desbloquear
		draw_arc(icon_center + Vector2(-1.5, -5.0), 4.5, PI * 0.9, TAU * 0.9, 12, icon_col, 2.0, true)
		draw_rect(Rect2(icon_center + Vector2(-6.0, -1.5), Vector2(12.0, 9.5)), icon_col, true)
		draw_circle(icon_center + Vector2(0.0, 2.8), 1.6, bot_col)

	# Sombra del texto si no está activo (mayor contraste)
	var text_pos := Vector2(start_x + icon_gap, h * 0.5 + label_font_size * 0.36)
	if not active:
		draw_string(font_to_use, text_pos + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color("090512"))
	draw_string(font_to_use, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, txt_col)
