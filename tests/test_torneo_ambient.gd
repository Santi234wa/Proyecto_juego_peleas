## test_torneo_ambient.gd
## Validación automatizada de animación ambiental y rendimiento:
## FASE 9 — ETAPA 1: Torneo de Artes Marciales
extends Node2D

const TorneoStageClass = preload("res://scripts/maps/torneo_stage.gd")

var _passed: int = 0
var _failed: int = 0

const SCREENSHOT_DIR := "res://tests/screenshots"

func _ready() -> void:
	print("\n============================================================")
	print("  INICIANDO VALIDACIÓN AMBIENTAL: ETAPA 1 (TORNEO)")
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
		gdata.selected_map_id = "torneo"
		gdata.player1_data = load("res://resources/characters/goku.tres")
		gdata.player2_data = load("res://resources/characters/madara.tres")
		gdata.current_mode = gdata.GameMode.LOCAL

	# 1. Cargar e instanciar escena del mapa Torneo
	var torneo_scene: PackedScene = load("res://scenes/maps/torneo.tscn")
	_assert(torneo_scene != null, "Escena torneo.tscn cargada exitosamente.")

	var stage = torneo_scene.instantiate()
	_assert(stage != null, "Instancia de torneo.tscn creada.")
	_assert(stage is CombatStage, "Stage hereda de CombatStage (compatibilidad 100%).")
	_assert(stage.get_script() == TorneoStageClass, "Stage es de clase especializada TorneoStage.")

	add_child(stage)

	# 2. Verificar nodos ambientales y shader
	var bg = stage.get_node_or_null("Background") as Sprite2D
	_assert(bg != null, "Nodo Background (Sprite2D) presente.")
	_assert(bg != null and bg.material is ShaderMaterial, "Background posee ShaderMaterial asignado.")

	var mat := bg.material as ShaderMaterial if bg else null
	if mat:
		_assert(mat.shader != null, "Shader compilado correctamente en ShaderMaterial.")
		var ws = mat.get_shader_parameter("wind_speed")
		var tss = mat.get_shader_parameter("tree_sway_strength")
		var bws = mat.get_shader_parameter("banner_wave_strength")
		var ps = mat.get_shader_parameter("enable_pixel_snap")
		_assert(ws != null and ws > 0.0, "Parámetro wind_speed configurado (%.2f)." % (ws if ws else 0.0))
		_assert(tss != null and tss > 0.0, "Parámetro tree_sway_strength activo (%.4f)." % (tss if tss else 0.0))
		_assert(bws != null and bws > 0.0, "Parámetro banner_wave_strength activo (%.4f)." % (bws if bws else 0.0))
		_assert(ps == true, "Pixel Snap activado para preservar estética pixel art estricta.")

	var clouds = stage.get_node_or_null("AmbientClouds")
	_assert(clouds != null, "Nodo AmbientClouds generado y vinculado.")

	var leaves = stage.get_node_or_null("AmbientLeaves")
	_assert(leaves != null, "Nodo AmbientLeaves generado y vinculado.")

	# Esperar 15 frames para inicialización física y de combatientes
	for f in range(15):
		await get_tree().process_frame

	var p1 = stage.player1
	var p2 = stage.player2
	_assert(p1 != null and p1.data.id == "goku", "Jugador 1 (Goku) instanciado en combate.")
	_assert(p2 != null and p2.data.id == "madara", "Jugador 2 (Madara) instanciado en combate.")
	_assert(p1.position.y > 450.0 and p2.position.y > 450.0, "Luchadores apoyados sobre el suelo del torneo.")

	# 3. Captura de Frames Secuenciales para Validación Visual
	print("\n--- Captura de Movimiento Ambiental (8 fotogramas secuenciales) ---")
	var capture_points := {
		10: "torneo_ambient_01.png",
		25: "torneo_ambient_02.png",
		40: "torneo_ambient_03.png",
		55: "torneo_ambient_04.png",
		70: "torneo_ambient_05.png",
		85: "torneo_ambient_06.png",
		100: "torneo_ambient_07.png",
		115: "torneo_ambient_08.png"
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

	# 4. Verificar desplazamiento de nubes tras los 180 frames
	if clouds and clouds.get("_offset_x") != null:
		var off_x: float = clouds.get("_offset_x")
		_assert(off_x > 0.0, "Nubes atmosféricas se desplazaron continuamente (offset_x: %.2f px)." % off_x)

	print("\n============================================================")
	print("  RESULTADOS ETAPA 1: %d PASADAS, %d FALLIDAS" % [_passed, _failed])
	print("============================================================\n")

	if _failed == 0:
		print("✅ ETAPA 1 (TORNEO DE ARTES MARCIALES) VALIDADA CON ÉXITO.")
	else:
		push_error("❌ SE ENCONTRARON FALLOS EN LA VALIDACIÓN DE ETAPA 1.")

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
