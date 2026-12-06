extends Node2D

var elapsed := 0.0
var wet_seconds := 0.0
var intensity := 0.0
var raining := false
var interval := 0.0
var rng := RandomNumberGenerator.new()
var sources: Array[AnimatedSprite2D] = []
var mirrors: Array[Sprite2D] = []
var transforms: Array[Transform2D] = []
var materials: Array[ShaderMaterial] = []
var rain := preload("res://scripts/maps/observatorio_rain.gd").new()
var valley: Node2D

func _ready() -> void:
	process_priority = 100
	var stage := get_parent() as CombatStage
	var background := stage.get_node("Background") as Sprite2D
	valley = background.get_node_or_null("ValleyAmbience")
	var obsidian := background.has_node("ObservatoryWeather")
	var bounds := background.global_transform * background.get_rect()
	var ground := stage.get_node("Ground/CollisionShape2D") as CollisionShape2D
	var floor_y := ground.to_global(ground.shape.get_rect().position).y
	var floor_start := (floor_y - bounds.position.y) / bounds.size.y - (0.15 if valley else 0.105)
	if valley:
		valley.call("add_lake_reflection", self)
	var puddles := Sprite2D.new()
	puddles.texture = background.texture
	puddles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(puddles)
	puddles.global_transform = background.global_transform
	var pool_material := ShaderMaterial.new()
	pool_material.shader = preload("res://shaders/stage_puddles.gdshader")
	pool_material.set_shader_parameter("floor_start", floor_start)
	puddles.material = pool_material
	materials.append(pool_material)
	var ground_mirror := Transform2D(Vector2.RIGHT, Vector2(0, -0.66), Vector2(0, floor_y * 1.66))
	_add_mirrors(stage, bounds, floor_y, floor_start, ground_mirror, obsidian)
	rain.floor_top = bounds.position.y + bounds.size.y * floor_start
	add_child(rain)
	rain.visible = false
	rng.randomize()
	raining = rng.randf() < 0.35
	_schedule_interval()

func _schedule_interval() -> void:
	interval = rng.randf_range(12, 29) if raining else rng.randf_range(17, 48)

func _add_mirrors(stage: CombatStage, bounds: Rect2, floor_y: float, floor_start: float, transform_map: Transform2D, obsidian: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/observatorio_reflection.gdshader")
	mat.set_shader_parameter("stage_bounds", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
	mat.set_shader_parameter("floor_y", floor_y)
	mat.set_shader_parameter("floor_start", floor_start)
	mat.set_shader_parameter("dry_reflectivity", 0.36 if obsidian else 0.0)
	materials.append(mat)
	for fighter: CharacterBase in [stage.player1, stage.player2]:
		var sprite := fighter.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite:
			var mirror := Sprite2D.new()
			mirror.material = mat
			mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(mirror)
			sources.append(sprite)
			mirrors.append(mirror)
			transforms.append(transform_map)

func _process(delta: float) -> void:
	elapsed += delta
	interval -= delta
	if interval <= 0.0:
		raining = not raining
		_schedule_interval()
	intensity = move_toward(intensity, 1.0 if raining else 0.0, delta * 0.4)
	wet_seconds = clampf(wet_seconds + delta * (1.5 * intensity - 0.45), 0.0, 35.0)
	rain.visible = intensity > 0.005
	rain.modulate.a = intensity
	if valley:
		valley.set("rain_intensity", intensity)
	for mat in materials:
		mat.set_shader_parameter("clock", elapsed)
		mat.set_shader_parameter("wet_seconds", wet_seconds)
	for i in sources.size():
		var source := sources[i]
		var mirror := mirrors[i]
		mirror.visible = source.is_visible_in_tree() and source.sprite_frames != null
		if mirror.visible:
			mirror.texture = source.sprite_frames.get_frame_texture(source.animation, source.frame)
			mirror.flip_h = source.flip_h
			mirror.flip_v = source.flip_v
			mirror.offset = source.offset
			mirror.centered = source.centered
			mirror.self_modulate = source.self_modulate * source.modulate * source.get_parent().modulate
			mirror.global_transform = transforms[i] * source.global_transform
