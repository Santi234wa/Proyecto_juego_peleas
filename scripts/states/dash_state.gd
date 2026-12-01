## Desplazamiento terrestre corto. Conserva las colisiones y puede recibir daño.
extends CharacterState

const DURATION := 0.16
const COOLDOWN := 0.38
var _elapsed := 0.0
var _direction := 1.0
var _speed := 520.0
var _sprite: AnimatedSprite2D
var _previous_speed := 1.0

func enter() -> void:
	_elapsed = 0.0
	_direction = character.dash_direction
	_speed = clampf(character.get_effective_speed() * 2.6, 440.0, 640.0)
	var rival = character.get_opponent()
	if is_instance_valid(rival):
		character.set_facing(rival.global_position.x >= character.global_position.x)
	var run_animation := "ssj_run" if character.is_transformed else "run"
	character.play_animation(run_animation if character._animated_sprite and character._animated_sprite.sprite_frames.has_animation(run_animation) else "walk")
	_sprite = character.get_node_or_null("AnimatedSprite2D")
	if _sprite:
		_previous_speed = _sprite.speed_scale
		_sprite.speed_scale = 1.6
	character.velocity.x = _direction * _speed

func physics_update(delta: float) -> void:
	_elapsed += delta
	character.velocity.x = _direction * _speed
	if not character.is_on_floor():
		character.velocity.y += 980.0 * delta
	else:
		character.velocity.y = 0.0
	if _elapsed >= DURATION:
		var moving: bool = InputManager.get_horizontal_axis(character.player_id) != 0.0
		state_machine.transition_to("Walk" if moving else "Idle")

func exit() -> void:
	character.velocity.x = 0.0
	character.dash_cooldown = COOLDOWN
	if is_instance_valid(_sprite):
		_sprite.speed_scale = _previous_speed
