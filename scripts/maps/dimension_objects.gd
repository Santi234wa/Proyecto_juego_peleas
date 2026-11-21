## dimension_objects.gd
## Animación ambiental de elementos clave en Dimensión de los Ecos:
## 1. Astrolabio Dorado (Armillary Sphere en pedestal izquierdo)
## 2. Banderas Rojas Ceremoniales (colgadas de los arcos izquierdo y derecho)
## 3. Piedras Flotantes (arcos en ruinas y fragmentos que orbitan el vórtice cósmico)
## DRAGON BALL: ECOS — Pixel Art HD (1672 x 941)
class_name DimensionObjects
extends Node2D

@export_range(0.0, 3.0) var speed: float = 1.0
@export_range(0.0, 2.0) var intensity: float = 1.0
@export var enable_pixel_snap: bool = true

@export_range(0.1, 2.0) var astrolabe_rot_speed: float = 0.45
@export_range(0.5, 4.0) var banner_wave_speed: float = 2.2
@export_range(0.5, 6.0) var banner_wave_amp: float = 3.0
@export_range(0.2, 3.0) var stone_float_speed: float = 1.4
@export_range(0.5, 5.0) var stone_float_amp: float = 2.6

var elapsed: float = 0.0
var _materials: Array[ShaderMaterial] = []
var _patches: Array[Polygon2D] = []

const SHADER_RES = preload("res://shaders/dimension_objects.gdshader")

# Definición de regiones rectangulares para cada elemento (coordenadas de dimension_ecos.png)
const REGIONS := [
	# 0: Astrolabio dorado (esfera armilar sobre pedestal)
	{"name": "Astrolabe", "kind": 0, "rect": Rect2(140, 430, 135, 115), "margin": 8.0},
	# 1: Bandera roja izquierda
	{"name": "LeftBanner", "kind": 1, "rect": Rect2(115, 215, 130, 275), "margin": 10.0},
	# 2: Bandera roja derecha
	{"name": "RightBanner", "kind": 2, "rect": Rect2(1530, 250, 110, 280), "margin": 10.0},
	# 3: Fragmento de arco flotante 1 (arriba izquierda del vórtice)
	{"name": "FloatingArch1", "kind": 3, "rect": Rect2(540, 25, 130, 150), "margin": 16.0},
	# 4: Fragmento de arco flotante 2 (abajo derecha, bloque superior)
	{"name": "FloatingArch2", "kind": 4, "rect": Rect2(995, 255, 125, 145), "margin": 16.0},
	# 5: Fragmento de arco flotante 3 (abajo derecha, bloque inferior)
	{"name": "FloatingArch3", "kind": 5, "rect": Rect2(1010, 360, 120, 130), "margin": 16.0},
	# 6: Isla flotante con templo (centro izquierda)
	{"name": "FloatingIsland1", "kind": 6, "rect": Rect2(475, 310, 200, 140), "margin": 18.0},
	# 7: Isla flotante nevada (centro derecha)
	{"name": "FloatingIsland2", "kind": 7, "rect": Rect2(1085, 325, 185, 150), "margin": 18.0}
]

func _ready() -> void:
	var background := get_parent() as Sprite2D
	if not background or not background.texture:
		return

	# Centrar el origen en la esquina superior izquierda de la textura del fondo
	position = -background.texture.get_size() * 0.5
	var texture := background.texture

	for entry in REGIONS:
		_create_patch(entry["name"], entry["kind"], entry["rect"], entry["margin"], texture)

func _create_patch(patch_name: String, kind: int, rect: Rect2, margin: float, texture: Texture2D) -> void:
	var outline := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	])

	var patch := Polygon2D.new()
	patch.name = patch_name
	patch.polygon = outline
	patch.uv = outline
	patch.texture = texture
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_RES
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("clock", 0.0)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("patch_pos", rect.position)
	mat.set_shader_parameter("patch_size", rect.size)
	mat.set_shader_parameter("margin", margin)
	mat.set_shader_parameter("astrolabe_rot_speed", astrolabe_rot_speed)
	mat.set_shader_parameter("banner_wave_speed", banner_wave_speed)
	mat.set_shader_parameter("banner_wave_amp", banner_wave_amp)
	mat.set_shader_parameter("stone_float_speed", stone_float_speed)
	mat.set_shader_parameter("stone_float_amp", stone_float_amp)

	patch.material = mat
	_materials.append(mat)
	_patches.append(patch)
	add_child(patch)

func _process(delta: float) -> void:
	elapsed += delta * speed
	_update_shaders()

func _update_shaders() -> void:
	for mat in _materials:
		mat.set_shader_parameter("clock", elapsed)
		mat.set_shader_parameter("speed", speed)
