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
				_ring_world(character.global_position, 2.5, 0.18)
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
				_ring_world(character.global_position, 3.0, 0.25)
				_next(Phase.CHARGE)
		Phase.CHARGE:
			if elapsed >= 0.48:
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
	_rival.process_mode = Node.PROCESS_MODE_DISABLED
	character.invulnerable = true
	character.z_index = 100
	var dim := _make_dim()
	dim.color = Color(0.02, 0.05, 0.12, 0.32)
	character.play_animation("punch_2")
	_ring_world(_rival.global_position, 3.0, 0.2)
	_shake_camera(4.0, 0.16)
	_next(Phase.STRIKE)

func _draw_beam() -> void:
	var sound := character.get_node_or_null("SFX/KiShoot") as AudioStreamPlayer2D
	if sound and sound.stream:
		sound.play()
	var origin: Vector2 = character.global_position + Vector2(_dir * 80, -12)
	for width in [62.0, 34.0, 12.0]:
		var line := Line2D.new()
		line.width = width
		line.default_color = beam_color if width > 40 else beam_core_color
		line.points = PackedVector2Array([origin, origin + Vector2(_dir * 1500, 0)])
		line.z_index = 101
		character.get_parent().add_child(line)
		_temp.append(line)
		_tween().tween_property(line, "width", width * 0.1, 0.65)
	_ring_world(_rival.global_position, 8.0, 0.5)
	_burst_at(_rival.global_position)
	_flash(0.16)
	_shake_camera(7.0, 0.35)

func _release() -> void:
	if captured and is_instance_valid(_rival):
		_rival.process_mode = rival_mode
		_rival.invulnerable = rival_invulnerable
	captured = false

func exit() -> void:
	_release()
	if is_instance_valid(_sprite):
		_sprite.visible = true
		_sprite.speed_scale = sprite_speed
	super.exit()

func _exit_tree() -> void:
	_release()
