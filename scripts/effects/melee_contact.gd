extends Node2D

var kick := false
var blocked := false
var elapsed := 0.0

func _ready() -> void:
	z_index = 12

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.16:
		queue_free()
	else:
		modulate.a = minf(1.0, (0.16 - elapsed) / 0.07)
		queue_redraw()

func _draw() -> void:
	var radius := 6.0 + elapsed * 65.0
	if blocked:
		draw_arc(Vector2(radius, 0), radius, 2.15, 4.13, 5, Color.SKY_BLUE, 3.0)
		return
	var tint := Color.ORANGE_RED if kick else Color.GOLD
	for angle in [-1.1, -0.4, 0.45, 1.3]:
		var ray := Vector2.RIGHT.rotated(angle)
		var reach := radius * (1.6 if kick else 1.0)
		draw_line(ray * (radius - 5), ray * reach, tint, 2.0)
	if elapsed < 0.09:
		draw_rect(Rect2(-2, -2, 5, 5), Color.WHITE)
