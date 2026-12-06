extends Node2D

enum Style { BEAM, WIND, FIRE, BLADE }

var style: Style
var age := 0.0
const DURATION := 0.22

func _ready() -> void:
	z_index = 8

func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := clampf(age / DURATION, 0.0, 1.0)
	var r := 5.0 + 16.0 * t
	modulate.a = 1.0 - t * t
	match style:
		Style.BEAM:
			for i in range(8):
				var ray := Vector2.from_angle(TAU * i / 8.0) * Vector2(1.35, 0.8)
				draw_line((ray * r * 0.45).round(), (ray * r).round(), Color("46bfff"), 3)
			draw_arc(Vector2.ZERO, r * 0.55, 0, TAU, 12, Color.WHITE, 2)
		Style.WIND:
			for i in range(4):
				var angle := TAU * i / 4.0 + 2.0 * t
				var tip := Vector2.from_angle(angle) * r
				var bend := Vector2.from_angle(angle - 0.75) * r * 0.65
				draw_colored_polygon(PackedVector2Array([Vector2.ZERO, bend.round(), tip.round()]), Color("95f5ff"))
		Style.FIRE:
			for i in range(5):
				var lift := Vector2.from_angle(-PI + (i + 0.5) * PI / 5.0)
				var ember := (lift * r - Vector2(0, 8 * t)).round()
				draw_line(ember - lift * 5, ember, Color("ff702b"), 3)
			draw_circle(Vector2(0, -3 * t), 6 * (1.0 - t), Color("ffdc69"))
		Style.BLADE:
			var slash := Vector2(r * 1.25, -r * 0.65)
			draw_colored_polygon(PackedVector2Array([-slash, Vector2(-3,-3), slash, Vector2(3,3)]), Color("66ddff"))
			draw_line(-slash * 0.72, slash * 0.72, Color.WHITE, 2)

static func spawn(projectile: Node2D, impact_style: Style, facing: float) -> void:
	var effect := load("res://scripts/effects/ki_impact.gd").new() as Node2D
	effect.set("style", impact_style)
	projectile.get_parent().add_child(effect)
	effect.global_position = projectile.global_position
	effect.scale = projectile.scale * Vector2(signf(facing), 1)
