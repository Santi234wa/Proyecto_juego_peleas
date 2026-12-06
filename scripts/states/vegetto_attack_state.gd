## vegetto_attack_state.gd
## Combo básico: puño → puño → patada. La patada completa su recuperación.
class_name VegettoAttackState
extends AttackState

const COMBO_RESET_DELAY: float = 0.40

var combo_step: int = 1
var _last_attack_time: float = -999.0
var _buffered_next_attack: bool = false
var _step_duration: float = 0.34
var _step_active_start: float = 0.08
var _step_active_end: float = 0.22
var _step_damage: float = 11.0
var _step_knockback: Vector2 = Vector2(28.0, 0.0)
var _step_lunge: float = 50.0
var _step_anim: String = "punch_1"

func enter() -> void:
	whiff_recovery = false
	_elapsed = 0.0
	_hitbox_was_active = false
	_buffered_next_attack = false

	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_attack_time > COMBO_RESET_DELAY:
		combo_step = 1

	_setup_combo_step(combo_step)

	_hitbox = character.get_node_or_null("Hitbox") as Hitbox
	if _hitbox:
		_hitbox.deactivate()

	character.velocity.x = 0.0

	if character.has_method("play_animation"):
		character.play_animation(_step_anim)

func _setup_combo_step(step: int) -> void:
	var base_dmg: float = character.data.damage_basic if character.data else 11.0

	match step:
		1:
			_step_anim = "punch_1"
			_step_duration = 0.30
			_step_active_start = 0.06
			_step_active_end = 0.18
			_step_damage = base_dmg
			_step_knockback = Vector2(28.0, 0.0)
			_step_lunge = 60.0
		2:
			_step_anim = "punch_2"
			_step_duration = 0.30
			_step_active_start = 0.06
			_step_active_end = 0.18
			_step_damage = base_dmg * 1.15
			_step_knockback = Vector2(36.0, 0.0)
			_step_lunge = 80.0
		3:
			_step_anim = "kick"
			_step_duration = 0.34
			_step_active_start = 0.07
			_step_active_end = 0.22
			_step_damage = base_dmg * 1.35
			_step_knockback = Vector2(140.0, -30.0)
			_step_lunge = 90.0

func physics_update(delta: float) -> void:
	if not character.is_on_floor():
		character.velocity.y += GRAVITY * delta
	else:
		character.velocity.y = 0.0

	_elapsed += delta

	# Pequeño avance ofensivo durante el inicio del golpe
	var dir_x: float = 1.0 if character.is_facing_right else -1.0
	if _elapsed < _step_active_start:
		character.velocity.x = dir_x * _step_lunge
	else:
		character.velocity.x = 0.0

	# Buffer de ataque
	if _elapsed > 0.035 and InputManager.is_action_just_pressed(character.player_id, "attack"):
		_buffered_next_attack = true

	# Gestión de frames activos de la Hitbox
	if _elapsed >= _step_active_start and _elapsed < _step_active_end:
		if not _hitbox_was_active:
			_hitbox_was_active = true
			if _hitbox:
				var eff_dmg: float = character.get_effective_damage(_step_damage)
				_hitbox.knockback_vector = Vector2(_step_knockback.x * dir_x, _step_knockback.y)
				_hitbox.activate(eff_dmg, _step_anim == "kick")
		elif _hitbox:
			_hitbox.check_overlaps()
	elif _elapsed >= _step_active_end and _hitbox_was_active:
		_hitbox_was_active = false
		if _hitbox:
			whiff_recovery = not _hitbox.made_contact()
			_hitbox.deactivate()

	# Fin del paso de ataque
	if (_buffered_next_attack and combo_step < 3 and _elapsed >= _step_active_end + 0.04) or _elapsed >= _step_duration:
		_last_attack_time = Time.get_ticks_msec() / 1000.0
		if _buffered_next_attack and combo_step < 3:
			_advance_combo()
			enter()
			return

		_advance_combo()
		state_machine.transition_to("Idle")
		return

func _advance_combo() -> void:
	combo_step += 1
	if combo_step > 3:
		combo_step = 1

func exit() -> void:
	if _elapsed < _step_active_end:
		combo_step = 1
	if _hitbox:
		_hitbox.deactivate()
	_hitbox_was_active = false
	_buffered_next_attack = false
