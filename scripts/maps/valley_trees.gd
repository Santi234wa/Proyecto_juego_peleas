## valley_trees.gd
## Animación localizada de vegetación y copas de árboles en el fondo del Valle del Fin.
## Coordenadas en píxeles de la textura original (1672 x 941).
class_name ValleyTrees
extends Node2D

@export_range(0.0, 4.0) var sway_strength: float = 1.6
@export_range(0.1, 3.0) var wind_speed: float = 1.25
@export var enable_pixel_snap: bool = true

var elapsed: float = 0.0
var _material: ShaderMaterial = null
var _tree_patch: Polygon2D = null

func _ready() -> void:
	var background := get_parent() as Sprite2D
	if not background or not background.texture:
		return

	position = -background.texture.get_size() * 0.5

	# Región envolvente que abarca la arboleda de la isla central y orillas laterales
	var outline := PackedVector2Array([
		Vector2(200, 460),
		Vector2(1280, 460),
		Vector2(1280, 600),
		Vector2(200, 600)
	])

	_tree_patch = Polygon2D.new()
	_tree_patch.name = "TreeCanopies"
	_tree_patch.polygon = outline
	_tree_patch.uv = outline
	_tree_patch.texture = background.texture
	_tree_patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/valley_trees.gdshader")
	_material.set_shader_parameter("wind_speed", wind_speed)
	_material.set_shader_parameter("sway_strength", sway_strength)
	_material.set_shader_parameter("enable_pixel_snap", enable_pixel_snap)
	_material.set_shader_parameter("clock", 0.0)

	_tree_patch.material = _material
	add_child(_tree_patch)

func _process(delta: float) -> void:
	elapsed += delta
	if _material:
		_material.set_shader_parameter("clock", elapsed)
		_material.set_shader_parameter("wind_speed", wind_speed)
		_material.set_shader_parameter("sway_strength", sway_strength)
