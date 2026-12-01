## Contact-confirmed cinematic. Only the captured opponent is suspended;
## all temporary ownership is restored on interruption or scene removal.
extends UltimateState

enum Phase { START, RUSH, RECOVERY, STRIKE, VANISH, CHARGE, BEAM }
var phase := Phase.START
var elapsed := 0.0
var captured := false
var rival_mode: int
var rival_invulnerable := false
var sprite_speed := 1.0
var started_transformed := false
var _charge_fx_timer := 0.0

func enter() -> void:
	_active = true
	_sprite = character.get_node("AnimatedSprite2D")
	_sprite_pos0 = _sprite.position
	_sprite_scale0 = _sprite.scale
	sprite_speed = _sprite.speed_scale
	_z0 = character.z_index
	_cam = get_viewport().get_camera_2d()
	if _cam:
		_cam_zoom0 = _cam.zoom
	if not character.begin_ultimate():
		state_machine.transition_to("Idle")
		return
	started_transformed = character.is_transformed
	character.invulnerable = false
	_dir = 1.0 if character.is_facing_right else -1.0
	_rival = _get_rival()
	captured = false
	phase = Phase.START
	elapsed = 0.0
	_charge_fx_timer = 0.0
	character.velocity = Vector2.ZERO
	character.play_animation("punch_1")
	ultimate_name = "Kamehameha instantáneo"
	beam_color = Color("24bfff")
	beam_core_color = Color("eaffff")

func physics_update(delta: float) -> void:
	elapsed += delta
	character.velocity.x = 0.0
	if captured or character.is_on_floor():
		character.velocity.y = 0.0
	else:
		character.velocity.y += 980.0 * delta
	if captured and (not is_instance_valid(_rival) or _rival.current_health <= 0.0):
		state_machine.transition_to("Idle")
		return
	match phase:
		Phase.START:
			if elapsed >= 0.12:
				_next(Phase.RUSH)
		Phase.RUSH:
			character.velocity.x = _dir * 470.0
			if _contact():
				_confirm()
			elif elapsed >= 0.20:
				_next(Phase.RECOVERY)
		Phase.RECOVERY:
			if elapsed >= 0.38:
				state_machine.transition_to("Idle")
		Phase.STRIKE:
			if elapsed >= 0.22:
				_ring_world(character.global_position, 3.0, 0.20)
				_spawn_electric_arcs(character.global_position, 44.0, Color("66e0ff"), 5)
				_sprite.visible = false
				_next(Phase.VANISH)
		Phase.VANISH:
			if elapsed >= 0.10:
				# Swept body motion respects walls; never assign an unchecked position.
				var destination: Vector2 = _rival.global_position - Vector2(_dir * 112.0, 0)
				character.move_and_collide(Vector2(destination.x - character.global_position.x, 0))
				_sprite.visible = true
				character.play_animation("kamehameha")
				_sprite.speed_scale = 0.65
				_ring_world(character.global_position, 3.5, 0.28)
				_spawn_electric_arcs(character.global_position, 48.0, Color("80f0ff"), 6)
				_orb = _make_circle(11.0, Color(beam_color, 0.45))
				var orb_core := _make_circle(5.5, beam_core_color)
				_orb.add_child(orb_core)
				_orb.global_position = character.global_position + Vector2(_dir * 12.0, -4.0)
				_orb.z_as_relative = false
				_orb.z_index = 102
				character.get_parent().add_child(_orb)
				_temp.append(_orb)
				_tween().tween_property(_orb, "scale", Vector2(2.1, 2.1), 0.46).set_trans(Tween.TRANS_QUAD)
				_next(Phase.CHARGE)
		Phase.CHARGE:
			_charge_fx_timer += delta
			if _charge_fx_timer >= 0.08:
				_charge_fx_timer = 0.0
				var charge_pt: Vector2 = character.global_position + Vector2(_dir * 18.0, -10.0)
				_spawn_converge(charge_pt)
				_spawn_electric_arcs(charge_pt, 32.0, beam_core_color, 2)
			if elapsed >= 0.48:
				if is_instance_valid(_orb):
					_orb.queue_free()
				_sprite.speed_scale = 1.0
				_sprite.set_frame_and_progress(mini(5, _sprite.sprite_frames.get_frame_count(_sprite.animation) - 1), 0.0)
				_sprite.pause()
				_draw_beam()
				_next(Phase.BEAM)
		Phase.BEAM:
			if elapsed >= 0.65:
				_release()
				var energy_before: float = _rival.current_energy
				_rival.take_damage(32.0, character)
				# One energy reward for the opener, not one per cinematic impact.
				_rival.current_energy = energy_before
				_rival.energy_changed.emit(energy_before, _rival.data.max_energy)
				_rival.apply_knockback(Vector2(_dir * 500.0, -150.0))
				_dramatic_ko_check(_rival)
				if started_transformed and not character._is_training_mode():
					character.current_energy = character.data.energy_cost_transform
					character.energy_changed.emit(character.current_energy, character.data.max_energy)
				state_machine.transition_to("Idle")

func _next(value: Phase) -> void:
	phase = value
	elapsed = 0.0

func _contact() -> bool:
	if not is_instance_valid(_rival) or _rival.current_health <= 0.0 or _rival.invulnerable:
		return false
	var ray := PhysicsRayQueryParameters2D.create(character.global_position, _rival.global_position, 1)
	ray.exclude = [character.get_rid(), _rival.get_rid()]
	if not character.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(90, 66)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0, character.global_position + Vector2(_dir * 64, 0))
	query.collision_mask = 16 # Existing fighter hurtboxes.
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in character.get_world_2d().direct_space_state.intersect_shape(query):
		if _rival.is_ancestor_of(hit.collider):
			return true
	return false

func _confirm() -> void:
	character.velocity = Vector2.ZERO
	var blocked: bool = _rival.is_blocked
	_rival.take_damage(8.0, character)
	if blocked or _rival.current_health <= 0.0:
		_next(Phase.RECOVERY)
		return
	rival_mode = _rival.process_mode
	rival_invulnerable = _rival.invulnerable
	captured = true
	_rival.velocity = Vector2.ZERO
	_rival.invulnerable = true
	if _rival.has_method("reset_hit_flash"):
		_rival.reset_hit_flash()
	_rival.process_mode = Node.PROCESS_MODE_DISABLED
	character.invulnerable = true
	character.z_index = 100
	var dim := _make_dim()
	dim.color = Color(0.02, 0.05, 0.12, 0.38)
	character.play_animation("punch_2")
	_ring_world(_rival.global_position, 3.8, 0.24)
	_shake_camera(5.5, 0.20)
	_on_confirmed_cutin()
	_next(Phase.STRIKE)

func _on_confirmed_cutin() -> void:
	var accent := Color("ffd23f") if started_transformed else Color("24bfff")
	var label := "SUPER KAMEHAMEHA INSTANTÁNEO" if started_transformed else "KAMEHAMEHA INSTANTÁNEO"
	_play_manga_cutin("res://assets/ui/ultimates/cutin_goku.jpg", label, accent, 0.48, 1.24)

func _draw_beam() -> void:
	var sound := character.get_node_or_null("SFX/KiShoot") as AudioStreamPlayer2D
	if sound and sound.stream:
		sound.play()
	var origin: Vector2 = character.global_position + Vector2(_dir * 80, -12)
	var outer_col := Color("ffd23f") if started_transformed else beam_color
	for width in [84.0, 52.0, 20.0]:
		var line := Line2D.new()
		line.width = width
		line.default_color = Color(outer_col, 0.45) if width > 70.0 else (outer_col if width > 35.0 else beam_core_color)
		line.points = PackedVector2Array([origin, origin + Vector2(_dir * 1500, 0)])
		line.z_index = 101
		character.get_parent().add_child(line)
		_temp.append(line)
		_tween().tween_property(line, "width", width * 0.12, 0.65)
	_ring_world(origin + Vector2(_dir * 24, 0), 4.5, 0.35)
	_ring_world(_rival.global_position, 8.5, 0.5)
	_spawn_electric_arcs(_rival.global_position, 56.0, beam_core_color, 6)
	_burst_at(_rival.global_position)
	_manga_impact_frame(0.11, outer_col)
	_shake_camera(8.5, 0.40)

func _release() -> void:
	if captured and is_instance_valid(_rival):
		_rival.process_mode = rival_mode
		_rival.invulnerable = rival_invulnerable
		if _rival.has_method("reset_hit_flash"):
			_rival.reset_hit_flash()
	captured = false

func exit() -> void:
	_release()
	if is_instance_valid(_sprite):
		_sprite.visible = true
		_sprite.speed_scale = sprite_speed
	super.exit()

func _exit_tree() -> void:
	_release()
	if _active:
		_cleanup()
