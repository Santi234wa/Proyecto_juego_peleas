## valley_ambient_clouds.gd
## Nubes atmosféricas sutiles para el atardecer del Valle del Fin.
## Desplazamiento lento de cirros estilizados con gradiente cromático del atardecer
## (dorado-melocotón cerca del sol en la izquierda a lila-lavanda hacia la derecha).
class_name ValleyAmbientClouds
extends Node2D

@export var scroll_speed: float = 13.0
@export var cloud_opacity: float = 0.22

var _offset_x: float = 0.0

func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	_offset_x += scroll_speed * delta
	queue_redraw()

func _draw() -> void:
	# 4 formaciones de cirros estilizados a distintas alturas en la franja del cielo
	_cloud_pair(0, 34, 165, 13, 0.65)
	_cloud_pair(560, 66, 215, 17, 0.85)
	_cloud_pair(270, 96, 185, 14, 1.15)
	_cloud_pair(840, 128, 140, 11, 1.45)

func _cloud_pair(offset: float, y: float, width: float, height: float, rate: float) -> void:
	var x := fposmod(_offset_x * rate + offset + width, 1152 + width * 2) - width
	_draw_sunset_cloud(x, y, width, height)

func _draw_sunset_cloud(cx: float, cy: float, w: float, h: float) -> void:
	# Gradiente dinámico de color según posición horizontal frente al atardecer
	var t_x: float = clampf(cx / 1152.0, 0.0, 1.0)

	# Tonos del atardecer:
	# Izquierda (sol poniente): melocotón cálido
	# Centro: rosa violáceo
	# Derecha: lavanda crepuscular
	var c_base: Color
	var c_highlight: Color

	if t_x < 0.45:
		var factor = t_x / 0.45
		c_base = Color(0.96, 0.66, 0.60, cloud_opacity).lerp(Color(0.88, 0.58, 0.74, cloud_opacity), factor)
		c_highlight = Color(1.0, 0.86, 0.68, cloud_opacity * 1.45).lerp(Color(0.98, 0.76, 0.82, cloud_opacity * 1.4), factor)
	else:
		var factor = (t_x - 0.45) / 0.55
		c_base = Color(0.88, 0.58, 0.74, cloud_opacity).lerp(Color(0.70, 0.52, 0.84, cloud_opacity), factor)
		c_highlight = Color(0.98, 0.76, 0.82, cloud_opacity * 1.4).lerp(Color(0.86, 0.70, 0.94, cloud_opacity * 1.35), factor)

	# Silueta elíptica pixel art
	var pts_base := PackedVector2Array([
		Vector2(floor(cx - w * 0.50), floor(cy)),
		Vector2(floor(cx - w * 0.28), floor(cy - h * 0.48)),
		Vector2(floor(cx + w * 0.18), floor(cy - h * 0.50)),
		Vector2(floor(cx + w * 0.50), floor(cy)),
		Vector2(floor(cx + w * 0.22), floor(cy + h * 0.42)),
		Vector2(floor(cx - w * 0.22), floor(cy + h * 0.38))
	])
	draw_colored_polygon(pts_base, c_base)

	# Núcleo interior iluminado por el sol poniente
	var pts_core := PackedVector2Array([
		Vector2(floor(cx - w * 0.26), floor(cy - h * 0.10)),
		Vector2(floor(cx - w * 0.06), floor(cy - h * 0.30)),
		Vector2(floor(cx + w * 0.24), floor(cy - h * 0.05)),
		Vector2(floor(cx + w * 0.05), floor(cy + h * 0.18))
	])
	draw_colored_polygon(pts_core, c_highlight)
