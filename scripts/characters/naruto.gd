## naruto.gd
## Personaje Naruto Uzumaki. Extiende CharacterBase y configura su FSM.
## Los stats y datos residen en resources/characters/naruto.tres (CharacterData).
class_name Naruto
extends CharacterBase

const NarutoSpecialStateRef = preload("res://scripts/states/naruto_special_state.gd")
const EcosNarutoTransformingStateRef = preload("res://scripts/states/ecos_naruto_transforming_state.gd")

func _ready() -> void:
	# CombatStage assigns the player before adding this fighter to the tree.
	super._ready()

func _setup_state_machine() -> void:
	if not state_machine:
		push_error("Naruto: No se encontró el nodo 'StateMachine'. Revisar naruto.tscn.")
		return

	# Estado de Transformación Modo Sabio (con aro de chakra natural ECOS)
	if not state_machine.has_node("Transforming"):
		var trans_node := EcosNarutoTransformingStateRef.new()
		trans_node.name = "Transforming"
		state_machine.add_child(trans_node)
	elif not (state_machine.get_node("Transforming") is EcosNarutoTransformingStateRef):
		var old_t = state_machine.get_node("Transforming")
		old_t.name = "OldTransforming"
		old_t.queue_free()
		var trans_node := EcosNarutoTransformingStateRef.new()
		trans_node.name = "Transforming"
		state_machine.add_child(trans_node)

	# Estado de Ataque Especial: Fūton: Rasenshuriken
	if not state_machine.has_node("Special"):
		var sp_node := NarutoSpecialStateRef.new()
		sp_node.name = "Special"
		state_machine.add_child(sp_node)
	elif not (state_machine.get_node("Special") is NarutoSpecialStateRef):
		var old_sp = state_machine.get_node("Special")
		old_sp.name = "OldSpecial"
		old_sp.queue_free()
		var sp_node := NarutoSpecialStateRef.new()
		sp_node.name = "Special"
		state_machine.add_child(sp_node)

	if not state_machine.has_node("Ultimate"):
		var ult_node := preload("res://scripts/states/naruto_ultimate_state.gd").new()
		ult_node.name = "Ultimate"
		state_machine.add_child(ult_node)

	state_machine.init(self, "Idle")

	if not state_machine.state_changed.is_connected(_on_state_changed):
		state_machine.state_changed.connect(_on_state_changed)

func _physics_process(delta: float) -> void:
	# Disparo de Rasenshuriken desde estados libres (Idle/Walk)
	if state_machine and state_machine.current_state:
		var s_name: String = state_machine.current_state.name
		if s_name in ["Idle", "Walk"]:
			if InputManager.is_action_just_pressed(player_id, "special"):
				var cost: float = data.energy_cost_special if data else 20.0
				if current_energy >= cost:
					state_machine.transition_to("Special")
					return

	super._physics_process(delta)

func _on_state_changed(previous: String, next: String) -> void:
	print("[Naruto P%d] %s → %s" % [player_id, previous, next])
