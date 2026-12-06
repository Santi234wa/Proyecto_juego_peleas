## Animación localizada sobre el PNG original. Coordenadas en píxeles de la imagen.
extends Node2D

@export_range(0.0, 1.0) var intensity: float = 0.7
@export_range(0.0, 2.0) var speed: float = 1.0
@export_range(0.0, 3.0) var ripple_amplitude_pixels: float = 2.0
@export_range(0.0, 0.15) var mist_opacity: float = 0.095
@export_range(0.0, 1.0) var reflection_amount := 0.48
@export var reduced_effects: bool = false
@export var ambience_stream: AudioStream
@export_range(-40.0, 0.0) var ambience_volume_db: float = -22.0

var rain_intensity := 0.0
var lake_reflection := ShaderMaterial.new()
var elapsed: float = 0.0
var _materials: Array[ShaderMaterial] = []
var _owns_audio: bool = false

func _ready() -> void:
	var background := get_parent() as Sprite2D
	if not background or not background.texture:
		return
	position = -background.texture.get_size() * 0.5
	_add_water(background.texture, PackedVector2Array([
		Vector2(410, 630), Vector2(846, 630), Vector2(864, 602),
		Vector2(1250, 602), Vector2(1233, 682), Vector2(410, 682)
	]), false)
	_add_water(background.texture, PackedVector2Array([
		Vector2(423, 699), Vector2(1219, 699), Vector2(1219, 748),
		Vector2(423, 748)
	]), true)
	if ambience_stream:
		AudioManager.play_ambience(ambience_stream, 0.0, ambience_volume_db)
		_owns_audio = true

func _add_water(texture: Texture2D, outline: PackedVector2Array, waterfall: bool) -> void:
	var patch := Polygon2D.new()
	patch.name = "Waterfall" if waterfall else "WaterSurface"
	patch.polygon = outline
	patch.uv = outline
	patch.texture = texture
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/valley_water.gdshader")
	material.set_shader_parameter("waterfall", waterfall)
	patch.material = material
	_materials.append(material)
	add_child(patch)
	_update_materials()

# Capture after animated scenery, before fighters and HUD, to keep UI out of the lake.
func add_lake_reflection(layer: Node2D) -> void:
	var capture := BackBufferCopy.new()
	capture.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(capture)
	var original := get_node("WaterSurface") as Polygon2D
	var patch := Polygon2D.new()
	patch.polygon = original.polygon
	patch.uv = original.uv
	patch.texture = original.texture
	lake_reflection.shader = preload("res://shaders/valley_lake_reflection.gdshader")
	patch.material = lake_reflection
	layer.add_child(patch)
	patch.global_transform = original.global_transform

func _process(delta: float) -> void:
	elapsed += delta * speed
	queue_redraw()
	_update_materials()

func _update_materials() -> void:
	lake_reflection.set_shader_parameter("clock", elapsed)
	lake_reflection.set_shader_parameter("rain_intensity", rain_intensity)
	lake_reflection.set_shader_parameter("reflection_amount", 0.0 if reduced_effects else reflection_amount)
	for material in _materials:
		material.set_shader_parameter("clock", elapsed)
		material.set_shader_parameter("reflection_amount", 0.0 if reduced_effects else reflection_amount)
		material.set_shader_parameter("ripple_amplitude", ripple_amplitude_pixels * (1.0 + rain_intensity * 0.7))
		material.set_shader_parameter("strength", intensity * (0.4 if reduced_effects else 1.0))
		material.set_shader_parameter("mist_opacity", mist_opacity * (1.0 + rain_intensity) * (0.35 if reduced_effects else 1.0))

func _notification(what: int) -> void:
	if _owns_audio and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]:
		var player := AudioManager.get_node_or_null("AmbiencePlayer") as AudioStreamPlayer
		if player:
			player.stream_paused = what == NOTIFICATION_PAUSED

func _exit_tree() -> void:
	if _owns_audio:
		AudioManager.stop_ambience(0.0)

func _draw() -> void:
	if reduced_effects:
		return
	# Fine spray rises from the lip, then falls back into the curtain.
	for i in 46:
		var phase := fposmod(elapsed * (0.76 + 0.09 * (i % 4)) + i * 0.618, 1.0)
		var x := 428.0 + fmod(i * 89.7, 770.0) + 12.0 * phase
		var y := 700.0 - sin(PI * phase) * (4 + i % 9) + phase * phase * 11.0
		draw_rect(Rect2(roundf(x), roundf(y), 2 + i % 2, 2), Color(0.86, 0.89, 1, sin(PI * phase) * intensity))
	# Amber leaves trace intermittent gusts between the two statues.
	for i in 9:
		var time := elapsed + i * 2.73
		var drift := time * (76 + i * 4) + 35 * sin(time * 0.7)
		var pos := Vector2(fposmod(drift, 1820) - 80, 380 + i * 29 + 29 * sin(time * 1.35))
		var axis := Vector2(4.0 + 2.0 * cos(time * 4), 2.5 * sin(time * 3))
		draw_line((pos - axis).round(), (pos + axis).round(), Color(0.96, 0.60, 0.24, 0.85 * intensity), 3)
