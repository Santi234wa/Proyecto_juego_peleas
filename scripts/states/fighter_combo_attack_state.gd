## Combo básico de golpes enlazables. Reutiliza los tiempos y el daño de AttackState.
extends AttackState

@export var base_animations: Array[String] = ["attack"]

var combo_step: int = 0
var _buffered: bool = false

func enter() -> void:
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
		if character.data and character.data.id == "goku" and sprite.sprite_frames.has_animation("ssj_attack"):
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
	character.velocity.x = 0.0
	_elapsed += delta
	if _elapsed > 0.10 and InputManager.is_action_just_pressed(character.player_id, "attack"):
		_buffered = true
	if _elapsed >= _active_start and _elapsed < _active_end:
		if not _hitbox_was_active:
			_hitbox_was_active = true
			if _hitbox:
				var base_damage: float = character.data.damage_basic if character.data else 8.0
				_hitbox.activate(character.get_effective_damage(base_damage))
		elif _hitbox:
			_hitbox.check_overlaps()
	elif _elapsed >= _active_end and _hitbox_was_active:
		_hitbox_was_active = false
		if _hitbox:
			_hitbox.deactivate()
	if _elapsed >= _total_duration:
		if _buffered and base_animations.size() > 1:
			combo_step = (combo_step + 1) % base_animations.size()
			enter()
		else:
			combo_step = (combo_step + 1) % base_animations.size()
			state_machine.transition_to("Idle")

func exit() -> void:
	if _hitbox:
		_hitbox.deactivate()
	_hitbox_was_active = false
	_buffered = false
