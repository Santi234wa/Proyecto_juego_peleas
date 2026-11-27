extends CanvasLayer
## Training-only observer and controller. Never changes attack or damage values.
const MODES := ["QUIETO", "GUARDIA", "COMBATE IA", "JUGADOR 2"]
var dummy_mode := 0
var expanded := true
var hits := 0
var chain_damage := 0.0
var best_hits := 0
var best_damage := 0.0
var last_damage := 0.0
var blocked_hits := 0
var perfect_guards := 0
var chain_time := 0.0
var history: Array[String] = []
var goals := [false,false,false,false,false]
var p1: CharacterBase
var p2: CharacterBase
var panel: Control

func _ready() -> void:
	name = "TrainingLab"
	layer = 110
	p1 = get_parent().player1
	p2 = get_parent().player2
	p2.damage_received.connect(_on_hit)
	p1.transformation_started.connect(func(_name: String): goals[1]=true)
	p1.perfect_guard_performed.connect(func(_attacker: Node):
		perfect_guards+=1
		goals[4]=true)
	p1.damage_received.connect(func(_amount: float,_attacker: Node,blocked: bool):
		if blocked and p1.data.transform_name.is_empty(): goals[1]=true)
	InputManager.set_player_ai(1,false)
	panel = preload("res://scripts/ui/training_lab_panel.gd").new()
	panel.lab = self
	add_child(panel)
	get_viewport().size_changed.connect(_layout)
	_layout()
	set_dummy_mode(int(get_tree().get_meta("ecos_training_mode",0)))

func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var factor := minf(view.x/1152.0,view.y/648.0)
	panel.scale = Vector2.ONE*factor
	panel.position = Vector2((view.x-1152*factor)/2,view.y-648*factor)

func set_dummy_mode(value: int) -> void:
	dummy_mode = posmod(value,MODES.size())
	get_tree().set_meta("ecos_training_mode",dummy_mode)
	# Clear virtual inputs before changing between AI, scripted dummy and human.
	InputManager.set_player_ai(2,false)
	if dummy_mode != 3:
		InputManager.set_player_ai(2,true)
		if dummy_mode != 2:
			var ai := p2.get_node_or_null("EnemyAI")
			if ai:
				ai.set("enabled",false)
				ai.set_physics_process(false)
			InputManager.set_ai_horizontal_axis(2,0)
			InputManager.set_ai_action_held(2,"block",dummy_mode==1)
	panel.queue_redraw()

func _input(event: InputEvent) -> void:
	if get_tree().paused: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F2:
				set_dummy_mode(dummy_mode+1)
				get_viewport().set_input_as_handled()
				return
			KEY_F3:
				# Reload the real arena so projectiles, captures and ultimates also reset.
				Engine.time_scale=1.0
				GameData.reset_match()
				get_tree().reload_current_scene.call_deferred()
				get_viewport().set_input_as_handled()
				return
			KEY_F4:
				expanded=not expanded
				get_viewport().set_input_as_handled()
				return
			KEY_F5:
				clear_stats()
				get_viewport().set_input_as_handled()
				return
	if event.is_echo(): return
	for action in InputManager.ACTIONS[1]:
		if event.is_action_pressed(InputManager.ACTIONS[1][action]):
			history.push_front({"left":"←","right":"→","jump":"SALTO","attack":"GOLPE","special":"ESPECIAL","block":"GUARDIA","transform":"FORMA","ultimate":"ULTI"}.get(action,action))
			if history.size()>6: history.pop_back()

func _process(delta: float) -> void:
	chain_time=maxf(0,chain_time-delta)
	if p1.state_machine.current_state.name=="Ultimate": goals[2]=true
	if p1.state_machine.current_state.name=="Special": goals[3]=true
	panel.queue_redraw()

func _on_hit(amount: float, attacker: Node, blocked: bool) -> void:
	if amount<=0 or not is_instance_valid(attacker) or attacker.get("player_id")!=1: return
	last_damage=amount
	if blocked:
		blocked_hits+=1
		return
	if chain_time<=0:
		hits=0
		chain_damage=0
	hits+=1
	chain_damage+=amount
	chain_time=0.9
	best_hits=maxi(best_hits,hits)
	best_damage=maxf(best_damage,chain_damage)
	if hits>=3: goals[0]=true

func clear_stats() -> void:
	hits=0
	chain_damage=0
	best_hits=0
	best_damage=0
	last_damage=0
	blocked_hits=0
	perfect_guards=0
	chain_time=0
	history.clear()
	goals=[false,false,false,false,false]

func _exit_tree() -> void:
	InputManager.set_player_ai(2,false)
