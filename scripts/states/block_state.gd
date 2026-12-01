## block_state.gd
## Estado de guardia/bloqueo del personaje.
## Reduce el daño recibido al 50% y deshabilita ataques y movimiento.
## Transiciones: Idle (al soltar la tecla de bloqueo).
class_name BlockState
extends CharacterState

const GRAVITY: float = 980.0
var shield: Node2D
var guard_sprite: AnimatedSprite2D

func enter() -> void:
	character.is_blocked = true
	character.begin_guard()
	character.velocity.x = 0.0
	guard_sprite = character.get_node_or_null("AnimatedSprite2D")
	# Always leave locomotion, even when this fighter has no dedicated block pose.
	character.play_animation("idle")
	character.play_animation("block")
	if guard_sprite:
		guard_sprite.speed_scale = 1.0
		guard_sprite.set_frame_and_progress(0,0)
		guard_sprite.pause()
	shield = preload("res://scripts/effects/guard_shield.gd").new()
	shield.fighter = character
	character.add_child(shield)

func physics_update(delta: float) -> void:
	# Gravedad si cae en el aire
	if not character.is_on_floor():
		character.velocity.y += GRAVITY * delta
	else:
		character.velocity.y = 0.0

	character.velocity.x = 0.0

	# A successful precision guard can be cancelled directly into a basic attack.
	if character.guard_counter_remaining>0 and InputManager.is_action_just_pressed(character.player_id,"attack"):
		state_machine.transition_to("Attack")
		return

	# REGLA: No se puede atacar ni desplazarse mientras bloquea.
	# Si el jugador suelta el botón de bloqueo, regresa a Idle
	if not InputManager.is_action_held(character.player_id, "block"):
		state_machine.transition_to("Idle")
		return

func exit() -> void:
	character.is_blocked = false
	character.perfect_guard_remaining=0
	character.guard_counter_remaining=0
	if is_instance_valid(shield):
		shield.hide()
		shield.queue_free()
	shield = null

