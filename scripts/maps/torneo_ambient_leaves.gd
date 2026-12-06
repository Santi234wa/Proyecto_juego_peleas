## torneo_ambient_leaves.gd
## Controlador de hojas arrastradas por el viento para el Torneo de Artes Marciales.
## Genera como máximo unas pocas hojas simultáneas (3-4) con física de balanceo suave.
class_name TorneoAmbientLeaves
extends Node2D

@export var max_leaves: int = 4
@export var wind_direction: Vector2 = Vector2(1.0, 0.32)
@export var base_speed: float = 55.0
@export var spawn_interval_min: float = 1.3
@export var spawn_interval_max: float = 2.8

class LeafItem:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var rot: float = 0.0
	var rot_speed: float = 0.0
	var sway_phase: float = 0.0
	var life: float = 0.0
	var max_life: float = 14.0
	var alpha: float = 0.0
	var color: Color = Color(0.42, 0.68, 0.18)
	var size: float = 4.0

var _leaves: Array[LeafItem] = []
var wind_clock := 0.0
var _spawn_timer: float = 1.0

func _ready() -> void:
	z_index = 2 # Detrás de los luchadores, por delante del fondo
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Iniciar el temporizador aleatorio
	_spawn_timer = randf_range(1.0, 2.5)

func _process(delta: float) -> void:
	wind_clock += delta
	var gust := 1.0 + 1.1 * pow(maxf(0.0, sin(wind_clock * 0.85)), 3.0)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = randf_range(spawn_interval_min, spawn_interval_max)
		if _leaves.size() < max_leaves:
			_spawn_leaf()

	var to_remove: Array[int] = []
	for i in range(_leaves.size()):
		var leaf: LeafItem = _leaves[i]
		leaf.life += delta
		leaf.rot += leaf.rot_speed * delta

		# Oscilación sinusoidal de balanceo en el aire
		var sway: float = sin(leaf.life * 3.5 + leaf.sway_phase) * 18.0
		leaf.pos.x += (leaf.vel.x * gust + sway * 0.4) * delta
		leaf.pos.y += (leaf.vel.y + abs(sway) * 0.2) * delta

		# Fade in suave al nacer, fade out al final
		if leaf.life < 1.0:
			leaf.alpha = clampf(leaf.life / 1.0, 0.0, 0.95)
		elif leaf.life > leaf.max_life - 1.5:
			leaf.alpha = clampf((leaf.max_life - leaf.life) / 1.5, 0.0, 0.95)
		else:
			leaf.alpha = 0.95

		# Despawn si toca el suelo del torneo (y > 590) o sale de pantalla
		if leaf.pos.y > 595.0 or leaf.pos.x > 1180.0 or leaf.life >= leaf.max_life:
			to_remove.append(i)

	# Limpiar hojas expiradas en orden inverso
	for i in range(to_remove.size() - 1, -1, -1):
		_leaves.remove_at(to_remove[i])

	queue_redraw()

func _spawn_leaf() -> void:
	var l := LeafItem.new()
	# Nacer cerca de la copa de los árboles de la izquierda (x: -20 a 350, y: 80 a 240)
	l.pos = Vector2(randf_range(-20.0, 360.0), randf_range(70.0, 250.0))
	var speed: float = base_speed * randf_range(0.85, 1.25)
	l.vel = wind_direction.normalized() * speed
	l.rot = randf_range(0.0, TAU)
	l.rot_speed = randf_range(-2.5, 2.5)
	l.sway_phase = randf_range(0.0, TAU)
	l.max_life = randf_range(10.0, 15.0)
	l.size = randf_range(3.5, 5.0)

	# Variación de tonos verdes y ocres de festival
	var palette := [
		Color(0.48, 0.72, 0.16),
		Color(0.36, 0.62, 0.14),
		Color(0.72, 0.68, 0.20),
		Color(0.58, 0.76, 0.24)
	]
	l.color = palette[randi() % palette.size()]
	_leaves.append(l)

func _draw() -> void:
	for leaf in _leaves:
		var c: Color = leaf.color
		c.a = leaf.alpha

		# Dibujar pequeña silueta de hoja romboidal pixel art
		var half_w: float = leaf.size * 0.75
		var half_h: float = leaf.size * 1.35
		var cos_r: float = cos(leaf.rot)
		var sin_r: float = sin(leaf.rot)

		var p_top := leaf.pos + Vector2(-sin_r * half_h, cos_r * half_h)
		var p_bot := leaf.pos + Vector2(sin_r * half_h, -cos_r * half_h)
		var p_right := leaf.pos + Vector2(cos_r * half_w, sin_r * half_w)
		var p_left := leaf.pos + Vector2(-cos_r * half_w, -sin_r * half_w)

		var pts := PackedVector2Array([p_top, p_right, p_bot, p_left])
		draw_colored_polygon(pts, c)
		# Borde fino oscuro para pixel art legibilidad
		draw_polyline(PackedVector2Array([p_top, p_right, p_bot, p_left, p_top]), Color(0.08, 0.14, 0.04, leaf.alpha * 0.8), 1.0)

