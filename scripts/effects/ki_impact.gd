## Destello breve de impacto; independiente del proyectil y de las colisiones.
extends Node2D

var tint: Color = Color(0.3, 0.75, 1.0)
var age: float = 0.0
const DURATION: float = 0.18

func _ready() -> void:
	z_index = 8

func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var progress := clampf(age / DURATION, 0.0, 1.0)
	var radius := 4.0 + progress * 18.0
	var color := Color(tint, 1.0 - progress)
	for i in range(8):
		var direction := Vector2.from_angle(float(i) * TAU / 8.0)
		draw_line((direction * radius * 0.5).round(), (direction * radius).round(), color, 2.0)
	if progress < 0.45:
		draw_rect(Rect2(-3, -3, 6, 6), Color(1.0, 0.98, 0.9, 1.0 - progress))

static func spawn(projectile: Node2D, color: Color) -> void:
	var effect := load("res://scripts/effects/ki_impact.gd").new() as Node2D
	effect.set("tint", color)
	projectile.get_parent().add_child(effect)
	effect.global_position = projectile.global_position
	effect.scale = projectile.scale
