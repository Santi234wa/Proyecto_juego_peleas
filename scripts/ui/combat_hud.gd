extends Control
var font: Font = preload("res://assets/ui/brand/game_text.tres")
var timer: Node
var bound: Array[Node] = []
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()
	modulate.a = 0.0
	create_tween().tween_property(self,"modulate:a",1.0,0.18)
func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var factor := minf(view.x/1152.0,view.y/648.0)
	scale = Vector2.ONE*factor
	position.x = (view.x-1152*factor)/2
func _process(_delta: float) -> void:
	for child in get_parent().get_children():
		# Story scenes assign their character paths after the bars enter the tree.
		if child is HealthBarUI and not child.character_path.is_empty():
			var target := child.get_node_or_null(child.character_path)
			if is_instance_valid(target) and target != child._character_node:
				child.bind_character(target)
		if child is HealthBarUI and is_instance_valid(child._character_node) and child not in bound:
			var component := preload("res://scripts/ui/fighter_hud.gd").new()
			add_child(component)
			component.bind(child)
			bound.append(child)
			child.hide()
		elif child is EnergyBarUI:
			child.hide()
		elif child is RoundTimerUI:
			timer = child
			child.hide()
	queue_redraw()
func _draw() -> void:
	var points := PackedVector2Array([Vector2(514,17),Vector2(638,17),Vector2(624,77),Vector2(528,77)])
	draw_colored_polygon(points,Color("151515"))
	points.append(points[0]); draw_polyline(points,Color("f28c28"),4,true)
	var time_text: String = timer._timer_label.text if is_instance_valid(timer) else "99"
	var danger: bool = false
	if is_instance_valid(timer):
		danger = timer._time_remaining <= timer.warning_time
	draw_string(font,Vector2(524,62),time_text,HORIZONTAL_ALIGNMENT_CENTER,104,44,Color("eb454e") if danger else Color.WHITE)
	var round_text: String = timer._round_label.text if is_instance_valid(timer) else "ROUND 1"
	draw_colored_polygon(PackedVector2Array([Vector2(521,82),Vector2(636,82),Vector2(625,106),Vector2(510,106)]),Color("ffd23f"))
	draw_string(font,Vector2(515,99),round_text,HORIZONTAL_ALIGNMENT_CENTER,115,13,Color("151515"))

