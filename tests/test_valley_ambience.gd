extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	root.size = Vector2i(1152, 648)
	var stage := load("res://scenes/maps/valle_del_fin.tscn").instantiate() as Node2D
	root.add_child(stage)
	current_scene = stage
	await process_frame
	var ambience := stage.get_node("Background/ValleyAmbience")
	var background := stage.get_node("Background") as Sprite2D
	var original_transform := background.transform
	check(ambience.get_child_count() == 2, "Dos regiones de agua; sin duplicar el fondo")
	check(stage.get_node("Ground/CollisionShape2D").position == Vector2(590, 662), "Suelo original")
	check(stage.get_node("Ground/CollisionShape2D").shape.size == Vector2(1300, 80), "Colisión original")
	await create_timer(0.2).timeout
	check(ambience.elapsed > 0.0, "Reloj ambiental avanza")
	paused = true
	var frozen: float = ambience.elapsed
	await create_timer(0.15, true).timeout
	check(ambience.elapsed == frozen, "Pausa detiene el agua")
	paused = false
	await create_timer(0.1).timeout
	check(ambience.elapsed > frozen, "Reanudar continúa el agua")
	check(background.transform == original_transform, "Fondo inmóvil")
	check(stage.player1 != null and stage.player2 != null, "Combatientes presentes")
	if DisplayServer.get_name() != "headless":
		# Capturas de la misma escena con reloj controlado para inspección visual.
		paused = true
		await process_frame
		await RenderingServer.frame_post_draw
		ambience.set_process(false)
		var first_image: Image
		for index in range(24):
			ambience.elapsed = float(index) / 8.0
			ambience._update_materials()
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.save_png("res://../scratch/valley_%02d.png" % index)
			if index == 0:
				first_image = image
			elif index == 16:
				var inside := 0
				var outside := 0
				for y in range(image.get_height()):
					for x in range(image.get_width()):
						if image.get_pixel(x, y) != first_image.get_pixel(x, y):
							if Rect2i(281, 413, 582, 104).has_point(Vector2i(x, y)):
								inside += 1
							else:
								outside += 1
				check(inside > 100, "Movimiento visible del agua: %d píxeles" % inside)
				check(outside == 0, "Sin cambios fuera del agua: %d píxeles" % outside)
		paused = false
		ambience.set_process(true)
		for enabled in [false, true]:
			ambience.visible = enabled
			for warmup in range(30):
				await process_frame
			var started := Time.get_ticks_usec()
			for frame in range(180):
				await process_frame
			print("PERF effects=%s mean_ms=%.3f" % [enabled, float(Time.get_ticks_usec() - started) / 180000.0])
	stage.queue_free()
	await process_frame
	check(not is_instance_valid(ambience), "Efectos liberados al salir")
	print("VALLEY failures=", failures)
	quit(failures)
