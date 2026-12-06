## save_manager.gd  — AUTOLOAD: "SaveManager"
## Profiles use SQLite through a compatible store; laboratory snapshots use ConfigFile.
## Patrón: Singleton — acceso global sin acoplamiento directo al sistema de archivos.
## La frontera de almacenamiento conserva los tipos de Godot y las APIs existentes.
extends Node

const DEFAULT_SAVE_PATH: String = "user://save_data.cfg"

## Ruta activa del archivo de guardado.
## Las pruebas unitarias pueden cambiarla a un archivo temporal para aislarse por completo
## sin tocar ni arriesgar el archivo de progreso real del usuario.
var save_path: String = DEFAULT_SAVE_PATH
var database := preload("res://scripts/storage/profile_database.gd").new()

func new_store() -> RefCounted:
	return preload("res://scripts/storage/profile_store.gd").new()


# ---------------------------------------------------------------------------
# Guardado
# ---------------------------------------------------------------------------

## Guarda el progreso actual desde GameData a disco.
## Se llama al salir de un combate, al comprar en la tienda, etc.
func save_game() -> void:
	var cfg := new_store()
	cfg.load(save_path)  # Cargar previo para preservar secciones y datos existentes

	# --- Progreso general ---
	cfg.set_value("progress", "unlocked_characters", GameData.unlocked_character_ids)
	cfg.set_value("progress", "unlocked_maps", GameData.unlocked_map_ids)

	# --- Economía ---
	var saved_coins: int = cfg.get_value("economy", "total_coins", 0)
	cfg.set_value("economy", "total_coins", saved_coins + GameData.session_coins)

	# --- Historia Tradicional ---
	cfg.set_value("story", "battle_index", GameData.story_battle_index)

	# --- Historia ECOS ---
	var sm = get_node_or_null("/root/StoryManager")
	var ecos_ch: int = sm.current_chapter_index if sm else cfg.get_value("story", "ecos_chapter_index", 1)
	var ecos_dec: Array = sm.decisions if sm else cfg.get_value("story", "ecos_decisions", [])
	var ecos_end: Array = sm.unlocked_endings if sm else cfg.get_value("story", "ecos_unlocked_endings", [])
	var ecos_comp: bool = sm.is_completed if sm else cfg.get_value("story", "ecos_completed", false)

	cfg.set_value("story", "ecos_chapter_index", ecos_ch)
	cfg.set_value("story", "ecos_decisions", ecos_dec)
	cfg.set_value("story", "ecos_unlocked_endings", ecos_end)
	cfg.set_value("story", "ecos_completed", ecos_comp)

	var err: Error = cfg.save(save_path)
	if err != OK:
		push_error("SaveManager: Error al guardar (%d)." % err)
		Profiles.record_event("Error","Guardado","Falló la escritura del progreso (%d)." % err)
	else:
		GameData.session_coins = 0
		print("SaveManager: Progreso guardado en %s." % save_path)

# ---------------------------------------------------------------------------
# Carga
# ---------------------------------------------------------------------------

## Carga el progreso desde disco e inyecta los datos en GameData y StoryManager.
## Se llama al arrancar el juego.
func load_game() -> void:
	var cfg := new_store()
	var err: Error = cfg.load(save_path)

	if err == ERR_FILE_NOT_FOUND:
		print("SaveManager: No hay guardado previo en %s. Iniciando con valores por defecto." % save_path)
		return
	elif err != OK:
		push_error("SaveManager: Error al cargar (%d). Se usarán valores por defecto." % err)
		Profiles.record_event("Error","Guardado","Falló la lectura del progreso (%d)." % err)
		return

	# --- Progreso general ---
	GameData.unlocked_character_ids.assign(cfg.get_value(
		"progress", "unlocked_characters", ["goku", "naruto", "madara", "vegetto"]
	))
	if not "madara" in GameData.unlocked_character_ids:
		GameData.unlocked_character_ids.append("madara")
	GameData.unlocked_map_ids.assign(cfg.get_value(
		"progress", "unlocked_maps", ["valle_del_fin", "torneo", "dimension_ecos", "valley_of_end", "tournament"]
	))

	GameData.unlock_map("observatorio")

	# --- Historia Tradicional ---
	GameData.story_battle_index = cfg.get_value("story", "battle_index", 0)

	# --- Historia ECOS ---
	var sm = get_node_or_null("/root/StoryManager")
	if sm and sm.has_method("sync_from_save_manager"):
		sm.sync_from_save_manager()

	print("SaveManager: Progreso cargado desde %s. Monedas totales: %d | Capítulo ECOS: %d" % [
		save_path,
		get_total_coins(),
		cfg.get_value("story", "ecos_chapter_index", 1)
	])

# ---------------------------------------------------------------------------
# Consultas y Operaciones de ECOS
# ---------------------------------------------------------------------------

## Guarda específicamente el progreso del modo historia ECOS sin tocar economía ni otros campos.
func save_ecos_progress(chapter_index: int, decisions: Array, unlocked_endings: Array, completed: bool) -> void:
	var cfg := new_store()
	cfg.load(save_path)

	cfg.set_value("story", "ecos_chapter_index", chapter_index)
	cfg.set_value("story", "ecos_decisions", decisions)
	cfg.set_value("story", "ecos_unlocked_endings", unlocked_endings)
	cfg.set_value("story", "ecos_completed", completed)

	var err: Error = cfg.save(save_path)
	if err != OK:
		push_error("SaveManager: Error al guardar progreso de ECOS (%d)." % err)
		Profiles.record_event("Error","Historia","Falló la escritura del capítulo (%d)." % err)
	else:
		print("SaveManager: Progreso de ECOS guardado en %s (Capítulo %d)." % [save_path, chapter_index])

## Retorna el índice de capítulo guardado de ECOS (default: 1).
func get_ecos_chapter_index() -> int:
	var cfg := new_store()
	if cfg.load(save_path) != OK:
		return 1
	return cfg.get_value("story", "ecos_chapter_index", 1)

## Retorna el historial de decisiones tomadas en ECOS.
func get_ecos_decisions() -> Array:
	var cfg := new_store()
	if cfg.load(save_path) != OK:
		return []
	return cfg.get_value("story", "ecos_decisions", [])

## Retorna la lista de IDs de finales desbloqueados en ECOS.
func get_ecos_unlocked_endings() -> Array:
	var cfg := new_store()
	if cfg.load(save_path) != OK:
		return []
	return cfg.get_value("story", "ecos_unlocked_endings", [])

## Retorna si el modo ECOS ya ha sido completado al menos una vez.
func is_ecos_completed() -> bool:
	var cfg := new_store()
	if cfg.load(save_path) != OK:
		return false
	return cfg.get_value("story", "ecos_completed", false)

## Reinicia los datos de ECOS conservando monedas y personajes desbloqueados.
func reset_ecos_progress() -> void:
	save_ecos_progress(1, [], [], false)
	var sm = get_node_or_null("/root/StoryManager")
	if sm and sm.has_method("sync_from_save_manager"):
		sm.sync_from_save_manager()
	print("SaveManager: Progreso de ECOS reiniciado al Capítulo 1.")

# ---------------------------------------------------------------------------
# Consultas de Economía y Utilidades
# ---------------------------------------------------------------------------

## Retorna el total de monedas guardadas en disco (sin las de la sesión actual).
func load_rival_memory(memory: RefCounted) -> void:
	var cfg := new_store()
	cfg.load(save_path)
	memory.start(cfg.get_value("rival", "matches", 0), cfg.get_value("rival", "habits", {}))

func save_rival_memory(memory: RefCounted) -> void:
	var cfg := new_store()
	var err: Error = cfg.load(save_path)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_error("No se pudo leer el perfil del rival.")
		return
	cfg.set_value("rival", "matches", memory.matches)
	cfg.set_value("rival", "habits", memory.habits)
	if cfg.save(save_path) != OK:
		push_error("No se pudo guardar el perfil del rival.")
		Profiles.record_event("Error","IA","Falló la escritura del aprendizaje.")

func get_total_coins() -> int:
	var cfg := new_store()
	if cfg.load(save_path) != OK:
		return 0
	return cfg.get_value("economy", "total_coins", 0)

## Gasta monedas. Retorna false si no hay suficiente saldo.
func spend_coins(amount: int) -> bool:
	if amount <= 0: return false
	var current := get_total_coins()
	if current < amount:
		return false

	var cfg := new_store()
	cfg.load(save_path)
	cfg.set_value("economy", "total_coins", current - amount)
	return cfg.save(save_path) == OK

const SHOP_PRICE := 600
const SHOP_IDS := ["goku_ui", "vegetto_blue"]

func grant_reward(key: String, amount: int) -> bool:
	if amount<=0: return false
	var cfg:=new_store()
	var err: Error=cfg.load(save_path)
	if err!=OK and err!=ERR_FILE_NOT_FOUND: return false
	if not key.is_empty() and cfg.get_value("rewards",key,false): return false
	if not key.is_empty(): cfg.set_value("rewards",key,true)
	cfg.set_value("economy","total_coins",int(cfg.get_value("economy","total_coins",0))+amount)
	return cfg.save(save_path)==OK

func owns_shop_character(id: String) -> bool:
	var cfg:=new_store()
	cfg.load(save_path)
	return id in cfg.get_value("shop","owned",[])

func product(id: String) -> Dictionary:
	if database.open() and database.query("SELECT * FROM shop_products WHERE id=?",[id]) and not database.db.query_result.is_empty():
		return database.db.query_result[0]
	return {}

func purchase_character(id: String) -> bool:
	var item := product(id)
	if item.is_empty() or not bool(item.enabled): return false
	var price := int(item.price)
	if id not in SHOP_IDS: return false
	var cfg:=new_store()
	var err: Error=cfg.load(save_path)
	if err!=OK and err!=ERR_FILE_NOT_FOUND: return false
	var owned: Array=cfg.get_value("shop","owned",[])
	var balance:=int(cfg.get_value("economy","total_coins",0))
	if id in owned or balance<price: return false
	cfg.expected_product = {"id":id,"price":price}
	owned.append(id)
	cfg.set_value("shop","owned",owned)
	cfg.set_value("economy","total_coins",balance-price)
	return cfg.save(save_path)==OK

## Elimina el archivo de guardado activo (útil para tests y 'nueva partida').
func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
		print("SaveManager: Guardado en %s eliminado." % save_path)

func _exit_tree() -> void:
	database.close()
