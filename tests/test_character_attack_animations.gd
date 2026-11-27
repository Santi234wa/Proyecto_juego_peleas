extends SceneTree

var failures := 0
var passed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func _run() -> void:
	var stage := load("res://scenes/maps/test_map.tscn").instantiate() as Node2D
	root.add_child(stage)
	current_scene = stage
	await process_frame
	var goku := stage.get_node("Player1") as CharacterBase
	var naruto := stage.get_node("Player2") as CharacterBase
	var goku_sprite := goku.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var naruto_sprite := naruto.get_node("AnimatedSprite2D") as AnimatedSprite2D
	for item in [[goku_sprite, "idle", 12], [goku_sprite, "hurt", 12], [goku_sprite, "ssj_idle", 12], [goku_sprite, "ssj_hurt", 12], [goku_sprite, "punch_1", 4], [goku_sprite, "punch_2", 4], [goku_sprite, "kick", 4], [goku_sprite, "ssj_punch_1", 4], [goku_sprite, "ssj_punch_2", 4], [goku_sprite, "ssj_kick", 4], [naruto_sprite, "punch_1", 8], [naruto_sprite, "punch_2", 8], [naruto_sprite, "kick", 7]]:
		var sprite: AnimatedSprite2D = item[0]
		check(sprite.sprite_frames.has_animation(item[1]), "%s tiene %s" % [sprite.name, item[1]])
		if sprite.sprite_frames.has_animation(item[1]):
			check(sprite.sprite_frames.get_frame_count(item[1]) == item[2], "%s conserva los %d fotogramas" % [item[1], item[2]])
			check(sprite.sprite_frames.get_frame_texture(item[1], 0).get_size() == Vector2(68, 68), "%s mantiene lienzo 68x68" % item[1])
	check(goku_sprite.sprite_frames.get_animation_loop("idle") and goku_sprite.sprite_frames.get_animation_loop("ssj_idle"), "Idle normal y SSJ repiten en bucle")
	check(not goku_sprite.sprite_frames.get_animation_loop("hurt") and not goku_sprite.sprite_frames.get_animation_loop("ssj_hurt"), "Las reacciones al golpe no se quedan repitiendo")
	var goku_attack = goku.state_machine.get_node("Attack")
	var naruto_attack = naruto.state_machine.get_node("Attack")
	check(goku_attack.base_animations == ["punch_1", "punch_2", "kick"], "Combo de Goku tiene dos puños y patada")
	check(naruto_attack.base_animations == ["punch_1", "punch_2", "kick"], "Combo de Naruto incluye dos puños y patada")
	check(goku.data.attack_duration == 0.40 and goku.data.attack_active_start == 0.09 and goku.data.attack_active_end == 0.23, "Goku tiene ataques más ágiles")
	goku.play_animation("idle")
	check(goku_sprite.animation == "idle", "Goku normal reproduce su nuevo idle")
	goku.is_transformed = true
	goku.play_animation("idle")
	check(goku_sprite.animation == "ssj_idle", "Goku SSJ reproduce el idle dorado")
	goku.play_animation("hurt")
	check(goku_sprite.animation == "ssj_hurt", "Goku SSJ reproduce la reacción al golpe dorada")
	goku.is_transformed = false
	check(naruto.data.attack_duration == 0.52 and naruto.data.attack_active_start == 0.18 and naruto.data.attack_active_end == 0.36, "Tiempos originales de Naruto")
	goku.state_machine.transition_to("Attack")
	check(goku_sprite.animation == "punch_1", "Goku inicia con el nuevo puño")
	goku_attack.set("_buffered", true)
	goku_attack.physics_update(goku.data.attack_duration)
	check(goku_sprite.animation == "punch_2" and goku_attack.combo_step == 1, "Goku enlaza el segundo puño")
	goku_attack.set("_buffered", true)
	goku_attack.physics_update(goku.data.attack_duration)
	check(goku_sprite.animation == "kick" and goku_attack.combo_step == 2, "Goku enlaza la patada")
	naruto.state_machine.transition_to("Attack")
	check(naruto_sprite.animation == "punch_1", "Naruto inicia con el primer puño nuevo")
	naruto_attack.set("_buffered", true)
	naruto_attack.physics_update(naruto.data.attack_duration)
	check(naruto_sprite.animation == "punch_2" and naruto_attack.combo_step == 1, "Naruto enlaza el segundo puño")
	naruto_attack.set("_buffered", true)
	naruto_attack.physics_update(naruto.data.attack_duration)
	check(naruto_sprite.animation == "kick" and naruto_attack.combo_step == 2, "Naruto enlaza la patada")
	print("ATTACK_ANIMATIONS passed=%d failed=%d" % [passed, failures])
	quit(failures)
