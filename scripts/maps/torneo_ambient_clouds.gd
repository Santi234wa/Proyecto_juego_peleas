## torneo_ambient_clouds.gd
## Desplazamiento lento de cirros sutiles en la franja superior del cielo soleado.
## No mueve el fondo principal ni duplica los cúmulos pintados en las montañas.
class_name TorneoAmbientClouds
extends Node2D

@export var scroll_speed: float = 7.0
@export var cloud_opacity: float = 0.24

var _offset_x: float = 0.0

func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	_offset_x = fposmod(_offset_x + scroll_speed * delta, 1152.0)
	queue_redraw()

func _draw() -> void:
	# Dibujar 3 cirros estilizados a diferentes alturas en el cielo superior
	_draw_wispy_cloud(_offset_x, 26.0, 140.0, 12.0)
	_draw_wispy_cloud(_offset_x - 1152.0, 26.0, 140.0, 12.0)

	_draw_wispy_cloud(fposmod(_offset_x + 580.0, 1152.0), 48.0, 180.0, 14.0)
	_draw_wispy_cloud(fposmod(_offset_x + 580.0, 1152.0) - 1152.0, 48.0, 180.0, 14.0)

	_draw_wispy_cloud(fposmod(_offset_x + 290.0, 1152.0), 72.0, 110.0, 10.0)
	_draw_wispy_cloud(fposmod(_offset_x + 290.0, 1152.0) - 1152.0, 72.0, 110.0, 10.0)

func _draw_wispy_cloud(cx: float, cy: float, w: float, h: float) -> void:
	var c_col := Color(1.0, 0.98, 0.95, cloud_opacity)
	var c_core := Color(1.0, 1.0, 1.0, cloud_opacity * 1.35)

	# Silueta elíptica suave de cirro pixel art
	var pts_base := PackedVector2Array([
		Vector2(cx - w * 0.50, cy),
		Vector2(cx - w * 0.25, cy - h * 0.45),
		Vector2(cx + w * 0.15, cy - h * 0.50),
		Vector2(cx + w * 0.50, cy),
		Vector2(cx + w * 0.20, cy + h * 0.40),
		Vector2(cx - w * 0.20, cy + h * 0.35)
	])
	draw_colored_polygon(pts_base, c_col)

	# Núcleo interior brillante
	var pts_core := PackedVector2Array([
		Vector2(cx - w * 0.25, cy),
		Vector2(cx - w * 0.05, cy - h * 0.25),
		Vector2(cx + w * 0.25, cy),
		Vector2(cx + w * 0.05, cy + h * 0.20)
	])
	draw_colored_polygon(pts_core, c_core)

