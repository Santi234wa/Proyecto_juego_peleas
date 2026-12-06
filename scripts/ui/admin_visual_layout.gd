extends "res://scripts/ui/profile_layout.gd"

var active_navigation := -1
var navigation_buttons: Array[Button] = []
var entry_motion: Tween

func setup(heading: String) -> void:
	super.setup(heading)
	var scroll := column.get_parent() as ScrollContainer
	scroll.position = Vector2(224,101)
	scroll.size = Vector2(712,377)
	scroll.follow_focus = true
	column.add_theme_constant_override("separation",8)
	for child in canvas.get_children():
		if child is Label and child.text==heading:
			child.position = Vector2(235,18)
			child.add_theme_font_size_override("font_size",29)
	notice.position = Vector2(224,496)
	notice.size = Vector2(712,32)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_font_size_override("font_size",12)
	var portrait := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = preload("res://assets/ui/menu/banner_goku.png")
	crop.region = Rect2(crop.atlas.get_size()*Vector2(0.20,0.045),crop.atlas.get_size()*Vector2(0.53,0.45))
	portrait.texture = crop
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.modulate.a = 0.8
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(portrait,Rect2(15,376,175,103))

func _process(_delta: float) -> void:
	pass

func _draw() -> void:
	if not canvas: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#100b1d"))
	draw_set_transform(canvas.position,0,canvas.scale)
	draw_texture_rect(preload("res://assets/maps/dimension_ecos.png"),Rect2(0,0,960,540),false,Color(0.40,0.30,0.52))
	draw_rect(Rect2(0,0,960,75),Color("#160e26f5"))
	draw_line(Vector2(0,76),Vector2(960,76),Color("#a856dc"),3)
	draw_rect(Rect2(0,78,202,408),Color("#170e28ee"))
	draw_line(Vector2(204,80),Vector2(204,485),ORANGE,2)
	draw_rect(Rect2(213,87,735,398),Color("#180f26e8"))
	draw_rect(Rect2(0,487,960,53),Color("#130c20"))

func button(parent: Control, caption: String, callback: Callable) -> Button:
	var b := preload("res://scripts/ui/profile_manga_button.gd").new()
	b.text = caption
	b.primary = caption.begins_with("CONCEDER") or caption=="Guardar cambios" or caption=="Aplicar…"
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size",15)
	parent.add_child(b)
	b.pressed.connect(callback)
	if caption.begins_with("Eliminar") or caption.begins_with("Revocar"):
		b.modulate = Color(1.0,0.65,0.65)
	return b

func line(parent: Control, value: String, color := Color.WHITE, font_size := 16) -> Label:
	return super.line(parent,value,color,font_size)

func surface(parent: Control, heading: String, accent := Color("#9755cd")) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#20132fec")
	box.border_color = accent
	box.set_border_width_all(2)
	box.set_content_margin_all(8)
	box.set_corner_radius_all(8)
	box.corner_detail = 1
	box.skew = Vector2(-0.025,0)
	panel.add_theme_stylebox_override("panel",box)
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",4)
	panel.add_child(body)
	if not heading.is_empty():
		line(body,heading,Color.WHITE,16)
	return body

func metric(parent: Control, caption: String, value: String, accent: Color) -> void:
	var body := surface(parent,caption,accent)
	body.get_parent().custom_minimum_size = Vector2(133,67)
	body.get_child(0).add_theme_font_size_override("font_size",12)
	line(body,value,accent,25)

func navigation_selected(index: int) -> void:
	active_navigation = index
	for i in navigation_buttons.size():
		navigation_buttons[i].selected = index==i
		navigation_buttons[i].queue_redraw()

func animate_section() -> void:
	if entry_motion: entry_motion.kill()
	column.modulate.a=0.45
	entry_motion=create_tween()
	entry_motion.tween_property(column,"modulate:a",1.0,0.14)
