## walk_state.gd
## El personaje camina horizontalmente en el suelo.
## Transiciones: Idle, Jump, Attack, Blocking.
class_name WalkState
extends CharacterState

const GRAVITY: float = 980.0

func enter() -> void:
	var run_animation := "ssj_run" if character.is_transformed else "run"
	var sprite: AnimatedSprite2D = character.get_node_or_null("AnimatedSprite2D")
	character.play_animation(run_animation if sprite and sprite.sprite_frames.has_animation(run_animation) else "walk")

func physics_update(delta: float) -> void:
	# Gravedad
	if not character.is_on_floor():
		character.velocity.y += GRAVITY * delta
	else:
		character.velocity.y = 0.0

	# ── Prioridad de transiciones ─────────────────────────────────────────

	# 0. Ultimate (ataque definitivo con Ki lleno)
	if InputManager.is_action_just_pressed(character.player_id, "ultimate"):
		if character.has_method("can_ultimate") and character.can_ultimate():
			state_machine.transition_to("Ultimate")
			return

	# 1. Transformación
	if InputManager.is_action_just_pressed(character.player_id, "transform"):
		if character.can_transform():
			state_machine.transition_to("Transforming")
			return

	# 1.5. Ataque Especial
	if InputManager.is_action_just_pressed(character.player_id, "special"):
		if state_machine.has_node("Special"):
			var cost: float = character.data.energy_cost_special if character.data else 20.0
			if character.current_energy >= cost:
				state_machine.transition_to("Special")
				return

	# 2. Bloqueo
	if InputManager.is_action_held(character.player_id, "block"):
		state_machine.transition_to("Blocking")
		return

	# Resolver el golpe antes de salir a Idle al soltar la flecha.
	# De otro modo se pierde el just_pressed de K en ese mismo frame.
	if InputManager.is_action_just_pressed(character.player_id, "attack"):
		state_machine.transition_to("Attack")
		return

	# 3. Movimiento horizontal
	var h: float = InputManager.get_horizontal_axis(character.player_id)
	if h == 0.0:
		state_machine.transition_to("Idle")
		return

	character.velocity.x = h * character.get_effective_speed()
	character.set_facing(h > 0.0)

	# 4. Salto
	if character.is_on_floor() and InputManager.is_action_just_pressed(character.player_id, "jump"):
		state_machine.transition_to("Jump")
		return

	# 5. Ataque
	if InputManager.is_action_just_pressed(character.player_id, "attack"):
		state_machine.transition_to("Attack")
		return
