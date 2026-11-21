## test_dimension_animated.gd
## Validación automatizada de animación ambiental completa y rendimiento:
## FASE 9 — ETAPA 3: Dimensión de los Ecos (Astrolabio, Banderas Rojas y Piedras Flotantes)
extends Node2D

var _passed: int = 0
var _failed: int = 0

const SCREENSHOT_DIR := "res://tests/screenshots"

func _ready() -> void:
	print("\n============================================================")
	print("  INICIANDO VALIDACIÓN AMBIENTAL: ETAPA 3 (DIMENSIÓN DE LOS ECOS)")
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
		gdata.selected_map_id = "dimension_ecos"
		gdata.player1_data = load("res://resources/characters/goku.tres")
		gdata.player2_data = load("res://resources/characters/naruto.tres")
		gdata.current_mode = gdata.GameMode.LOCAL

	# 1. Cargar e instanciar escena del mapa Dimensión de los Ecos
	var dim_scene: PackedScene = load("res://scenes/maps/dimension_ecos.tscn")
	_assert(dim_scene != null, "Escena dimension_ecos.tscn cargada exitosamente.")

	var stage = dim_scene.instantiate()
	_assert(stage != null, "Instancia de dimension_ecos.tscn creada.")
	_assert(stage is CombatStage, "Stage hereda de CombatStage (compatibilidad 100%).")

	add_child(stage)

	# 2. Verificar nodos ambientales
	var bg = stage.get_node_or_null("Background") as Sprite2D
	_assert(bg != null, "Nodo Background (Sprite2D) presente.")

	var ambience_node = bg.get_node_or_null("DimensionAmbience") if bg else null
	_assert(ambience_node != null, "Componente DimensionAmbience (vórtice, grietas y portales) presente.")

	var objects_node = bg.get_node_or_null("DimensionObjects") if bg else null
	_assert(objects_node != null, "Componente DimensionObjects para elementos interactivos presente.")

	if objects_node:
		_assert(objects_node.get_child_count() == 8, "8 parches de animación ambiental configurados.")

		# Comprobar presencia de cada elemento requerido
		var astrolabe = objects_node.get_node_or_null("Astrolabe") as Polygon2D
		_assert(astrolabe != null, "Parche de Astrolabio Dorado (Armillary Sphere) presente.")

		var left_banner = objects_node.get_node_or_null("LeftBanner") as Polygon2D
		_assert(left_banner != null, "Parche de Bandera Roja Izquierda presente.")

		var right_banner = objects_node.get_node_or_null("RightBanner") as Polygon2D
		_assert(right_banner != null, "Parche de Bandera Roja Derecha presente.")

		var arch1 = objects_node.get_node_or_null("FloatingArch1") as Polygon2D
		var arch2 = objects_node.get_node_or_null("FloatingArch2") as Polygon2D
		var arch3 = objects_node.get_node_or_null("FloatingArch3") as Polygon2D
		_assert(arch1 != null and arch2 != null and arch3 != null, "Tres fragmentos de arcos de piedra flotantes presentes.")

		var island1 = objects_node.get_node_or_null("FloatingIsland1") as Polygon2D
		var island2 = objects_node.get_node_or_null("FloatingIsland2") as Polygon2D
		_assert(island1 != null and island2 != null, "Dos islas celestiales flotantes presentes.")

		# Validar parámetros de ShaderMaterial
		if astrolabe and astrolabe.material is ShaderMaterial:
			var mat = astrolabe.material as ShaderMaterial
			var rot_spd = mat.get_shader_parameter("astrolabe_rot_speed")
			var ok = (rot_spd != null and float(rot_spd) > 0.0)
			_assert(ok, "Parámetro astrolabe_rot_speed activo (%s rad/s)." % str(rot_spd))

		if left_banner and left_banner.material is ShaderMaterial:
			var mat = left_banner.material as ShaderMaterial
			var b_amp = mat.get_shader_parameter("banner_wave_amp")
			var ok = (b_amp != null and float(b_amp) > 0.0)
			_assert(ok, "Parámetro banner_wave_amp activo (%s px)." % str(b_amp))

		if arch1 and arch1.material is ShaderMaterial:
			var mat = arch1.material as ShaderMaterial
			var s_amp = mat.get_shader_parameter("stone_float_amp")
			var ok = (s_amp != null and float(s_amp) > 0.0)
			_assert(ok, "Parámetro stone_float_amp activo (%s px)." % str(s_amp))

	# Esperar inicialización de combatientes y física
	for f in range(15):
		await get_tree().process_frame

	var p1 = stage.player1
	var p2 = stage.player2
	_assert(p1 != null and p1.data.id == "goku", "Jugador 1 (Goku) instanciado en combate.")
	_assert(p2 != null and p2.data.id == "naruto", "Jugador 2 (Naruto) instanciado en combate.")

	# 3. Captura de 8 fotogramas secuenciales para validación visual de movimiento
	print("\n--- Captura de Movimiento Ambiental (8 fotogramas secuenciales) ---")
	var capture_points := {
		10: "dimension_ambient_01.png",
		25: "dimension_ambient_02.png",
		40: "dimension_ambient_03.png",
		55: "dimension_ambient_04.png",
		70: "dimension_ambient_05.png",
		85: "dimension_ambient_06.png",
		100: "dimension_ambient_07.png",
		115: "dimension_ambient_08.png"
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
		if dt > max_dt:
			max_dt = dt

	var avg_fps := float(frame_times.size()) / total_dur if total_dur > 0.0 else 60.0
	var min_fps := 1.0 / max_dt if max_dt > 0.0 else 60.0

	print("  Métricas de Rendimiento:")
	print("    FPS Promedio: %.1f FPS (%.2f ms/frame)" % [avg_fps, (1000.0 / avg_fps) if avg_fps > 0.0 else 0.0])
	print("    FPS Mínimo  : %.1f FPS (pico %.2f ms)" % [min_fps, max_dt * 1000.0])

	_assert(avg_fps >= 50.0, "Rendimiento óptimo mantenido (Promedio >= 50 FPS, medido: %.1f FPS)." % avg_fps)

	# 5. Validación del reloj y pausa
	if objects_node:
		var initial_clock = objects_node.elapsed
		_assert(initial_clock > 0.0, "Reloj de DimensionObjects avanzó continuamente (elapsed: %.2f s)." % initial_clock)

		get_tree().paused = true
		var paused_clock = objects_node.elapsed
		for pf in range(10):
			await get_tree().process_frame
		_assert(objects_node.elapsed == paused_clock, "El sistema de pausa congela inmediatamente la animación de DimensionObjects.")

		get_tree().paused = false
		for pf in range(5):
			await get_tree().process_frame
		_assert(objects_node.elapsed > paused_clock, "Reanudar continúa el reloj de animación correctamente.")

	print("\n============================================================")
	print("  RESULTADOS ETAPA 3: %d PASADAS, %d FALLIDAS" % [_passed, _failed])
	print("============================================================\n")

	if _failed == 0:
		print("✅ ETAPA 3 (DIMENSIÓN DE LOS ECOS) VALIDADA CON ÉXITO.")
	else:
		push_error("❌ HUBO %d FALLOS EN LA VALIDACIÓN DE ETAPA 3." % _failed)

	get_tree().quit(_failed)

func _capture_screenshot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	if img:
		var target_path = SCREENSHOT_DIR.path_join(filename)
		var err = img.save_png(target_path)
		if err == OK:
			print("  📸 Fotograma capturado: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
		else:
			push_error("  ❌ Error guardando captura %s: código %d" % [filename, err])
