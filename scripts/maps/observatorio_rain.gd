## Rain paths end on the floor; the same impact point anchors the expanding ring.
extends Node2D

const COUNT := 360
var trajectories := PackedVector4Array()
var floor_top := 466.0
var elapsed := 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 43891
	for i in COUNT:
		trajectories.append(Vector4(rng.randf_range(-110, 1250), rng.randf_range(floor_top, 657),
			rng.randf_range(0.68, 1.22), rng.randf()))

func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	for path in trajectories:
		var cycle := elapsed / path.z + path.w
		var phase := fmod(cycle, 1.0)
		var impact := Vector2(fposmod(path.x + floorf(cycle) * 137.3, 1360.0) - 104.0, path.y)
		var depth := inverse_lerp(floor_top, 657.0, path.y)
		var wind := 0.12 + 0.055 * sin(floorf(cycle) * path.z + path.w)
		if phase < 0.80:
			var height := (1.0 - phase / 0.80) * 680.0
			var tip := impact + Vector2(wind, -1.0) * height
			var tail := tip + Vector2(wind, -1.0) * lerpf(6, 18, depth)
			draw_line(tip, tail, Color(0.61, 0.85, 0.90, lerpf(0.10, 0.33, depth)), 1.0)
		else:
			var age := (phase - 0.80) / 0.20
			var radius := (1.0 + age * 8.0) * lerpf(0.5, 1.2, depth)
			draw_set_transform(impact, 0, Vector2(1, 0.25))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 12, Color(0.66, 0.88, 0.94, 0.43 * (1.0 - age)), -1)
			draw_set_transform(Vector2.ZERO)
