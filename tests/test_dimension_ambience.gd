extends SceneTree

var failures := 0
var checks := 0
var capture_dir := ""

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	root.size = Vector2i(1152, 648)
	var stage := load("res://scenes/maps/dimension_ecos.tscn").instantiate() as Node2D
	root.add_child(stage)
	current_scene = stage
	await process_frame
	var ambience := stage.get_node("Background/DimensionAmbience")
	var background := stage.get_node("Background") as Sprite2D
	var original_transform := background.transform
	check(ambience._materials.size() == 5, "Cinco regiones localizadas")
	check(ambience._fragments.size() == 3, "Tres fragmentos independientes")
	check(stage.get_node("Ground/CollisionShape2D").position == Vector2(587, 572), "Posición original del suelo")
	check(stage.get_node("Ground/CollisionShape2D").shape.size == Vector2(1300, 80), "Tamaño original de colisión")
	await create_timer(0.2).timeout
	check(ambience.elapsed > 0.0, "Reloj ambiental avanza")
	paused = true
	var frozen: float = ambience.elapsed
	var fragment_position: Vector2 = ambience._fragments[0].position
	await create_timer(0.15, true).timeout
	check(ambience.elapsed == frozen and ambience._fragments[0].position == fragment_position, "Pausa detiene shader y fragmentos")
	paused = false
	await create_timer(0.1).timeout
	check(ambience.elapsed > frozen, "Reanudar continúa el movimiento")
	check(background.transform == original_transform, "Fondo inmóvil")
	ambience.reduced_effects = true
	ambience._update_effects()
	check(is_equal_approx(ambience._materials[0].get_shader_parameter("strength"), ambience.intensity * 0.35), "Modo reducido atenúa energía")
	ambience.reduced_effects = false
	ambience._update_effects()
	check(stage.player1 != null and stage.player2 != null, "Goku y Naruto en combate local")
	if DisplayServer.get_name() != "headless":
		await _visual_check(ambience)
	stage.queue_free()
	await process_frame
	check(not is_instance_valid(ambience), "Efectos liberados al salir")
	# Comprobar el mismo escenario con los otros luchadores y control IA.
	var data := root.get_node("GameData")
	data.player1_data = load("res://resources/characters/madara.tres")
	data.player2_data = load("res://resources/characters/vegetto.tres")
	data.current_mode = data.GameMode.VS_AI
	var ai_stage := load("res://scenes/maps/dimension_ecos.tscn").instantiate() as Node2D
	root.add_child(ai_stage)
	current_scene = ai_stage
	await create_timer(0.4).timeout
	check(ai_stage.player1.data.id == "madara" and ai_stage.player2.data.id == "vegetto", "Madara y Vegetto en el escenario")
	check(ai_stage.player2.has_node("EnemyAI") and root.get_node("InputManager").is_player_ai(2), "Control IA activo")
	ai_stage.queue_free()
	await process_frame
	check(not root.get_node("InputManager").is_player_ai(2), "IA liberada al salir")
	print("DIMENSION checks=%d failures=%d" % [checks, failures])
	quit(failures)

func _capture() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _visual_check(ambience: Node2D) -> void:
	capture_dir = ProjectSettings.globalize_path("res://").path_join("../scratch/dimension_preview").simplify_path()
	check(DirAccess.make_dir_recursive_absolute(capture_dir) == OK, "Carpeta de capturas disponible")
	paused = true
	await _capture()
	ambience.set_process(false)
	var first_image: Image
	for index in range(48):
		ambience.elapsed = float(index) / 8.0
		ambience._update_effects()
		var image := await _capture()
		var save_error := image.save_png(capture_dir + "/frame_%02d.png" % index)
		if save_error != OK:
			check(false, "Error guardando captura %d: %d" % [index, save_error])
		if index == 0:
			first_image = image
		elif index == 20:
			var changed := 0
			for y in range(image.get_height()):
				for x in range(image.get_width()):
					if image.get_pixel(x, y) != first_image.get_pixel(x, y):
						changed += 1
			check(changed > 1000, "Movimiento visible: %d píxeles" % changed)
			var protected: Array[Rect2i] = [
				Rect2i(45, 32, 230, 18), Rect2i(877, 32, 230, 18),
				Rect2i(215, 100, 100, 35), Rect2i(920, 108, 100, 35),
				Rect2i(37, 175, 42, 185), Rect2i(990, 220, 40, 130), Rect2i(430, 472, 280, 28)
			]
			var protected_changes := 0
			for region in protected:
				var region_changes := 0
				for y in range(region.position.y, region.end.y):
					for x in range(region.position.x, region.end.x):
						if image.get_pixel(x, y) != first_image.get_pixel(x, y):
							protected_changes += 1
							region_changes += 1
				if region_changes > 0:
					print("PROTECTED region=%s changed=%d" % [region, region_changes])
			check(protected_changes == 0, "HUD, interiores, columnas y centro del suelo estáticos: %d cambios" % protected_changes)
			# Comparar tinta opaca del contador, no su panel semitransparente.
			var glyph_changes := 0
			var glyph_pixels := 0
			for y in range(32, 59):
				for x in range(555, 595):
					var pixel := first_image.get_pixel(x, y)
					if minf(pixel.r, minf(pixel.g, pixel.b)) > 0.98:
						glyph_pixels += 1
						if image.get_pixel(x, y) != pixel:
							glyph_changes += 1
			check(glyph_pixels > 20 and glyph_changes == 0, "Números del HUD preservados")
	# Comparación de tiempo de fotograma con sincronización vertical desactivada.
	paused = false
	ambience.set_process(true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for enabled in [false, true]:
		ambience.visible = enabled
		ambience.set_process(enabled)
		for warmup in range(60):
			await process_frame
		var started := Time.get_ticks_usec()
		for frame in range(240):
			await process_frame
		print("PERF effects=%s mean_ms=%.3f" % [enabled, float(Time.get_ticks_usec() - started) / 240000.0])
