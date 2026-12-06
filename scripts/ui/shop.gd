## shop.gd
## Tienda de Ecos de DRAGON BALL: ECOS
## Diseño visual estilo manga/arcade coherente con MainMenu, CharacterSelect y MapSelect.
extends Control

const GOLD := Color("ffd23f")
const ORANGE := Color("f28c28")
const INK := Color("120b1e")
const PAPER := Color("f4eee5")
const PURPLE_MID := Color("2b1946")
const PURPLE_DEEP := Color("130a20")

const BASE_W := 1152.0
const BASE_H := 648.0

const ShopButton := preload("res://scripts/ui/shop_button.gd")
const AURA_SHADER := preload("res://shaders/shop_aura.gdshader")
const PORTRAIT_SHADER := preload("res://shaders/shop_portrait.gdshader")
const CHROMA_SHADER := preload("res://assets/sprites/madara/susanoo/chroma.gdshader")

const ITEMS := [
	{
		"id": "goku_ui",
		"title": "GOKU · ULTRA INSTINTO",
		"sprite": "res://assets/ui/shop/goku_ui.png",
		"portrait": "res://assets/ui/menu/banner_goku.png",
		"portrait_crop": Vector4(0.11, 0.09, 0.78, 0.46),
		"portrait_tint": Color(0.86, 0.83, 1.0, 0.36),
		"portrait_fill": Color(0.56, 0.50, 0.84, 0.16),
		"aura_outer": Color(0.58, 0.50, 1.0, 0.46),
		"aura_mid": Color(0.88, 0.86, 1.0, 0.80),
		"aura_core": Color(1.0, 1.0, 1.0, 0.96),
		"energy": Color("c7bfff"),
		"feet_offset": 29.0
	},
	{
		"id": "vegetto_blue",
		"title": "VEGETTO · BLUE",
		"sprite": "res://assets/ui/shop/vegetto_blue.png",
		"portrait": "res://assets/ui/menu/banner_vegetto.png",
		"portrait_crop": Vector4(0.05, 0.07, 0.79, 0.58),
		"portrait_tint": Color(0.38, 0.84, 1.0, 0.36),
		"portrait_fill": Color(0.16, 0.52, 0.86, 0.18),
		"aura_outer": Color(0.0, 0.44, 1.0, 0.50),
		"aura_mid": Color(0.24, 0.82, 1.0, 0.82),
		"aura_core": Color(0.86, 0.98, 1.0, 0.96),
		"energy": Color("37ccff"),
		"feet_offset": 34.0
	}
]

var balance: Label
var buttons: Dictionary = {}
var notice: Label
var board: Control
var back_button: ShopButton
var elapsed: float = 0.0

var _bold_font: FontVariation
var _italic_font: FontVariation
var _aura_materials: Array[ShaderMaterial] = []
var _sprite_nodes: Array[TextureRect] = []
var _sprite_base_pos: Array[Vector2] = []
var _nav_order: Array[Control] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_setup_fonts()

	var outer_bg := ColorRect.new()
	outer_bg.name = "OuterBackground"
	outer_bg.color = PURPLE_DEEP
	outer_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outer_bg)

	board = Control.new()
	board.name = "ShopBoard"
	board.size = Vector2(BASE_W, BASE_H)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	board.draw.connect(_paint)

	resized.connect(_layout)
	_layout()

	_build_header()
	_build_character_cards()
	_build_notice_bar()
	_build_info_panel()
	_build_footer()
	_configure_focus_navigation()
	_refresh()

func _setup_fonts() -> void:
	var base: Font = preload("res://assets/ui/brand/game_text.tres")

	_bold_font = FontVariation.new()
	_bold_font.base_font = base
	_bold_font.variation_embolden = 0.55

	_italic_font = FontVariation.new()
	_italic_font.base_font = base
	_italic_font.variation_embolden = 0.65
	_italic_font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.20, 1.0), Vector2.ZERO)

func _build_header() -> void:
	var logo := _texture("res://assets/ui/brand/ecos.png", Rect2(14, 4, 214, 72), false, CanvasItem.TEXTURE_FILTER_LINEAR)
	logo.name = "HeaderLogo"

	var title := _label("TIENDA DE ECOS", Rect2(298, 12, 514, 58), 38, GOLD, _italic_font)
	title.name = "ShopTitle"
	title.add_theme_font_override("font", preload("res://assets/ui/brand/ecos.fnt"))
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("080410"))
	title.add_theme_constant_override("outline_size", 7)

	var coins_lbl := _label("MONEDAS", Rect2(902, 22, 96, 38), 15, GOLD, _italic_font)
	coins_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	balance = _label("0", Rect2(1008, 15, 96, 52), 29, Color.WHITE, _italic_font)
	balance.name = "BalanceLabel"
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	balance.add_theme_color_override("font_outline_color", Color("080410"))
	balance.add_theme_constant_override("outline_size", 4)

func _build_character_cards() -> void:
	var card_w := 532.0
	var gap := 32.0
	var start_x := (BASE_W - (card_w * 2.0 + gap)) * 0.5
	var card_y := 106.0

	for i in range(ITEMS.size()):
		var item: Dictionary = ITEMS[i]
		var id: String = item["id"]
		var x := start_x + i * (card_w + gap)

		# Título en la banda amarilla superior de la tarjeta
		var card_title := _label(item["title"], Rect2(x + 28, card_y + 7, 430, 40), 23, Color("120b1c"), _italic_font)
		card_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

		# Contenedor interior recortado para retrato de fondo, aura y luchador
		var interior := Control.new()
		interior.name = "CardInterior_%s" % id
		interior.position = Vector2(x + 12, card_y + 50)
		interior.size = Vector2(card_w - 24, 244)
		interior.clip_contents = true
		interior.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(interior)

		# 1. Retrato manga grande de fondo con baja opacidad
		var portrait := TextureRect.new()
		portrait.name = "Portrait_%s" % id
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.position = Vector2(174, -10)
		portrait.size = Vector2(334, 224)
		portrait.texture = load(item["portrait"])
		var p_mat := ShaderMaterial.new()
		p_mat.shader = PORTRAIT_SHADER
		p_mat.set_shader_parameter("uv_crop", item["portrait_crop"])
		p_mat.set_shader_parameter("tint_color", item["portrait_tint"])
		p_mat.set_shader_parameter("fill_color", item["portrait_fill"])
		portrait.material = p_mat
		interior.add_child(portrait)

		# 2. Aura de Ki animada detrás del sprite del personaje
		var aura_rect := ColorRect.new()
		aura_rect.name = "Aura_%s" % id
		aura_rect.position = Vector2(8, 12)
		aura_rect.size = Vector2(216, 226)
		aura_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var a_mat := ShaderMaterial.new()
		a_mat.shader = AURA_SHADER
		a_mat.set_shader_parameter("outer_color", item["aura_outer"])
		a_mat.set_shader_parameter("mid_color", item["aura_mid"])
		a_mat.set_shader_parameter("core_color", item["aura_core"])
		aura_rect.material = a_mat
		_aura_materials.append(a_mat)
		interior.add_child(aura_rect)

		# 3. Sprite pixel art del personaje con respiración sutil
		var sprite := TextureRect.new()
		sprite.name = "Sprite_%s" % id
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp_pos := Vector2(16, 18 + item["feet_offset"])
		sprite.position = sp_pos
		sprite.size = Vector2(200, 200)
		sprite.pivot_offset = Vector2(100, 190)
		sprite.texture = load(item["sprite"])
		var c_mat := ShaderMaterial.new()
		c_mat.shader = CHROMA_SHADER
		sprite.material = c_mat
		interior.add_child(sprite)
		_sprite_nodes.append(sprite)
		_sprite_base_pos.append(sp_pos)

		# 4. Bloque informativo derecho: etiqueta EN DESARROLLO + estado + descripción
		var dev_lbl := _label("EN DESARROLLO", Rect2(x + 252, card_y + 172, 246, 28), 14, GOLD, _italic_font)
		dev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dev_lbl.add_theme_color_override("font_outline_color", Color("0d0714"))
		dev_lbl.add_theme_constant_override("outline_size", 3)

		var status_lbl := _label("Aún no jugable.", Rect2(x + 276, card_y + 206, 224, 26), 17, Color.WHITE, _bold_font)
		status_lbl.add_theme_color_override("font_outline_color", Color("0a0512"))
		status_lbl.add_theme_constant_override("outline_size", 3)

		var desc_lbl := _label("Puedes adquirir su desbloqueo\npara cuando esté listo.", Rect2(x + 258, card_y + 234, 246, 52), 14, Color("dfd6ee"), _bold_font)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_outline_color", Color("0a0512"))
		desc_lbl.add_theme_constant_override("outline_size", 2)

		# 5. Botón inferior de compra / desbloqueo
		var btn := ShopButton.new()
		btn.name = "BuyButton_%s" % id
		btn.custom_font = _italic_font
		btn.label_font_size = 16
		btn.position = Vector2(x + 20, card_y + 302)
		btn.size = Vector2(card_w - 40, 42)
		board.add_child(btn)
		btn.pressed.connect(_purchase.bind(id))
		buttons[id] = btn
		_nav_order.append(btn)

func _build_notice_bar() -> void:
	notice = _label("", Rect2(424, 487, 694, 24), 13, GOLD, _italic_font)
	notice.name = "NoticeLabel"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_outline_color", Color("080410"))
	notice.add_theme_constant_override("outline_size", 3)

func _build_info_panel() -> void:
	var header_lbl := _label("¿CÓMO CONSEGUIR MONEDAS?", Rect2(46, 488, 336, 27), 15, Color("120b1c"), _italic_font)
	header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var headings := ["Historia:", "VS IA:", "Entrenamiento:"]
	var descriptions := [
		"100 monedas por capítulo\n(solo una vez).",
		"40 por victoria · 20 por derrota.",
		"no otorga monedas."
	]

	for i in range(3):
		var col_x := 40.0 + i * 360.0
		var h_lbl := _label(headings[i], Rect2(col_x + 76, 524, 260, 22), 15, GOLD, _bold_font)
		h_lbl.add_theme_color_override("font_outline_color", Color("080410"))
		h_lbl.add_theme_constant_override("outline_size", 2)

		var d_lbl := _label(descriptions[i], Rect2(col_x + 76, 547, 274, 38), 13, Color("ece5f7"))
		d_lbl.add_theme_color_override("font_outline_color", Color("080410"))
		d_lbl.add_theme_constant_override("outline_size", 2)

func _build_footer() -> void:
	back_button = ShopButton.new()
	back_button.name = "BackButton"
	back_button.is_back_button = true
	back_button.custom_font = _italic_font
	back_button.text = "ESC · VOLVER"
	back_button.position = Vector2(476, 608)
	back_button.size = Vector2(200, 34)
	board.add_child(back_button)
	back_button.pressed.connect(_back)
	_nav_order.append(back_button)

func _configure_focus_navigation() -> void:
	var btn_goku: Button = buttons["goku_ui"]
	var btn_vegetto: Button = buttons["vegetto_blue"]
	btn_goku.focus_neighbor_right = btn_vegetto.get_path()
	btn_goku.focus_neighbor_bottom = back_button.get_path()
	btn_vegetto.focus_neighbor_left = btn_goku.get_path()
	btn_vegetto.focus_neighbor_bottom = back_button.get_path()
	back_button.focus_neighbor_top = btn_goku.get_path()
	back_button.focus_neighbor_left = btn_goku.get_path()
	back_button.focus_neighbor_right = btn_vegetto.get_path()

	for ctrl in _nav_order:
		ctrl.focus_entered.connect(func():
			var am := get_node_or_null("/root/AudioManager")
			if am and am.has_method("play_ui_cue"):
				am.play_ui_cue("move"))

	if not btn_goku.disabled:
		btn_goku.grab_focus()
	elif not btn_vegetto.disabled:
		btn_vegetto.grab_focus()
	else:
		back_button.grab_focus()

func _layout() -> void:
	if not is_instance_valid(board):
		return
	var factor := minf(size.x / BASE_W, size.y / BASE_H)
	board.scale = Vector2.ONE * factor
	board.position = (size - Vector2(BASE_W, BASE_H) * factor) * 0.5

func _label(value: String, rect: Rect2, font_size: int, color: Color, font_res: Font = null) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_res:
		label.add_theme_font_override("font", font_res)
	elif _bold_font:
		label.add_theme_font_override("font", _bold_font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(label)
	return label

func _texture(path: String, rect: Rect2, chroma: bool = false, filter_mode: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_NEAREST) -> TextureRect:
	var sprite := TextureRect.new()
	# Importante: fijar EXPAND_IGNORE_SIZE antes de asignar la textura para evitar expansión al tamaño original.
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.texture_filter = filter_mode
	sprite.custom_minimum_size = Vector2.ZERO
	sprite.position = rect.position
	sprite.size = rect.size
	sprite.texture = load(path)
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if chroma:
		var mat := ShaderMaterial.new()
		mat.shader = CHROMA_SHADER
		sprite.material = mat
	board.add_child(sprite)
	return sprite

func _panel(rect: Rect2, fill: Color, edge: Color, slant: float = 16.0, edge_w: float = 2.0) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var points := PackedVector2Array([
		Vector2(x + slant, y),
		Vector2(x + w, y),
		Vector2(x + w - slant, y + h),
		Vector2(x, y + h)
	])
	var shadow := PackedVector2Array()
	for p in points:
		shadow.append(p + Vector2(4.0, 5.0))
	board.draw_colored_polygon(shadow, Color("07040d"))
	board.draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	board.draw_polyline(outline, edge, edge_w, true)

func _process(delta: float) -> void:
	elapsed += delta
	for mat in _aura_materials:
		mat.set_shader_parameter("clock", elapsed)

	for i in range(_sprite_nodes.size()):
		var sp := _sprite_nodes[i]
		var base := _sprite_base_pos[i]
		var breath := sin(elapsed * 2.8 + float(i) * 1.4)
		sp.position = base + Vector2(0.0, roundf(breath * 1.5))
		sp.scale = Vector2(1.0 - breath * 0.012, 1.0 + breath * 0.016)

	board.queue_redraw()

func _paint() -> void:
	# -------------------------------------------------------------------------
	# 1. Fondo cósmico con planos angulares manga y trama halftone
	# -------------------------------------------------------------------------
	board.draw_rect(Rect2(Vector2.ZERO, Vector2(BASE_W, BASE_H)), PURPLE_DEEP, true)

	# Paneles angulares de fondo
	board.draw_colored_polygon(PackedVector2Array([
		Vector2.ZERO, Vector2(440, 0), Vector2(120, BASE_H), Vector2(0, BASE_H)
	]), Color("1c0f30"))
	board.draw_colored_polygon(PackedVector2Array([
		Vector2(BASE_W, 210), Vector2(BASE_W, BASE_H), Vector2(730, BASE_H)
	]), Color("1b0e2e"))

	# Haces diagonales de energía sutiles
	board.draw_colored_polygon(PackedVector2Array([
		Vector2(490, 0), Vector2(610, 0), Vector2(360, BASE_H), Vector2(280, BASE_H)
	]), Color(0.28, 0.14, 0.45, 0.16))
	board.draw_colored_polygon(PackedVector2Array([
		Vector2(720, 0), Vector2(820, 0), Vector2(1070, BASE_H), Vector2(960, BASE_H)
	]), Color(0.28, 0.14, 0.45, 0.14))

	# Trama halftone cómic en esquinas
	for row in range(18):
		for col in range(12):
			var px := 10.0 + col * 12.0 + (row % 2) * 6.0
			var py := 92.0 + row * 14.0
			var fade := 1.0 - float(col) / 12.0
			board.draw_circle(Vector2(px, py), 1.6, Color(0.45, 0.28, 0.68, 0.35 * fade))
	for row in range(14):
		for col in range(10):
			var px := BASE_W - 14.0 - col * 12.0 - (row % 2) * 6.0
			var py := BASE_H - 90.0 - row * 14.0
			var fade := 1.0 - float(col) / 10.0
			board.draw_circle(Vector2(px, py), 1.6, Color(0.45, 0.28, 0.68, 0.30 * fade))

	# -------------------------------------------------------------------------
	# 2. Encabezado superior: Barra, Esfera 4 estrellas, Banner Título, Monedas
	# -------------------------------------------------------------------------
	board.draw_rect(Rect2(0, 0, BASE_W, 82), Color("0e0719"), true)

	# Emblema sutil de Esfera de 4 Estrellas tras el encabezado
	var ball_c := Vector2(256, 38)
	board.draw_circle(ball_c, 38.0, Color("3c1f5c"))
	board.draw_arc(ball_c, 38.0, 0.0, TAU, 36, Color(0.55, 0.34, 0.80, 0.55), 2.0, true)
	board.draw_circle(ball_c + Vector2(-12, -12), 9.0, Color(0.70, 0.52, 0.92, 0.28))
	for s_off in [Vector2(-10, -8), Vector2(11, -11), Vector2(-6, 12), Vector2(13, 10)]:
		_draw_star(ball_c + s_off, 5.5, Color(0.68, 0.24, 0.45, 0.65))

	# Banner central TIENDA DE ECOS
	_panel(Rect2(280, 8, 550, 66), Color("160c26"), ORANGE, 26.0, 2.5)
	board.draw_line(Vector2(304, 11), Vector2(822, 11), Color(GOLD, 0.45), 1.5, true)
	board.draw_line(Vector2(282, 71), Vector2(798, 71), GOLD, 2.0, true)

	# Doble línea divisoria inferior del encabezado
	board.draw_line(Vector2(0, 82), Vector2(BASE_W, 82), ORANGE, 3.0)
	board.draw_line(Vector2(0, 86), Vector2(BASE_W, 86), GOLD, 1.5)

	# Contador de monedas a la derecha
	_panel(Rect2(842, 12, 294, 58), Color("170e26"), GOLD, 18.0, 2.2)
	board.draw_line(Vector2(860, 15), Vector2(1130, 15), Color(ORANGE, 0.70), 1.5, true)
	_draw_coin_icon(Vector2(880, 41))
	board.draw_line(Vector2(998, 58), Vector2(1010, 24), Color("6e5592"), 2.0, true)

	# -------------------------------------------------------------------------
	# 3. Tarjetas de personajes premium (Marcos, Títulos, Aura base, Badges)
	# -------------------------------------------------------------------------
	var card_w := 532.0
	var gap := 32.0
	var start_x := (BASE_W - (card_w * 2.0 + gap)) * 0.5
	var card_y := 106.0

	for i in range(ITEMS.size()):
		var item: Dictionary = ITEMS[i]
		var x := start_x + i * (card_w + gap)
		var energy: Color = item["energy"]

		# Marco principal de la tarjeta
		_panel(Rect2(x, card_y, card_w, 358), Color("1c112e"), ORANGE, 12.0, 2.5)
		var inner_border := PackedVector2Array([
			Vector2(x + 15, card_y + 4),
			Vector2(x + card_w - 4, card_y + 4),
			Vector2(x + card_w - 15, card_y + 354),
			Vector2(x + 4, card_y + 354),
			Vector2(x + 15, card_y + 4)
		])
		board.draw_polyline(inner_border, Color(GOLD, 0.35), 1.2, true)

		# Trama halftone tenue en el interior derecho de la tarjeta
		for row in range(11):
			for col in range(14):
				var hx := x + 230.0 + col * 18.0 + (row % 2) * 9.0
				var hy := card_y + 62.0 + row * 19.0
				board.draw_circle(Vector2(hx, hy), 1.4, Color(energy, 0.06))

		# Banda amarilla superior del nombre del personaje
		var hb := PackedVector2Array([
			Vector2(x + 22, card_y + 7),
			Vector2(x + card_w - 10, card_y + 7),
			Vector2(x + card_w - 22, card_y + 47),
			Vector2(x + 10, card_y + 47)
		])
		var hb_mid_l := (hb[0] + hb[3]) * 0.5
		var hb_mid_r := (hb[1] + hb[2]) * 0.5
		board.draw_colored_polygon(PackedVector2Array([hb[0], hb[1], hb_mid_r, hb_mid_l]), Color("ffe666"))
		board.draw_colored_polygon(PackedVector2Array([hb_mid_l, hb_mid_r, hb[2], hb[3]]), ORANGE)
		var hb_out := hb.duplicate()
		hb_out.append(hb[0])
		board.draw_polyline(hb_out, Color("0d0716"), 2.5, true)
		# Rayas /// de velocidad a la derecha del banner de título
		for s in range(3):
			var sx := x + card_w - 58.0 + s * 10.0
			board.draw_line(Vector2(sx + 6, card_y + 13), Vector2(sx - 4, card_y + 41), Color("120b1c"), 3.0, true)

		# Plataforma de energía bajo los pies del personaje
		var feet_center := Vector2(x + 128, card_y + 276)
		var ring_pulse := 1.0 + 0.04 * sin(elapsed * 3.0 + float(i))
		_draw_ellipse(feet_center + Vector2(0, 4), 76.0 * ring_pulse, 12.0, Color(0.04, 0.02, 0.08, 0.65))
		_draw_ellipse_ring(feet_center, 70.0 * ring_pulse, 10.0, Color(energy, 0.60), 2.0)
		_draw_ellipse_ring(feet_center + Vector2(0, 3), 50.0 * ring_pulse, 6.5, Color(energy, 0.28), 1.5)

		# Etiqueta inclinada /// EN DESARROLLO ///
		var dev_rect := Rect2(x + 244, card_y + 172, 262, 28)
		_panel(dev_rect, Color("6d2a16"), ORANGE, 10.0, 2.0)
		board.draw_line(Vector2(x + 254, card_y + 174), Vector2(x + 502, card_y + 174), GOLD, 1.5, true)
		for s in range(3):
			var lsx := x + 255.0 + s * 7.0
			board.draw_line(Vector2(lsx + 4, card_y + 177), Vector2(lsx - 2, card_y + 195), ORANGE, 2.0, true)
			var rsx := x + 478.0 + s * 7.0
			board.draw_line(Vector2(rsx + 4, card_y + 177), Vector2(rsx - 2, card_y + 195), ORANGE, 2.0, true)

		# Triángulo ▶ antes de "Aún no jugable."
		var tri_y := card_y + 219.0
		board.draw_colored_polygon(PackedVector2Array([
			Vector2(x + 258, tri_y - 6),
			Vector2(x + 269, tri_y),
			Vector2(x + 258, tri_y + 6)
		]), GOLD)

	# -------------------------------------------------------------------------
	# 4. Barra inferior de control y siluetas ambientales (debajo de InfoPanel)
	# -------------------------------------------------------------------------
	board.draw_rect(Rect2(0, 602, BASE_W, 46), Color(0.05, 0.025, 0.10, 0.88), true)
	_draw_scenic_silhouettes()
	board.draw_line(Vector2(175, 625), Vector2(458, 625), ORANGE, 2.0)
	board.draw_line(Vector2(694, 625), Vector2(980, 625), ORANGE, 2.0)
	for k in range(3):
		board.draw_line(Vector2(18 + k * 7, 642), Vector2(28 + k * 7, 608), GOLD, 2.0, true)
		board.draw_line(Vector2(BASE_W - 36 + k * 7, 642), Vector2(BASE_W - 26 + k * 7, 608), GOLD, 2.0, true)

	# -------------------------------------------------------------------------
	# 5. Panel inferior explicativo "¿CÓMO CONSEGUIR MONEDAS?"
	# -------------------------------------------------------------------------
	_panel(Rect2(34, 513, 1084, 76), Color("160d24"), Color("8667ad"), 18.0, 2.0)
	board.draw_line(Vector2(54, 516), Vector2(1110, 516), Color(GOLD, 0.35), 1.5, true)

	# Pestaña superior amarilla
	_panel(Rect2(34, 487, 376, 27), GOLD, Color("120b1c"), 12.0, 2.2)
	for s in range(3):
		var tsx := 378.0 + s * 8.0
		board.draw_line(Vector2(tsx + 5, 492), Vector2(tsx - 3, 509), Color("120b1c"), 2.5, true)

	for i in range(3):
		var col_x := 40.0 + i * 360.0
		if i > 0:
			var div_x := col_x - 8.0
			board.draw_line(Vector2(div_x + 10, 526), Vector2(div_x - 6, 578), Color("684e8d"), 2.0, true)
		_draw_info_icon(Vector2(col_x + 46, 551), i)

func _draw_scenic_silhouettes() -> void:
	# Silueta discreta de rocas/montañas a la izquierda
	board.draw_colored_polygon(PackedVector2Array([
		Vector2(0, 648), Vector2(0, 594), Vector2(40, 580), Vector2(78, 604),
		Vector2(116, 582), Vector2(162, 606), Vector2(210, 616), Vector2(236, 648)
	]), Color("1e1033"))
	board.draw_polyline(PackedVector2Array([
		Vector2(0, 594), Vector2(40, 580), Vector2(78, 604), Vector2(116, 582), Vector2(162, 606)
	]), Color("352054"), 1.5, true)

	# Silueta discreta de Capsule Corp a la derecha
	var cc := Vector2(1076, 622)
	board.draw_colored_polygon(PackedVector2Array([
		Vector2(968, 648), Vector2(996, 608), Vector2(1152, 594), Vector2(1152, 648)
	]), Color("1e1033"))
	# Domo principal Capsule Corp
	var dome := PackedVector2Array()
	for step in range(17):
		var a := PI + PI * float(step) / 16.0
		dome.append(cc + Vector2(cos(a) * 40.0, sin(a) * 42.0))
	dome.append(cc + Vector2(40.0, 24.0))
	dome.append(cc + Vector2(-40.0, 24.0))
	board.draw_colored_polygon(dome, Color("261640"))
	board.draw_polyline(dome, Color("43296b"), 1.5, true)
	board.draw_rect(Rect2(cc + Vector2(-18, -4), Vector2(36, 12)), Color("1a0d2d"), true)
	board.draw_string(_bold_font, cc + Vector2(-18, 5), "CAPSULE", HORIZONTAL_ALIGNMENT_CENTER, 36, 7, Color("7758a8"))

func _draw_coin_icon(center: Vector2) -> void:
	board.draw_circle(center + Vector2(2, 2), 18.0, Color("07040d"))
	board.draw_circle(center, 18.0, ORANGE)
	board.draw_circle(center, 14.5, GOLD)
	board.draw_arc(center, 14.5, PI * 0.95, PI * 1.65, 16, Color("fff3b0"), 2.0, true)
	_draw_star(center, 8.0, Color("b85d0b"))
	_draw_star(center, 6.0, Color("ffe87a"))

func _draw_star(center: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + float(i) * PI / 5.0
		var r := radius if i % 2 == 0 else radius * 0.44
		pts.append(center + Vector2(cos(a) * r, sin(a) * r))
	board.draw_colored_polygon(pts, color)

func _draw_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(28):
		var a := TAU * float(i) / 28.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	board.draw_colored_polygon(pts, color)

func _draw_ellipse_ring(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(29):
		var a := TAU * float(i % 28) / 28.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	board.draw_polyline(pts, color, width, true)

func _draw_info_icon(p: Vector2, kind: int) -> void:
	if kind == 0:
		# Libro abierto (Historia)
		for d in [-1.0, 1.0]:
			var page := PackedVector2Array([
				p + Vector2(0, -10),
				p + Vector2(d * 17, -14),
				p + Vector2(d * 17, 11),
				p + Vector2(0, 15)
			])
			board.draw_colored_polygon(page, Color("2e1d49"))
			page.append(page[0])
			board.draw_polyline(page, GOLD, 2.2, true)
			board.draw_line(p + Vector2(d * 5, -6), p + Vector2(d * 13, -8), Color(GOLD, 0.75), 1.5)
			board.draw_line(p + Vector2(d * 5, 1), p + Vector2(d * 13, -1), Color(GOLD, 0.75), 1.5)
	elif kind == 1:
		# Espadas cruzadas (VS IA)
		for d in [-1.0, 1.0]:
			board.draw_line(p + Vector2(-14 * d, 14), p + Vector2(14 * d, -14), Color.WHITE, 3.2, true)
			board.draw_line(p + Vector2(-15 * d, 4), p + Vector2(-4 * d, 15), GOLD, 3.0, true)
			board.draw_circle(p + Vector2(-13 * d, 13), 2.5, ORANGE)
	else:
		# Mancuerna (Entrenamiento)
		board.draw_line(p + Vector2(-18, 0), p + Vector2(18, 0), GOLD, 4.0)
		for d in [-1.0, 1.0]:
			board.draw_rect(Rect2(p + Vector2(d * 13 - 3.5, -12), Vector2(7, 24)), ORANGE, true)
			board.draw_rect(Rect2(p + Vector2(d * 13 - 3.5, -12), Vector2(7, 24)), GOLD, false, 2.0)
			board.draw_rect(Rect2(p + Vector2(d * 18 - 2.0, -8), Vector2(4, 16)), GOLD, true)

func _purchase(id: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if SaveManager.purchase_character(id):
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("reward")
		notice.text = "¡Desbloqueo guardado! Disponible cuando la transformación esté lista."
		notice.add_theme_color_override("font_color", GOLD)
	else:
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("error")
		notice.text = "Monedas insuficientes. Completa Historia o VS IA para ganar más."
		notice.add_theme_color_override("font_color", ORANGE)
	_refresh()

func _refresh() -> void:
	var coins := SaveManager.get_total_coins()
	balance.text = str(coins)
	for id in buttons:
		var btn: ShopButton = buttons[id]
		var owned := SaveManager.owns_shop_character(id)
		btn.owned = owned
		var item := SaveManager.product(id)
		var available := not item.is_empty() and bool(item.enabled)
		var price := int(item.get("price",SaveManager.SHOP_PRICE))
		btn.text = "ADQUIRIDO · EN DESARROLLO" if owned else ("DESBLOQUEAR · %d MONEDAS" % price if available else "NO DISPONIBLE")
		btn.disabled = owned or not available or coins < price
		btn.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		_back()

func _back() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_ui_cue"):
		am.play_ui_cue("back")
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
