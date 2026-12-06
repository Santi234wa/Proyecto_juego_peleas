class_name SpecialProjectile
extends Area2D

signal exploded()

const PROJECTILE_LAYER := 32
var owner_character: CharacterBase
var _has_hit := false

func configure_contact() -> void:
	monitoring = true
	monitorable = true
	collision_layer = 2 | PROJECTILE_LAYER
	collision_mask = 16 | PROJECTILE_LAYER

func clash_with(area: Area2D) -> bool:
	var other := area as SpecialProjectile
	if not other or other._has_hit or not owner_character or not other.owner_character:
		return false
	if owner_character == other.owner_character or is_queued_for_deletion() or other.is_queued_for_deletion():
		return false
	_has_hit = true
	other._has_hit = true
	var impact := preload("res://scripts/effects/ki_impact.gd")
	global_position = global_position.lerp(other.global_position, 0.5)
	impact.spawn(self, impact.Style.BEAM, 1.0)
	AudioManager.play_sfx("res://assets/audio/combat/clash.wav", -3.0)
	exploded.emit()
	other.exploded.emit()
	other.queue_free()
	queue_free()
	return true
