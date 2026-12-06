## game_data.gd  — AUTOLOAD: "GameData"
## Singleton que centraliza el estado de la partida en memoria.
## Patrón: Singleton (Autoload de Godot) — punto único de verdad sobre la sesión.
## NO guarda a disco; eso lo hace SaveManager. Este nodo vive entre escenas.
extends Node

# ---------------------------------------------------------------------------
# Personajes disponibles (se llena al iniciar el juego)
# ---------------------------------------------------------------------------
## Lista de todos los CharacterData registrados en el juego.
var all_characters: Array[CharacterData] = []

## Lista de ids desbloqueados por el jugador.
var unlocked_character_ids: Array[String] = ["goku", "naruto", "madara", "vegetto"]

## Lista de ids de mapas desbloqueados.
var unlocked_map_ids: Array[String] = ["valle_del_fin", "torneo", "dimension_ecos", "observatorio", "valley_of_end", "tournament"]

# ---------------------------------------------------------------------------
# Sesión de combate actual
# ---------------------------------------------------------------------------
var player1_data: CharacterData = null  ## Personaje elegido por P1
var player2_data: CharacterData = null  ## Personaje elegido por P2 / IA
var selected_map_id: String = "valle_del_fin"

## Resultado de la última ronda: "player1", "player2", "" (en curso)
var round_winner: String = ""

## Resultados acumulados de rondas en el combate actual.
var round_wins: Dictionary = {"player1": 0, "player2": 0}

## Rondas necesarias para ganar el combate (best-of-3 → 2). Configurable.
@export var rounds_to_win: int = 2

## Monedas acumuladas en la sesión (se suman al guardar).
var session_coins: int = 0
var match_reward_paid := false
var next_round_ki := {}
var rival_memory := preload("res://scripts/ai/rival_memory.gd").new()


## Estadísticas de la partida en curso, mantenidas entre rondas.
var combat_stats: Dictionary = {}
var _combat_stats_started := false
var _combat_stats_running := false
var _combo_last_hit_msec: Dictionary = {}

# ---------------------------------------------------------------------------
# Modo de juego
# ---------------------------------------------------------------------------
enum GameMode { STORY, LOCAL, VS_AI, TRAINING }
const ULTIMATE_KI_COST := 70.0
var current_mode: GameMode = GameMode.LOCAL

## Dificultad de la IA: 0 = fácil, 1 = normal, 2 = difícil.
var ai_difficulty: int = 1

## Índice del combate actual en el modo historia (0-4).
var story_battle_index: int = 0

# ---------------------------------------------------------------------------
# Señales de sesión (Patrón Observer)
# ---------------------------------------------------------------------------
signal round_ended(winner: String)
signal match_ended(winner: String)
signal match_finished(winner: String)
signal back_to_menu_requested()
signal coins_updated(total: int)

func _ready() -> void:
	_reset_combat_stats()

func _process(delta: float) -> void:
	if _combat_stats_running:
		combat_stats["duration"] = float(combat_stats.get("duration", 0.0)) + delta

# ---------------------------------------------------------------------------
# API pública
# ---------------------------------------------------------------------------

## Registra el final de una ronda y verifica si hay ganador de partida.
func report_round_winner(winner_key: String) -> void:
	if current_mode == GameMode.TRAINING:
		return
	if winner_key not in ["player1", "player2"]:
		push_warning("GameData: ganador de ronda no válido: %s" % winner_key)
		return
	if int(round_wins.get("player1", 0)) >= rounds_to_win or int(round_wins.get("player2", 0)) >= rounds_to_win:
		return
	_combat_stats_running = false
	combat_stats["current_combo"] = {"player1": 0, "player2": 0}
	round_winner = winner_key
	round_wins[winner_key] = round_wins.get(winner_key, 0) + 1
	combat_stats["round_wins"] = round_wins.duplicate(true)
	emit_signal("round_ended", winner_key)

	if round_wins[winner_key] >= rounds_to_win:
		next_round_ki.clear()
		if rival_memory.active:
			rival_memory.complete_match()
			SaveManager.save_rival_memory(rival_memory)
		if not match_reward_paid and current_mode in [GameMode.LOCAL,GameMode.VS_AI]:
			match_reward_paid=true
			SaveManager.grant_reward("",40 if winner_key=="player1" or current_mode==GameMode.LOCAL else 20)
		emit_signal("match_finished", winner_key)
		emit_signal("match_ended", winner_key)
		# En el modo historia ECOS, StoryManager procesa el resultado sin mostrar la UI de victoria local
		if current_mode != GameMode.STORY:
			_spawn_victory_screen(winner_key)

## Retorna el nombre en pantalla del personaje ganador leyendo su CharacterData (Resource).
func get_character_display_name(winner_key: String) -> String:
	var target_pid: int = 1 if winner_key == "player1" else 2
	var pdata = player1_data if target_pid == 1 else player2_data
	if pdata and pdata.display_name != "":
		return pdata.display_name

	var tree := get_tree()
	if tree and tree.current_scene:
		for node in tree.current_scene.find_children("*", "CharacterBase", true, false):
			if node.get("player_id") == target_pid and not node.name.to_lower().begins_with("dummy"):
				if node.get("data") and node.data and node.data.display_name != "":
					return node.data.display_name
				return node.name.capitalize()

	return "Jugador 1" if target_pid == 1 else "Jugador 2"

func _spawn_victory_screen(winner_key: String) -> void:
	var tree := get_tree()
	if not tree:
		return
	if tree.root.has_node("VictoryScreenLayer"):
		return

	var vscreen = preload("res://scripts/ui/victory_screen_ui.gd").new()
	vscreen.name = "VictoryScreenLayer"
	tree.root.add_child(vscreen)
	vscreen.setup_victory(winner_key)

## Reinicia contadores de ronda (entre combates de historia, por ejemplo).
func reset_match() -> void:
	next_round_ki.clear()
	rival_memory.active = false
	match_reward_paid=false
	round_wins = {"player1": 0, "player2": 0}
	round_winner = ""
	session_coins = 0
	_reset_combat_stats()

func begin_combat_tracking() -> void:
	if current_mode == GameMode.STORY:
		return
	if not _combat_stats_started:
		_reset_combat_stats()
		_combat_stats_started = true
	_combat_stats_running = true

func record_combat_hit(attacker_player_id: int, actual_damage: float) -> void:
	if not _combat_stats_running or actual_damage <= 0.0:
		return
	if attacker_player_id not in [1, 2]:
		return
	var key := "player%d" % attacker_player_id
	var hits: Dictionary = combat_stats.get("hits", {"player1": 0, "player2": 0})
	var damage: Dictionary = combat_stats.get("damage", {"player1": 0.0, "player2": 0.0})
	var current_combo: Dictionary = combat_stats.get("current_combo", {"player1": 0, "player2": 0})
	var max_combo: Dictionary = combat_stats.get("max_combo", {"player1": 0, "player2": 0})
	hits[key] = int(hits.get(key, 0)) + 1
	damage[key] = float(damage.get(key, 0.0)) + actual_damage
	var now_msec := Time.get_ticks_msec()
	var last_hit_msec := int(_combo_last_hit_msec.get(key, -10000))
	current_combo[key] = int(current_combo.get(key, 0)) + 1 if now_msec - last_hit_msec <= 900 else 1
	max_combo[key] = maxi(int(max_combo.get(key, 0)), int(current_combo[key]))
	_combo_last_hit_msec[key] = now_msec
	combat_stats["hits"] = hits
	combat_stats["damage"] = damage
	combat_stats["current_combo"] = current_combo
	combat_stats["max_combo"] = max_combo

func _reset_combat_stats() -> void:
	combat_stats = {
		"duration": 0.0,
		"hits": {"player1": 0, "player2": 0},
		"damage": {"player1": 0.0, "player2": 0.0},
		"current_combo": {"player1": 0, "player2": 0},
		"max_combo": {"player1": 0, "player2": 0},
		"round_wins": {"player1": 0, "player2": 0}
	}
	_combo_last_hit_msec = {"player1": -10000, "player2": -10000}
	_combat_stats_started = false
	_combat_stats_running = false

## Añade monedas y emite señal para que la UI se actualice.
func add_coins(amount: int) -> void:
	session_coins += amount
	emit_signal("coins_updated", session_coins)

## Verifica si un personaje está desbloqueado.
func is_character_unlocked(id: String) -> bool:
	return id in unlocked_character_ids

## Desbloquea un personaje (lo llama ShopManager después de confirmar el pago).
func unlock_character(id: String) -> void:
	if not is_character_unlocked(id):
		unlocked_character_ids.append(id)

## Verifica si un mapa está desbloqueado.
func is_map_unlocked(id: String) -> bool:
	return id in unlocked_map_ids

## Desbloquea un mapa.
func unlock_map(id: String) -> void:
	if not is_map_unlocked(id):
		unlocked_map_ids.append(id)

