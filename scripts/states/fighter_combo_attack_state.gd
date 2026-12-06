## Combo básico de golpes enlazables. Reutiliza los tiempos y el daño de AttackState.
extends AttackState

@export var base_animations: Array[String] = ["attack"]

var combo_step: int = 0
var _buffered: bool = false
var _last_attack_time: float = -999.0

func enter() -> void:
	whiff_recovery = false
	if Time.get_ticks_msec() / 1000.0 - _last_attack_time > 0.40:
		combo_step = 0
	_elapsed = 0.0
	_hitbox_was_active = false
	_buffered = false
	if character.data:
		_total_duration = character.data.attack_duration
		_active_start = character.data.attack_active_start
		_active_end = character.data.attack_active_end
	_hitbox = character.get_node_or_null("Hitbox") as Hitbox
	if _hitbox:
		_hitbox.deactivate()
	character.velocity.x = 0.0
	_play_combo_animation()

func _play_combo_animation() -> void:
	var sprite := character.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if not sprite or not sprite.sprite_frames:
		return
	var animation_name := base_animations[combo_step % base_animations.size()]
	if character.is_transformed:
		if character.data and character.data.id in ["goku", "goku_echo"]:
			var transformed_animation := "ssj_" + animation_name
			if sprite.sprite_frames.has_animation(transformed_animation):
				animation_name = transformed_animation
			elif sprite.sprite_frames.has_animation("ssj_attack"):
				animation_name = "ssj_attack"
		elif character.data and character.data.id == "naruto" and sprite.sprite_frames.has_animation("transformed_attack"):
			animation_name = "transformed_attack"
	var frames := sprite.sprite_frames
	if not frames.has_animation(animation_name):
		animation_name = "attack"
	var frame_units := 0.0
	for index in range(frames.get_frame_count(animation_name)):
		frame_units += frames.get_frame_duration(animation_name, index)
	var natural_duration := frame_units / frames.get_animation_speed(animation_name)
	var speed_scale := natural_duration / _total_duration if _total_duration > 0.0 else 1.0
	sprite.play(animation_name, speed_scale)

func physics_update(delta: float) -> void:
	if not character.is_on_floor():
		character.velocity.y += GRAVITY * delta
	else:
		character.velocity.y = 0.0
	var facing_dir := 1.0 if character.is_facing_right else -1.0
	character.velocity.x = facing_dir * 72.0 if _elapsed < _active_start else 0.0
	_elapsed += delta
	if _elapsed > 0.035 and InputManager.is_action_just_pressed(character.player_id, "attack"):
		_buffered = true
	if _elapsed >= _active_start and _elapsed < _active_end:
		if not _hitbox_was_active:
			_hitbox_was_active = true
			if _hitbox:
				var base_damage: float = character.data.damage_basic if character.data else 8.0
				var step_index := combo_step % 3
				var push_values := [28.0, 36.0, 185.0]
				var push_y := -42.0 if step_index == 2 else 0.0
				_hitbox.knockback_vector = Vector2(facing_dir * push_values[step_index], push_y)
				_hitbox.activate(character.get_effective_damage(base_damage), base_animations[combo_step] == "kick")
		elif _hitbox:
			_hitbox.check_overlaps()
	elif _elapsed >= _active_end and _hitbox_was_active:
		_hitbox_was_active = false
		if _hitbox:
			whiff_recovery = not _hitbox.made_contact()
			_hitbox.deactivate()
	var can_chain := _buffered and combo_step < base_animations.size() - 1
	if can_chain and _elapsed >= _active_end + 0.04 or _elapsed >= _total_duration:
		_last_attack_time = Time.get_ticks_msec() / 1000.0
		if can_chain:
			combo_step = (combo_step + 1) % base_animations.size()
			enter()
		else:
			combo_step = (combo_step + 1) % base_animations.size()
			state_machine.transition_to("Idle")

func exit() -> void:
	if _elapsed < _active_end:
		combo_step = 0
		_last_attack_time = -999.0
	if _hitbox:
		_hitbox.deactivate()
	_hitbox_was_active = false
	_buffered = false
