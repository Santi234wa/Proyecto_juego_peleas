## valley_clouds.gd
## Animación localizada de las nubes crepusculares en el fondo del Valle del Fin.
## Coordenadas en píxeles de la textura original (1672 x 941).
class_name ValleyClouds
extends Node2D

@export_range(0.0, 6.0) var sway_x: float = 2.5
@export_range(0.0, 3.0) var sway_y: float = 0.8
@export_range(0.1, 3.0) var speed: float = 0.75
@export var enable_pixel_snap: bool = true

var elapsed: float = 0.0
var _material: ShaderMaterial = null
var _cloud_patch: Polygon2D = null

func _ready() -> void:
	var background := get_parent() as Sprite2D
	if not background or not background.texture:
		return

	position = -background.texture.get_size() * 0.5

	# Región envolvente que abarca la franja del cielo donde flotan las nubes
	var outline := PackedVector2Array([
		Vector2(0, 0),
		Vector2(1672, 0),
		Vector2(1672, 240),
		Vector2(0, 240)
	])

	_cloud_patch = Polygon2D.new()
	_cloud_patch.name = "SkyCloudsPatch"
	_cloud_patch.polygon = outline
	_cloud_patch.uv = outline
	_cloud_patch.texture = background.texture
	_cloud_patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/valley_clouds.gdshader")
	_material.set_shader_parameter("speed", speed)
	_material.set_shader_parameter("sway_x", sway_x)
	_material.set_shader_parameter("sway_y", sway_y)
	_material.set_shader_parameter("enable_pixel_snap", enable_pixel_snap)
	_material.set_shader_parameter("clock", 0.0)

	_cloud_patch.material = _material
	add_child(_cloud_patch)

func _process(delta: float) -> void:
	elapsed += delta
	if _material:
		_material.set_shader_parameter("clock", elapsed)
		_material.set_shader_parameter("speed", speed)
		_material.set_shader_parameter("sway_x", sway_x)
		_material.set_shader_parameter("sway_y", sway_y)
