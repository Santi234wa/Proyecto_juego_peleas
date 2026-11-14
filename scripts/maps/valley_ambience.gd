## Animación localizada sobre el PNG original. Coordenadas en píxeles de la imagen.
extends Node2D

@export_range(0.0, 1.0) var intensity: float = 0.7
@export_range(0.0, 2.0) var speed: float = 1.0
@export_range(0.0, 3.0) var ripple_amplitude_pixels: float = 2.0
@export_range(0.0, 0.15) var mist_opacity: float = 0.035
@export var reduced_effects: bool = false
@export var ambience_stream: AudioStream
@export_range(-40.0, 0.0) var ambience_volume_db: float = -22.0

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

func _process(delta: float) -> void:
	elapsed += delta * speed
	_update_materials()

func _update_materials() -> void:
	for material in _materials:
		material.set_shader_parameter("clock", elapsed)
		material.set_shader_parameter("ripple_amplitude", ripple_amplitude_pixels)
		material.set_shader_parameter("strength", intensity * (0.4 if reduced_effects else 1.0))
		material.set_shader_parameter("mist_opacity", mist_opacity * (0.35 if reduced_effects else 1.0))

func _notification(what: int) -> void:
	if _owns_audio and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]:
		var player := AudioManager.get_node_or_null("AmbiencePlayer") as AudioStreamPlayer
		if player:
			player.stream_paused = what == NOTIFICATION_PAUSED

func _exit_tree() -> void:
	if _owns_audio:
		AudioManager.stop_ambience(0.0)
