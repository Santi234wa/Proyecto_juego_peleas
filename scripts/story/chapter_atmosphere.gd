extends CanvasLayer
## Non-destructive environmental progression & atmospheric VFX overlay for Chapters 2-6.

var chapter_num: int = 2
var overlay := Control.new()
var clock: float = 0.0
var _particles: Array[Dictionary] = []
var _flash: float = 0.0

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_atmosphere)
	add_child(overlay)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2000 + chapter_num * 37
	var count := 24 if chapter_num <= 4 else 38
	for i in range(count):
		_particles.append({
			"x": rng.randf_range(0.0, 1152.0),
			"y": rng.randf_range(0.0, 648.0),
			"vx": rng.randf_range(24.0, 75.0) if chapter_num in [2, 5] else rng.randf_range(-14.0, 14.0),
			"vy": rng.randf_range(-38.0, -14.0) if chapter_num in [3, 6] else rng.randf_range(-12.0, 18.0),
			"sz": rng.randf_range(2.0, 4.2),
			"phase": rng.randf_range(0.0, TAU),
			"alt": i % 3 == 0
		})

func trigger_surge(strength: float = 1.0) -> void:
	_flash = maxf(_flash, clampf(strength, 0.0, 1.2))

func _process(delta: float) -> void:
	clock += delta
	_flash = maxf(0.0, _flash - delta * 1.6)
	for p in _particles:
		p["x"] = fposmod(p["x"] + p["vx"] * delta, 1152.0)
		p["y"] = fposmod(p["y"] + p["vy"] * delta, 648.0)
	overlay.queue_redraw()

func _draw_atmosphere() -> void:
	match chapter_num:
		2:
			# Tournament sunlight breeze & subtle wind-blown sakura/dust motes
			overlay.draw_rect(Rect2(0, 0, 1152, 90), Color(1.0, 0.85, 0.45, 0.05))
			for p in _particles:
				var x := float(p["x"])
				var y := float(p["y"])
				var alpha := 0.28 + 0.2 * sin(clock * 3.0 + float(p["phase"]))
				overlay.draw_line(Vector2(x, y), Vector2(x + 12.0, y - 2.0), Color(1.0, 0.92, 0.65, alpha), 1.4)
		3:
			# Valley of the End oppressive crimson/indigo Madara chakra pressure + smooth sky gradient + rising embers
			overlay.draw_rect(Rect2(0, 0, 1152, 648), Color(0.14, 0.02, 0.12, 0.14))
			for step in range(8):
				var y0 := float(step) * 32.0
				var step_alpha := 0.20 * (1.0 - float(step) / 8.0)
				overlay.draw_rect(Rect2(0, y0, 1152, 32.0), Color(0.24, 0.03, 0.14, step_alpha))
			for p in _particles:
				var col := Color(1.0, 0.25, 0.35, 0.55) if p["alt"] else Color(0.75, 0.35, 1.0, 0.45)
				overlay.draw_rect(Rect2(float(p["x"]), float(p["y"]), float(p["sz"]), float(p["sz"])), col)
		4:
			# Fusion distortion: cyan-gold & violet energy crackles near center sky rift
			var pulse := 0.5 + 0.5 * sin(clock * 2.5)
			overlay.draw_circle(Vector2(576, 175), 160.0 + pulse * 22.0, Color(0.32, 0.72, 1.0, 0.05 + _flash * 0.10))
			for p in _particles:
				var col := Color(0.42, 0.88, 1.0, 0.52) if p["alt"] else Color(0.84, 0.48, 1.0, 0.48)
				overlay.draw_rect(Rect2(float(p["x"]), float(p["y"]), float(p["sz"]), float(p["sz"])), col)
		5:
			# Chapter 5 Tournament under dimensional storm encroachment (smooth gradient sky + forked rift arcs)
			var storm := 0.5 + 0.5 * sin(clock * 2.2)
			overlay.draw_rect(Rect2(0, 0, 1152, 648), Color(0.16, 0.06, 0.28, 0.20))
			for step in range(10):
				var y0 := float(step) * 34.0
				var step_alpha := (0.34 + storm * 0.06) * pow(1.0 - float(step) / 10.0, 1.3)
				overlay.draw_rect(Rect2(0, y0, 1152, 34.0), Color(0.20, 0.05, 0.36, step_alpha))
			# Sky rift fissure jagged arcs overhead
			var arc_alpha := 0.25 + storm * 0.20 + _flash * 0.35
			var arc_pts := PackedVector2Array([
				Vector2(140, 46), Vector2(285, 76), Vector2(410, 52), Vector2(548, 92),
				Vector2(690, 58), Vector2(835, 88), Vector2(975, 50), Vector2(1090, 82)
			])
			var branch_pts := PackedVector2Array([
				Vector2(548, 92), Vector2(592, 128), Vector2(640, 148)
			])
			overlay.draw_polyline(arc_pts, Color(0.76, 0.38, 1.0, arc_alpha), 2.5, true)
			overlay.draw_polyline(arc_pts, Color(1.0, 0.9, 1.0, arc_alpha * 0.6), 1.0, true)
			overlay.draw_polyline(branch_pts, Color(0.82, 0.44, 1.0, arc_alpha * 0.8), 1.8, true)
			for p in _particles:
				var x := float(p["x"])
				var y := float(p["y"])
				var col := Color(0.88, 0.54, 1.0, 0.62) if p["alt"] else Color(1.0, 0.82, 0.38, 0.48)
				overlay.draw_line(Vector2(x, y), Vector2(x + 9.0, y + 3.0), col, 1.8)
		6:
			# Final Battle Dimension Ecos climax overdrive
			var pulse6 := 0.5 + 0.5 * sin(clock * 3.1)
			overlay.draw_rect(Rect2(0, 0, 1152, 648), Color(0.12, 0.03, 0.22, 0.16))
			overlay.draw_arc(Vector2(576, 175), 145.0 + pulse6 * 24.0, clock * 0.6, clock * 0.6 + TAU * 0.72, 28, Color(0.86, 0.52, 1.0, 0.18 + _flash * 0.24), 2.4)
			overlay.draw_arc(Vector2(576, 175), 95.0 - pulse6 * 10.0, -clock * 0.85, -clock * 0.85 + TAU * 0.68, 24, Color(1.0, 0.85, 0.42, 0.16 + _flash * 0.22), 2.0)
			for p in _particles:
				var col := Color(1.0, 0.86, 0.42, 0.65) if p["alt"] else Color(0.82, 0.48, 1.0, 0.62)
				overlay.draw_rect(Rect2(float(p["x"]), float(p["y"]), float(p["sz"]), float(p["sz"])), col)
	if _flash > 0.05:
		overlay.draw_rect(Rect2(0, 0, 1152, 648), Color(0.88, 0.68, 1.0, _flash * 0.14))
