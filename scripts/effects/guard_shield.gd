extends Node2D
var fighter: Node2D
var age := 0.0
var impact := 0.0

func _ready() -> void:
	z_index = 5
	fighter.damage_received.connect(_on_hit)
	fighter.perfect_guard_performed.connect(_on_perfect)

func _on_hit(_amount: float,_attacker: Node,blocked: bool) -> void:
	if blocked: impact=1.0

func _on_perfect(_attacker: Node) -> void:
	impact=1.0

func _process(delta: float) -> void:
	age+=delta
	impact=move_toward(impact,0,delta*5)
	queue_redraw()

func _draw() -> void:
	var direction := 1.0 if fighter.is_facing_right else -1.0
	var center := Vector2(0,-4)
	var points := PackedVector2Array()
	var appear := minf(age/0.10,1.0)
	for i in range(32):
		var angle := i*TAU/32
		points.append(center+Vector2(cos(angle)*23,sin(angle)*31)*appear)
	draw_colored_polygon(points,Color(0.12,0.55,0.9,0.09+impact*0.12))
	points.append(points[0])
	draw_polyline(points,Color(0.24,0.85,1,0.7+impact*0.3),1.1,true)
	var arc := PackedVector2Array()
	for i in range(15):
		var angle := -1.1+i*2.2/14
		arc.append(center+Vector2(direction*cos(angle)*26,sin(angle)*34)*appear)
	draw_polyline(arc,Color(0.7,0.97,1,0.85),1.5,true)
