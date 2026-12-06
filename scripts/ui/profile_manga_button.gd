extends Button

var selected := false
var primary := false
var highlight_focus := false

func _ready() -> void:
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(func():
		if highlight_focus and not disabled and not text.is_empty():
			grab_focus()
		queue_redraw())
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)

func outline(inset: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(17+inset,2+inset),Vector2(size.x-3-inset,2+inset),Vector2(size.x-17-inset,size.y-3-inset),Vector2(3+inset,size.y-3-inset)])

func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point,outline(0))

func _draw() -> void:
	var active := has_focus() and not disabled if highlight_focus else selected or primary
	var accent := Color("#ffd23f") if active else Color("#a65fe8")
	var polygon := outline(0)
	var shadow := polygon.duplicate()
	for i in shadow.size(): shadow[i] += Vector2(3,4)
	draw_colored_polygon(shadow,Color("#080711"))
	draw_colored_polygon(polygon,Color("#50402c") if highlight_focus and active and text.is_empty() else Color("#ffd23f") if highlight_focus and active else Color("#e27b21") if primary else (Color("#402039") if selected else Color("#21132f")))
	var border := polygon.duplicate()
	border.append(polygon[0])
	draw_polyline(border,accent,3,true)
	if active:
		draw_polyline(border,Color(accent,0.15),8,true)
	if has_focus():
		draw_polyline(outline(5)+PackedVector2Array([outline(5)[0]]),Color("#ffffff99"),1,true)
	draw_line(Vector2(20,7),Vector2(10,30),accent,3,true)
	draw_line(Vector2(size.x-26,size.y-8),Vector2(size.x-15,size.y-29),accent,3,true)

	if not text.is_empty():
		var font := get_theme_font("font")
		var font_size := get_theme_font_size("font_size")
		var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var at := Vector2((size.x-width)*0.5,(size.y+font.get_ascent(font_size)-font.get_descent(font_size))*0.5)
		draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,Color("#ffd23f") if highlight_focus and active else Color("#130b21"))
		draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("#151515") if highlight_focus and active else (Color("#fff5cf") if primary else Color.WHITE))
