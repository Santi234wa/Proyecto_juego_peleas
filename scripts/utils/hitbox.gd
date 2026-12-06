## hitbox.gd
## Área de ataque de un personaje.
## Se activa y desactiva usando set_deferred según los frames activos del ataque.
## Lleva registro de los objetivos golpeados para no pegar más de una vez por activación.
class_name Hitbox
extends Area2D

## Señal emitida al impactar a un hurtbox válido
signal hit_registered(hurtbox: Area2D, damage_amount: float)

## Personaje dueño de esta hitbox (para evitar autodaño y recompensar energía)
@export var owner_character: CharacterBase = null

## Daño que inflige este golpe (se actualiza en activate)
const PUNISH_KI := 4.0

var _is_kick := false
var damage: float = 0.0

## Vector de empuje (knockback) aplicado a la víctima
var knockback_vector: Vector2 = Vector2.ZERO

## Registro de hurtboxes ya golpeados durante este swing
var _hit_targets: Array[Area2D] = []

func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 2
	collision_mask = 16
	
	if not owner_character and get_parent() is CharacterBase:
		owner_character = get_parent() as CharacterBase

	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)

## Activa el hitbox con el daño correspondiente y reinicia las víctimas registradas
func activate(damage_amount: float, is_kick := false) -> void:
	_is_kick = is_kick
	damage = damage_amount
	_hit_targets.clear()
	monitoring = true
	# Si ya hay un hurtbox solapado en el momento exacto de golpear, conectarlo de inmediato
	check_overlaps()

## Desactiva el hitbox de forma segura
func deactivate() -> void:
	monitoring = false
	_hit_targets.clear()
	knockback_vector = Vector2.ZERO

## Comprueba manualmente hurtboxes ya solapados
func made_contact() -> bool:
	return not _hit_targets.is_empty()

func check_overlaps() -> void:
	if not monitoring:
		return
	for area in get_overlapping_areas():
		_on_area_entered(area)

func _on_area_entered(area: Area2D) -> void:
	if not monitoring or not area.is_in_group("hurtbox"):
		return

	if owner_character and area.get("owner_character") == owner_character:
		return

	if area in _hit_targets:
		return

	_hit_targets.append(area)
	var defender=area.get("owner_character")
	if defender is CharacterBase and defender.try_perfect_guard(owner_character):
		return
	if defender is CharacterBase and owner_character and not defender.invulnerable and defender.current_health > 0:
		var sound := "guard" if defender.is_blocked else ("kick" if _is_kick else "punch")
		AudioManager.play_sfx("res://assets/audio/combat/%s.wav" % sound, -5.0)
		var spark := preload("res://scripts/effects/melee_contact.gd").new()
		spark.blocked = defender.is_blocked
		spark.kick = _is_kick
		spark.top_level = true
		defender.add_child(spark)
		var toward_attacker := signf(owner_character.global_position.x - defender.global_position.x)
		var shape := area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var center: Vector2 = shape.global_position if shape else area.global_position
		spark.global_position = center + Vector2(12 * toward_attacker, 0)
		spark.scale.x = -toward_attacker if toward_attacker != 0 else 1.0
	var punish := false
	if defender is CharacterBase and owner_character and owner_character.state_machine and owner_character.state_machine.current_state is AttackState:
		var recovery := defender.state_machine.current_state as AttackState if defender.state_machine else null
		if recovery and recovery.whiff_recovery and not defender.invulnerable and not defender.is_blocked and defender.current_health > 0:
			punish = true
			recovery.whiff_recovery = false
	emit_signal("hit_registered", area, damage)

	if area.has_method("receive_hit"):
		area.receive_hit(damage, self)
		if knockback_vector != Vector2.ZERO and area.get("owner_character") and area.owner_character.has_method("apply_knockback"):
			area.owner_character.apply_knockback(knockback_vector)

	# ── Recompensa de energía (Ki/Chakra) al atacante ──────────────────────
	# Si está transformado, gana solo una fracción del Ki (ki_gain_hit_mult_transformed).
	# Si está normal, gana el 100% de energy_on_hit_dealt.
	if owner_character and owner_character.data:
		var base_gain: float = owner_character.data.energy_on_hit_dealt
		if owner_character.is_transformed:
			var mult: float = owner_character.data.ki_gain_hit_mult_transformed
			owner_character.gain_energy(base_gain * mult + (PUNISH_KI if punish else 0.0))
		else:
			owner_character.gain_energy(base_gain + (PUNISH_KI if punish else 0.0))

	if punish:
		var fx := preload("res://scripts/effects/perfect_guard_fx.gd").new()
		fx.fighter = owner_character
		fx.caption = "¡CASTIGO!"
		fx.accent = Color("ffd23f")
		owner_character.add_child(fx)
