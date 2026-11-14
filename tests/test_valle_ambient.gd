## test_valle_ambient.gd
## Validación automatizada de animación ambiental completa y rendimiento:
## FASE 9 — ETAPA 2: Valle del Fin (Agua, Cascada, Arboleda y Nubes del Atardecer)
extends Node2D

var _passed: int = 0
var _failed: int = 0

const SCREENSHOT_DIR := "res://tests/screenshots"

func _ready() -> void:
	print("\n============================================================")
	print("  INICIANDO VALIDACIÓN AMBIENTAL: ETAPA 2 (VALLE DEL FIN)")
	print("============================================================\n")
	_run_validation()

func _assert(condition: bool, message: String) -> void:
	if condition:
		print("  ✅ [PASS] %s" % message)
		_passed += 1
	else:
		push_error("  ❌ [FAIL] %s" % message)
		_failed += 1

func _run_validation() -> void:
	DirAccess.make_dir_recursive_absolute(SCREENSHOT_DIR)

	var gdata = get_node_or_null("/root/GameData")
	if gdata:
		gdata.selected_map_id = "valle_del_fin"
		gdata.player1_data = load("res://resources/characters/goku.tres")
		gdata.player2_data = load("res://resources/characters/naruto.tres")
		gdata.current_mode = gdata.GameMode.LOCAL

	# 1. Cargar e instanciar escena del mapa Valle del Fin
	var valle_scene: PackedScene = load("res://scenes/maps/valle_del_fin.tscn")
	_assert(valle_scene != null, "Escena valle_del_fin.tscn cargada exitosamente.")

	var stage = valle_scene.instantiate()
	_assert(stage != null, "Instancia de valle_del_fin.tscn creada.")
	_assert(stage is CombatStage, "Stage hereda de CombatStage (compatibilidad 100%).")

	add_child(stage)

	# 2. Verificar nodos ambientales de agua, árboles y nubes
	var bg = stage.get_node_or_null("Background") as Sprite2D
	_assert(bg != null, "Nodo Background (Sprite2D) presente.")

	var water_ambience = bg.get_node_or_null("ValleyAmbience") if bg else null
	_assert(water_ambience != null, "Componente ValleyAmbience presente.")
	_assert(water_ambience != null and water_ambience.get_child_count() == 2, "Regiones de agua (superficie y cascada) configuradas.")

	var trees_node = bg.get_node_or_null("ValleyTrees") if bg else null
	_assert(trees_node != null, "Componente ValleyTrees para arboledas del fondo presente.")
	_assert(trees_node != null and trees_node.get("_material") != null, "ShaderMaterial de arboledas cargado correctamente.")
	if trees_node and trees_node.get("_material"):
		var mat = trees_node.get("_material") as ShaderMaterial
		var ws = mat.get_shader_parameter("wind_speed")
		var ss = mat.get_shader_parameter("sway_strength")
		_assert(ws != null and ws > 0.0, "Parámetro wind_speed activo en arboledas (%.2f)." % ws)
		_assert(ss != null and ss > 0.0, "Parámetro sway_strength activo en arboledas (%.2f px)." % ss)

	var sky_clouds_node = bg.get_node_or_null("ValleySkyClouds") if bg else null
	_assert(sky_clouds_node != null, "Componente ValleySkyClouds para nubes pintadas en el cielo presente.")
	if sky_clouds_node and sky_clouds_node.get("_material"):
		var mat = sky_clouds_node.get("_material") as ShaderMaterial
		var spd = mat.get_shader_parameter("speed")
		var sx = mat.get_shader_parameter("sway_x")
		_assert(spd != null and spd > 0.0, "Parámetro speed activo en nubes del cielo (%.2f)." % spd)
		_assert(sx != null and sx > 0.0, "Parámetro sway_x activo en nubes del cielo (%.2f px)." % sx)

	var clouds_node = stage.get_node_or_null("ValleyClouds")
	_assert(clouds_node != null, "Componente ValleyClouds para cirros del atardecer presente.")

	# Esperar 15 frames para inicialización física y combatientes
	for f in range(15):
		await get_tree().process_frame

	var p1 = stage.player1
	var p2 = stage.player2
	_assert(p1 != null and p1.data.id == "goku", "Jugador 1 (Goku) instanciado en combate.")
	_assert(p2 != null and p2.data.id == "naruto", "Jugador 2 (Naruto) instanciado en combate.")
	_assert(p1.position.y > 450.0 and p2.position.y > 450.0, "Luchadores apoyados sobre el suelo del valle.")

	# 3. Captura de 8 fotogramas secuenciales para validación visual de movimiento
	print("\n--- Captura de Movimiento Ambiental (8 fotogramas secuenciales) ---")
	var capture_points := {
		10: "valle_ambient_01.png",
		25: "valle_ambient_02.png",
		40: "valle_ambient_03.png",
		55: "valle_ambient_04.png",
		70: "valle_ambient_05.png",
		85: "valle_ambient_06.png",
		100: "valle_ambient_07.png",
		115: "valle_ambient_08.png"
	}

	for frame_idx in range(125):
		await get_tree().process_frame
		if capture_points.has(frame_idx):
			var filename: String = capture_points[frame_idx]
			_capture_screenshot(filename)

	# 4. Medición Pura de Rendimiento (FPS) sin interferencia de E/S de disco
	print("\n--- Medición de Rendimiento en Tiempo Real (120 frames puros) ---")
	var frame_count := 120
	var prev_ticks := Time.get_ticks_usec()
	var frame_times: Array[float] = []

	for i in range(frame_count):
		await get_tree().process_frame
		var now_ticks := Time.get_ticks_usec()
		var dt_sec := float(now_ticks - prev_ticks) / 1000000.0
		prev_ticks = now_ticks
		if dt_sec > 0.0001:
			frame_times.append(dt_sec)

	var total_dur: float = 0.0
	var max_dt: float = 0.0
	for dt in frame_times:
		total_dur += dt
		if dt > max_dt: max_dt = dt

	var avg_fps: float = float(frame_times.size()) / total_dur if total_dur > 0.0 else 60.0
	var min_fps: float = 1.0 / max_dt if max_dt > 0.0 else 60.0

	print("  Métricas de Rendimiento:")
	print("    FPS Promedio: %.1f FPS (%.2f ms/frame)" % [avg_fps, (total_dur / float(frame_times.size())) * 1000.0])
	print("    FPS Mínimo  : %.1f FPS (pico %.2f ms)" % [min_fps, max_dt * 1000.0])
	_assert(avg_fps >= 50.0, "Rendimiento óptimo mantenido (Promedio >= 50 FPS, medido: %.1f FPS)." % avg_fps)

	# 5. Verificar que tanto los árboles como las nubes y el agua avanzaron
	if trees_node:
		_assert(trees_node.elapsed > 0.0, "Reloj de arboledas avanzó continuamente (elapsed: %.2f s)." % trees_node.elapsed)
	if sky_clouds_node:
		_assert(sky_clouds_node.elapsed > 0.0, "Reloj de nubes del cielo avanzó continuamente (elapsed: %.2f s)." % sky_clouds_node.elapsed)
	if clouds_node:
		_assert(clouds_node._offset_x > 0.0, "Nubes del atardecer se desplazaron continuamente (offset_x: %.2f px)." % clouds_node._offset_x)

	print("\n============================================================")
	print("  RESULTADOS ETAPA 2: %d PASADAS, %d FALLIDAS" % [_passed, _failed])
	print("============================================================\n")

	if _failed == 0:
		print("✅ ETAPA 2 (VALLE DEL FIN) VALIDADA CON ÉXITO.")
	else:
		push_error("❌ SE ENCONTRARON FALLOS EN LA VALIDACIÓN DE ETAPA 2.")

	stage.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if _failed == 0 else 1)

func _capture_screenshot(filename: String) -> void:
	var vp := get_viewport()
	if vp:
		var tex := vp.get_texture()
		if tex:
			var img := tex.get_image()
			if img and not img.is_empty():
				var full_path := SCREENSHOT_DIR + "/" + filename
				var err := img.save_png(full_path)
				if err == OK:
					print("  📸 Fotograma capturado: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
				else:
					push_warning("  ⚠️ Error guardando captura %s: %d" % [full_path, err])
