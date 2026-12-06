extends Control
## Exclusive multi-layer parallax sanctuary backdrop for Story Mode Chapter 1 (Prologue).

const BASE_SIZE := Vector2(1152.0, 648.0)

var sky_layer: TextureRect
var ruins_layer: TextureRect
var platform_layer: TextureRect
var vortex_fx: Control
var particles_fx: Control
var camera_ref: Camera2D
var clock: float = 0.0
var rift_surge: float = 0.0
var motes: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	var overscan_rect := Rect2(Vector2(-54.0, -6.0), Vector2(1260.0, 660.0))

	sky_layer = _make_layer("res://assets/story/prologue_sky.png", overscan_rect)
	add_child(sky_layer)

	vortex_fx = Control.new()
	vortex_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vortex_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vortex_fx.draw.connect(_draw_vortex_fx)
	add_child(vortex_fx)

	ruins_layer = _make_layer("res://assets/story/prologue_ruins.png", overscan_rect)
	add_child(ruins_layer)

	platform_layer = _make_layer("res://assets/story/prologue_platform.png", overscan_rect)
	add_child(platform_layer)

	particles_fx = Control.new()
	particles_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	particles_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	particles_fx.draw.connect(_draw_particles)
	add_child(particles_fx)

	var rng := RandomNumberGenerator.new()
	rng.seed = 40771
	for i in range(42):
		motes.append({
			"x": rng.randf_range(20.0, 1132.0),
			"y": rng.randf_range(30.0, 590.0),
			"vy": rng.randf_range(-22.0, -7.0),
			"vx": rng.randf_range(-6.0, 6.0),
			"size": rng.randf_range(1.6, 3.6),
			"phase": rng.randf_range(0.0, TAU),
			"gold": i % 5 == 0
		})

func _make_layer(path: String, rect: Rect2) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.texture = load(path)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.position = rect.position
	tex_rect.size = rect.size
	return tex_rect

func pulse_rift(amount: float = 1.0) -> void:
	rift_surge = maxf(rift_surge, clampf(amount, 0.0, 1.5))

func _process(delta: float) -> void:
	clock += delta
	rift_surge = maxf(0.0, rift_surge - delta * 1.45)

	var cam_shift := Vector2.ZERO
	if is_instance_valid(camera_ref):
		cam_shift = (camera_ref.global_position - BASE_SIZE * 0.5) + camera_ref.offset

	var sway_x := sin(clock * 0.42) * 5.0
	var ruins_float_y := sin(clock * 0.68) * 3.5

	if sky_layer:
		sky_layer.position = Vector2(-54.0, -6.0) - cam_shift * 0.08 + Vector2(sway_x * 0.35, 0.0)
	if ruins_layer:
		ruins_layer.position = Vector2(-54.0, -6.0) - cam_shift * 0.32 + Vector2(sway_x * 0.8, ruins_float_y)
	if platform_layer:
		platform_layer.position = Vector2(-54.0, -6.0) - cam_shift * 0.72

	for m in motes:
		m["x"] = fposmod(m["x"] + m["vx"] * delta, BASE_SIZE.x)
		m["y"] = fposmod(m["y"] + m["vy"] * delta, BASE_SIZE.y)

	if vortex_fx:
		vortex_fx.queue_redraw()
	if particles_fx:
		particles_fx.queue_redraw()

func _draw_vortex_fx() -> void:
	var center := Vector2(576.0, 268.0)
	var pulse := 0.5 + 0.5 * sin(clock * 2.1)
	var alpha_boost := 0.06 + pulse * 0.06 + rift_surge * 0.14
	vortex_fx.draw_circle(center, 155.0 + pulse * 18.0, Color(0.68, 0.25, 1.0, alpha_boost))
	vortex_fx.draw_arc(center, 118.0 + pulse * 12.0, clock * 0.4, clock * 0.4 + PI * 1.4, 28, Color(0.86, 0.55, 1.0, 0.14 + rift_surge * 0.25), 2.5)
	vortex_fx.draw_arc(center, 74.0 - pulse * 6.0, -clock * 0.65, -clock * 0.65 + PI * 1.2, 24, Color(1.0, 0.85, 0.45, 0.10 + rift_surge * 0.22), 2.0)

	# Ley-line floor shimmer near terrace center
	vortex_fx.draw_circle(Vector2(576.0, 520.0), 175.0, Color(0.55, 0.18, 0.95, 0.05 + pulse * 0.05 + rift_surge * 0.08))

func _draw_particles() -> void:
	for m in motes:
		var shimmer := 0.45 + 0.55 * sin(clock * 3.4 + float(m["phase"]))
		var col := Color(1.0, 0.86, 0.42, 0.55 * shimmer) if m["gold"] else Color(0.78, 0.46, 1.0, 0.60 * shimmer)
		var pos := Vector2(float(m["x"]), float(m["y"]))
		var sz := float(m["size"])
		particles_fx.draw_rect(Rect2(pos, Vector2(sz, sz)), col)
		if m["gold"] or rift_surge > 0.25:
			particles_fx.draw_rect(Rect2(pos - Vector2(1.0, 1.0), Vector2(sz + 2.0, sz + 2.0)), Color(col.r, col.g, col.b, col.a * 0.28))

	# Subtle top/bottom cinematic frame glow gradient bars
	particles_fx.draw_rect(Rect2(0.0, 0.0, 1152.0, 34.0), Color(0.05, 0.02, 0.11, 0.42))
	particles_fx.draw_rect(Rect2(0.0, 616.0, 1152.0, 32.0), Color(0.05, 0.02, 0.11, 0.46))
