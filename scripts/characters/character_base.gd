## character_base.gd
## Clase base de TODOS los personajes jugables y enemigos.
## Patrón: Template Method.
class_name CharacterBase
extends CharacterBody2D

# ---------------------------------------------------------------------------
# Constantes de física
# ---------------------------------------------------------------------------
const GRAVITY: float = 980.0

# ---------------------------------------------------------------------------
# Señales (Patrón Observer)
# ---------------------------------------------------------------------------
signal health_changed(current: float, maximum: float)
## Observación de impactos aceptados, incluido entrenamiento con vida infinita.
signal damage_received(amount: float, attacker: Node, blocked: bool)
signal perfect_guard_performed(attacker: Node)
signal energy_changed(current: float, maximum: float)
signal character_died()
signal transformation_started(transform_name: String)
signal transformation_ended()

# ---------------------------------------------------------------------------
# Datos del personaje
# ---------------------------------------------------------------------------
@export var data: CharacterData = null
@export var player_id: int = 1
@export var is_ai: bool = false      ## Si es true, este personaje es gobernado por EnemyAI
@export var opponent: Node2D = null ## Referencia directa al rival de combate

# ---------------------------------------------------------------------------
# Estado en tiempo de ejecución
# ---------------------------------------------------------------------------
var current_health: float = 0.0
var current_energy: float = 0.0
var is_transformed: bool = false
var is_transforming: bool = false
var invulnerable: bool = false
var is_facing_right: bool = true
var is_blocked: bool = false
const PERFECT_GUARD_WINDOW := 0.14
const PERFECT_GUARD_COOLDOWN := 0.65
var perfect_guard_remaining := 0.0
var perfect_guard_cooldown := 0.0
var guard_counter_remaining := 0.0
var dash_direction: float = 1.0
var dash_cooldown: float = 0.0
var _dash_tap_direction: int = 0
var _dash_tap_remaining: float = 0.0
const DASH_TAP_WINDOW: float = 0.24

var _speed_mult: float = 1.0
var _damage_mult: float = 1.0
var _cooldown_timer: float = 0.0  # Temporizador de espera post-transformación
var _hit_flash_tween: Tween = null
var _hit_flash_base_mod: Color = Color(1.0, 1.0, 1.0, 1.0)
var _is_hit_flashing: bool = false

# ---------------------------------------------------------------------------
# Nodos hijos
# ---------------------------------------------------------------------------
@onready var body_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
var state_machine = null
var _animated_sprite: AnimatedSprite2D = null
var _aura_particles: Node = null

# ---------------------------------------------------------------------------
# Godot lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	# Bodies collide with the stage, but never act as platforms for each other.
	collision_layer = 32
	collision_mask = 1
	add_to_group("fighters")
	_apply_game_data_override()
	_find_child_nodes()
	# CombatStage asigna la dirección antes de _ready; el sprite aún no existía
	# en la referencia cacheada. Sin esto P2 mira al lado opuesto a su hitbox.
	set_facing(is_facing_right)
	_initialize_stats()
	_setup_state_machine()
	_check_and_setup_ai()

func _check_and_setup_ai() -> void:
	var gdata = get_node_or_null("/root/GameData")
	var should_be_ai: bool = is_ai
	if gdata and player_id == 2:
		if gdata.current_mode in [gdata.GameMode.VS_AI, gdata.GameMode.STORY]:
			should_be_ai = true

	if should_be_ai:
		_setup_ai()

func _setup_ai() -> void:
	is_ai = true
	if not has_node("EnemyAI"):
		var ai_script = load("res://scripts/ai/enemy_ai.gd")
		if ai_script:
			var ai_node = ai_script.new()
			ai_node.name = "EnemyAI"
			add_child(ai_node)

func _apply_game_data_override() -> void:
	var gdata = get_node_or_null("/root/GameData")
	if not gdata:
		return
	if player_id == 1 and gdata.get("player1_data"):
		data = gdata.player1_data
	elif player_id == 2 and gdata.get("player2_data"):
		data = gdata.player2_data
		if gdata.get("player1_data") and gdata.player1_data.id == gdata.player2_data.id and data:
			modulate = data.alt_tint

func _physics_process(delta: float) -> void:
	perfect_guard_remaining=maxf(0,perfect_guard_remaining-delta)
	perfect_guard_cooldown=maxf(0,perfect_guard_cooldown-delta)
	guard_counter_remaining=maxf(0,guard_counter_remaining-delta)
	_update_dash_input(delta)
	if state_machine:
		state_machine.physics_update(delta)
	var start_x := global_position.x
	move_and_slide()
	_resolve_body_contact(start_x)
	var training := _is_training_mode()
	if training:
		var training_max_energy: float = data.max_energy if data else 100.0
		if current_energy != training_max_energy:
			current_energy = training_max_energy
			emit_signal("energy_changed", current_energy, training_max_energy)

	# ── Drenaje dinámico de Ki mientras está transformado ───────────────
	if is_transformed and not training:
		if not invulnerable and not (state_machine and state_machine.current_state and state_machine.current_state.name == "Ultimate"):
			var drain: float = (data.ki_drain_per_second if data else 8.0) * delta
			current_energy = maxf(0.0, current_energy - drain)
			var max_e: float = data.max_energy if data else 100.0
			emit_signal("energy_changed", current_energy, max_e)

			# La transformación termina automáticamente cuando el Ki llega a 0
			if current_energy <= 0.0:
				end_transformation()

	# ── Cuenta regresiva de enfriamiento (Cooldown) ─────────────────────
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

## Horizontal contact only. A fighter can cross above the rival, never stand on them.
func _resolve_body_contact(start_x: float) -> void:
	var rival := get_opponent() as CharacterBase
	if not rival or not body_shape or not rival.body_shape:
		return
	if current_health <= 0 or rival.current_health <= 0:
		return
	# Choreographed ultimates own their positions until the sequence ends.
	for fighter: CharacterBase in [self, rival]:
		if fighter.state_machine and fighter.state_machine.current_state and fighter.state_machine.current_state.name == &"Ultimate":
			return
	var body := body_shape.global_transform * body_shape.shape.get_rect()
	var other := rival.body_shape.global_transform * rival.body_shape.shape.get_rect()
	if body.end.y <= other.position.y or other.end.y <= body.position.y:
		return
	var center := body.get_center().x
	var other_center := other.get_center().x
	var side := signf(center + start_x - global_position.x - other_center)
	if side == 0:
		side = -1.0 if player_id < rival.player_id else 1.0
	# Use the torso, so fists still reach at point-blank range.
	var spacing := minf(body.size.x * 0.4, 21.0) + minf(other.size.x * 0.4, 21.0)
	var penetration := spacing - (center - other_center) * side
	if penetration <= 0:
		return
	var before := global_position.x
	move_and_collide(Vector2(side * penetration, 0))
	var remaining := penetration - (global_position.x - before) * side
	if remaining > 0.05:
		rival.move_and_collide(Vector2(-side * remaining, 0))
	if velocity.x * side < 0:
		velocity.x = 0

func _process(delta: float) -> void:
	if state_machine:
		state_machine.process_update(delta)

func _get_input_manager() -> Node:
	return get_node_or_null("/root/InputManager")

func _ultimate_ki_cost() -> float:
	var gd := get_node_or_null("/root/GameData")
	return gd.ULTIMATE_KI_COST if gd else 70.0

func _update_dash_input(delta: float) -> void:
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	_dash_tap_remaining = maxf(0.0, _dash_tap_remaining - delta)
	if not state_machine or not state_machine.current_state:
		return
	if current_health <= 0.0 or not is_on_floor() or dash_cooldown > 0.0 or state_machine.current_state.name not in ["Idle", "Walk"]:
		_dash_tap_direction = 0
		_dash_tap_remaining = 0.0
		return
	var im := _get_input_manager()
	if not im:
		return
	var left: bool = im.is_action_just_pressed(player_id, "left")
	var right: bool = im.is_action_just_pressed(player_id, "right")
	if im.is_action_held(player_id, "left") and im.is_action_held(player_id, "right"):
		_dash_tap_direction = 0
		_dash_tap_remaining = 0.0
		return
	if left == right:
		return
	var direction := -1 if left else 1
	if _register_dash_tap(direction):
		dash_direction = float(direction)
		state_machine.transition_to("Dash")

func _register_dash_tap(direction: int) -> bool:
	if _dash_tap_direction == direction and _dash_tap_remaining > 0.0:
		_dash_tap_direction = 0
		_dash_tap_remaining = 0.0
		return true
	_dash_tap_direction = direction
	_dash_tap_remaining = DASH_TAP_WINDOW
	return false

func _unhandled_input(event: InputEvent) -> void:
	if state_machine:
		state_machine.handle_input(event)

# ---------------------------------------------------------------------------
# Inicialización interna
# ---------------------------------------------------------------------------

func _find_child_nodes() -> void:
	state_machine    = get_node_or_null("StateMachine")
	_animated_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_aura_particles  = get_node_or_null("AuraParticles")

	if not _animated_sprite:
		push_warning("%s: No tiene 'AnimatedSprite2D'." % name)

func _initialize_stats() -> void:
	if not data:
		push_warning("%s: CharacterData no asignada. Usando valores por defecto." % name)
		current_health = 100.0
		current_energy = 0.0
		return
	current_health = data.max_health
	current_energy = data.max_energy if _is_training_mode() else 0.0

func _setup_state_machine() -> void:
	if state_machine:
		if not state_machine.has_node("Ultimate"):
			var ult_node := UltimateState.new()
			ult_node.name = "Ultimate"
			state_machine.add_child(ult_node)

func get_opponent() -> Node2D:
	if opponent and is_instance_valid(opponent):
		return opponent
	for n in get_tree().get_nodes_in_group("fighters"):
		if n != self and n is Node2D:
			return n
	return null

## Aplica empuje físico al personaje
func apply_knockback(force: Vector2) -> void:
	if current_health <= 0.0:
		return
	if state_machine and state_machine.current_state and state_machine.current_state.name == "KO":
		return
	velocity = force

## Only a fresh block press opens the window; holding guard never rearms it.
func begin_guard() -> void:
	perfect_guard_remaining=0
	guard_counter_remaining=0
	var im := _get_input_manager()
	if perfect_guard_cooldown<=0 and im and im.is_action_just_pressed(player_id,"block"):
		perfect_guard_remaining=PERFECT_GUARD_WINDOW
		perfect_guard_cooldown=PERFECT_GUARD_COOLDOWN

## Called only by melee hitboxes, before damage, hit feedback and knockback.
func try_perfect_guard(attacker: Node) -> bool:
	if not is_blocked or perfect_guard_remaining<=0 or current_health<=0 or invulnerable:
		return false
	if not is_instance_valid(attacker) or attacker==self or not attacker is CharacterBase:
		return false
	if not state_machine or state_machine.current_state.name!="Blocking": return false
	if attacker.state_machine and attacker.state_machine.current_state.name=="Ultimate": return false
	var offset: float=attacker.global_position.x-global_position.x
	if absf(offset)>1 and (offset>0)!=is_facing_right: return false
	perfect_guard_remaining=0
	guard_counter_remaining=0.30
	velocity.x=0
	gain_energy(10.0)
	perfect_guard_performed.emit(attacker)
	var fx=preload("res://scripts/effects/perfect_guard_fx.gd").new()
	fx.fighter=self
	get_parent().add_child(fx)
	return true

# ---------------------------------------------------------------------------
# API pública de combate
# ---------------------------------------------------------------------------

## Aplica daño. Si está bloqueando, reduce al 50%.
func take_damage(amount: float, attacker: Node = null) -> void:
	if invulnerable or current_health <= 0:
		return

	var max_hp: float = data.max_health if data else 100.0
	var effective: float = amount * 0.5 if is_blocked else amount
	var health_before := current_health
	current_health = max_hp if _is_training_mode() else maxf(0.0, current_health - effective)
	_record_combat_hit_from(attacker, effective if _is_training_mode() else health_before - current_health)
	damage_received.emit(effective if _is_training_mode() else health_before-current_health, attacker, is_blocked)
	emit_signal("health_changed", current_health, max_hp)

	# Feedback visual de impacto (parpadeo rojo)
	_flash_hit()

	# REGLA: Si está transformado, recibir daño NO suma Ki.
	# Fuera de la transformación, suma energía normalmente.
	if not is_transformed:
		var gain: float = data.energy_on_hit_taken if data else 5.0
		gain_energy(gain)

	if current_health <= 0.0:
		emit_signal("character_died")
		if state_machine:
			state_machine.transition_to("KO")
	else:
		if not is_blocked and state_machine and state_machine.current_state and state_machine.current_state.name != "KO":
			if state_machine.current_state.name == "Hurt":
				# Cada golpe nuevo renueva el hitstun del combo.
				state_machine.current_state.enter()
			else:
				state_machine.transition_to("Hurt")

func _record_combat_hit_from(attacker: Node, applied_damage: float) -> void:
	if not attacker or not is_instance_valid(attacker) or applied_damage <= 0.0:
		return
	var attacker_id = attacker.get("player_id")
	if attacker_id == null:
		return
	var game_data := get_node_or_null("/root/GameData")
	if game_data and game_data.has_method("record_combat_hit"):
		game_data.record_combat_hit(int(attacker_id), applied_damage)

## Suma energía Ki/Chakra respetando el tope máximo y emite señal Observer
func gain_energy(amount: float) -> void:
	var max_e: float = data.max_energy if data else 100.0
	if _is_training_mode():
		current_energy = max_e
		emit_signal("energy_changed", current_energy, max_e)
		return
	current_energy = minf(max_e, current_energy + amount)
	emit_signal("energy_changed", current_energy, max_e)
	print("[%s] ⚡ Ki: +%.1f | Total Ki: %.1f/%s" % [name, amount, current_energy, max_e])

## Gasta energía. Retorna false si no hay suficiente.
func spend_energy(amount: float) -> bool:
	if _is_training_mode():
		return true
	if current_energy < amount:
		return false
	current_energy -= amount
	var max_e: float = data.max_energy if data else 100.0
	emit_signal("energy_changed", current_energy, max_e)
	return true

func _is_training_mode() -> bool:
	var gdata := get_node_or_null("/root/GameData")
	return gdata != null and gdata.current_mode == gdata.GameMode.TRAINING

# ---------------------------------------------------------------------------
# API de transformación
# ---------------------------------------------------------------------------

## Valida si el personaje cumple las condiciones para transformarse:
## Ki acumulado >= costo mínimo, sin enfriamiento activo y no transformado actualmente.
func can_transform() -> bool:
	if not data:
		return false
	if is_transformed or is_transforming:
		return false
	if _cooldown_timer > 0.0:
		return false
	var min_cost: float = data.energy_cost_transform if data else 40.0
	return current_energy >= min_cost

## Paso 1 de la transformación (llamado al entrar al estado Transforming):
## Valida condiciones, activa invulnerabilidad y prepara al personaje.
## Nota: El Ki se drena dinámicamente segundo a segundo (ki_drain_per_second) mientras esté activo.
func begin_transform() -> bool:
	if not can_transform():
		var min_cost: float = data.energy_cost_transform if data else 40.0
		print("[%s] ❌ Ki insuficiente o en cooldown (Requiere %.1f Ki, Tienes %.1f Ki, Cooldown: %.1fs)" % [
			name, min_cost, current_energy, _cooldown_timer
		])
		return false

	is_transforming = true
	invulnerable = true
	print("[%s] ⚡ begin_transform(): Iniciando secuencia de transformación en %s..." % [
		name, data.transform_name if data else "SSJ"
	])
	return true

## Paso 2 de la transformación (llamado al culminar el destello en TransformingState):
## Aplica buffs de daño y velocidad, y activa el estado transformado.
func finish_transform() -> void:
	is_transformed = true
	is_transforming = false
	invulnerable = false
	_speed_mult = data.transform_speed_mult if data else 1.35
	_damage_mult = data.transform_damage_mult if data else 1.5

	# Quitar cualquier tinte: colores puros de los sprites reales de Super Saiyajin
	_cancel_hit_flash_state()
	modulate = Color(1.0, 1.0, 1.0, 1.0)

	if _aura_particles:
		_aura_particles.set("emitting", true)

	# Actualizar animación inmediatamente a la versión Super Saiyajin
	play_animation("idle")

	emit_signal("transformation_started", data.transform_name if data else "Super Saiyajin")
	print("[%s] 🔥 finish_transform(): ¡%s activado! Buffs listos (Daño x%.2f, Vel x%.2f). Drenando %.1f Ki/s..." % [
		name, data.transform_name if data else "SSJ", _damage_mult, _speed_mult, data.ki_drain_per_second if data else 8.0
	])

## Helper para activar transformación a través de la StateMachine
func try_transform() -> bool:
	if not can_transform():
		return false
	if state_machine:
		state_machine.transition_to("Transforming")
		return true
	return false

## Termina la transformación y restaura todos los valores a la normalidad
func end_transformation() -> void:
	if not is_transformed:
		return
	is_transformed = false
	is_transforming = false
	invulnerable = false
	_speed_mult = 1.0
	_damage_mult = 1.0
	_cancel_hit_flash_state()
	modulate = Color(1.0, 1.0, 1.0, 1.0)

	# Iniciar temporizador de enfriamiento
	_cooldown_timer = data.transform_cooldown if data else 8.0

	if _aura_particles:
		_aura_particles.set("emitting", false)

	# Restaurar visual inmediatamente a la forma base
	if state_machine and state_machine.current_state:
		if state_machine.current_state.name in [&"Walk", &"Dash"]:
			play_ground_movement_animation()
		else:
			play_animation(state_machine.current_state.name.to_lower())

	emit_signal("transformation_ended")
	print("[%s] 💨 Ki agotado (0 Ki). Fin de la transformación. Cooldown de %.1fs iniciado." % [name, _cooldown_timer])

# ---------------------------------------------------------------------------
# API de Ultimate (Ataque Definitivo)
# ---------------------------------------------------------------------------

## Valida si el personaje puede ejecutar su ataque definitivo (Ultimate):
## Ki al 100% (lleno), con vida y no en ejecución de otro ataque cinemático.
func can_ultimate() -> bool:
	if not data:
		return false
	if current_health <= 0.0:
		return false
	var cost: float = _ultimate_ki_cost()
	return current_energy >= cost

## Inicia el Ultimate: gasta todo el Ki, activa invulnerabilidad y emite señal Observer.
func begin_ultimate() -> bool:
	if not can_ultimate():
		var max_e: float = data.max_energy if data else 100.0
		print("[%s] ❌ No puede usar Ultimate (Requiere Ki lleno: %.1f/%.1f)" % [name, current_energy, max_e])
		return false
	var max_e: float = data.max_energy if data else 100.0
	var cost: float = _ultimate_ki_cost()
	current_energy = max_e if _is_training_mode() else maxf(0.0, current_energy - cost)
	emit_signal("energy_changed", current_energy, max_e)
	invulnerable = true
	print("[%s] 💥 Ultimate: %.1f Ki consumido (%.1f restante)." % [name, cost, current_energy])
	return true

# ---------------------------------------------------------------------------
# Helpers para los estados
# ---------------------------------------------------------------------------

func get_effective_speed() -> float:
	return (data.move_speed if data else 180.0) * _speed_mult

func get_effective_damage(base_damage: float) -> float:
	return base_damage * _damage_mult

func play_ground_movement_animation() -> void:
	if not _animated_sprite or not _animated_sprite.sprite_frames:
		return
	var frames := _animated_sprite.sprite_frames
	if is_transformed:
		for prefix in ["transformed_", "ssj_", "sage_", "kurama_"]:
			for gait in ["run", "walk"]:
				var clip := str(prefix) + str(gait)
				if frames.has_animation(clip):
					play_animation(clip)
					return
	play_animation("run" if frames.has_animation("run") else "walk")

## Reproduce la animación adecuada. Si está transformado, busca prefijos ('transformed_', 'ssj_', 'sage_', 'kurama_').
func play_animation(anim_name: String) -> void:
	if not _animated_sprite or not _animated_sprite.sprite_frames:
		return

	# Si está transformado, intentar buscar versiones transformadas de la animación
	var target_name: String = anim_name
	if is_transformed:
		var candidates: Array[String] = [
			"transformed_" + anim_name,
			"ssj_" + anim_name,
			"sage_" + anim_name,
			"kurama_" + anim_name
		]
		for c in candidates:
			if _animated_sprite.sprite_frames.has_animation(c):
				target_name = c
				break

	# Si la animación no existe en SpriteFrames, no hacer nada para evitar errores
	if not _animated_sprite.sprite_frames.has_animation(target_name):
		return

	# Evitar reiniciar la misma animación si ya se está reproduciendo
	if _animated_sprite.animation == target_name and _animated_sprite.is_playing():
		return

	_animated_sprite.play(target_name)

func _cancel_hit_flash_state() -> void:
	if _hit_flash_tween and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()
	_hit_flash_tween = null
	_is_hit_flashing = false

## Restaura inmediatamente el color base si el personaje quedó teñido por un golpe.
func reset_hit_flash() -> void:
	if _is_hit_flashing:
		_cancel_hit_flash_state()
		modulate = _hit_flash_base_mod

func _flash_hit() -> void:
	if not _animated_sprite:
		return
	if not _is_hit_flashing:
		_hit_flash_base_mod = modulate
	_is_hit_flashing = true
	if _hit_flash_tween and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()
	modulate = Color(1.8, 0.4, 0.4, 1.0)
	_hit_flash_tween = create_tween()
	_hit_flash_tween.set_ignore_time_scale(true)
	_hit_flash_tween.tween_property(self, "modulate", _hit_flash_base_mod, 0.12)
	_hit_flash_tween.tween_callback(func():
		_is_hit_flashing = false
	)

func set_facing(facing_right: bool) -> void:
	is_facing_right = facing_right
	if _animated_sprite:
		_animated_sprite.flip_h = not facing_right
	
	var hitbox := get_node_or_null("Hitbox") as Area2D
	if hitbox:
		# En Godot 2D la escala negativa en Area2D puede romper el cálculo de colisiones.
		# Mantenemos scale.x en 1.0 positivo y reflejamos las posiciones de las formas hijas.
		hitbox.scale = Vector2.ONE
		var dir: float = 1.0 if facing_right else -1.0
		var current_reach: float = absf(hitbox.position.x)
		if current_reach < 0.1:
			current_reach = 2.0
		hitbox.position.x = current_reach * dir
		for child in hitbox.get_children():
			if child is CollisionShape2D:
				child.position.x = absf(child.position.x) * dir
