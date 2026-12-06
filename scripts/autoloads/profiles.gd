extends Node

const ROOT := "user://profiles"
const AVATARS := ["goku", "naruto", "madara", "vegetto"]
const MENU := "res://scenes/ui/main_menu.tscn"
const LOGIN := "res://scenes/ui/profiles.tscn"
const ADMIN := "res://scenes/ui/admin.tscn"

var active := ""
var test_seconds := 99
var testing := false
var issue := ""
var events: Array[Dictionary] = []
var _real_path := ""

func _ready() -> void:
	GameData.match_finished.connect(_record_result)

func can_admin() -> bool:
	return OS.has_feature("editor") and "--ecos-admin" in OS.get_cmdline_user_args() and active != ""

func fail(message: String, category := "Perfiles") -> bool:
	issue = message
	record_event("Aviso", category, message)
	return false

func record_event(level: String, category: String, message: String) -> void:
	var scene := get_tree().current_scene
	events.append({"level": level, "time": Time.get_datetime_string_from_system(), "scene": scene.scene_file_path.get_file() if scene else "Inicio", "category": category, "message": message})
	if events.size() > 64:
		events.pop_front()

func _path(id: String) -> String:
	return ROOT.path_join(id + ".cfg")

func valid_id(id: String) -> bool:
	return id == "legacy" or id == "guest" or (id.length() == 32 and id.is_valid_hex_number())

func data(path := "") -> RefCounted:
	var cfg := SaveManager.new_store()
	cfg.load(SaveManager.save_path if path.is_empty() else path)
	return cfg

func ids() -> PackedStringArray:
	var result := PackedStringArray()
	for file in (DirAccess.get_files_at(ROOT) if DirAccess.dir_exists_absolute(ROOT) else PackedStringArray()):
		var id := file.get_basename()
		if file.ends_with(".cfg") and valid_id(id) and id != "guest":
			result.append(id)
	if SaveManager.database.open() and SaveManager.database.query("SELECT id FROM profiles WHERE id<>?",["guest"]):
		for row in SaveManager.database.db.query_result:
			if valid_id(row.id) and row.id not in result:
				result.append(row.id)
	if SaveManager.database.open() and SaveManager.database.query("SELECT id FROM deleted_profiles"):
		for row in SaveManager.database.db.query_result:
			if row.id in result: result.remove_at(result.find(row.id))
	return result

func prepare() -> bool:
	if DirAccess.make_dir_recursive_absolute(ROOT) != OK:
		return fail("No se pudo abrir la carpeta de perfiles.")
	var source := SaveManager.DEFAULT_SAVE_PATH
	if not FileAccess.file_exists(source) or FileAccess.file_exists(_path("legacy")):
		return true
	var cfg := SaveManager.new_store()
	if cfg.load(source) != OK:
		return fail("El guardado anterior no se pudo leer. Se conserva en su ubicación original.")
	var backup := ROOT.path_join("original.bak")
	if not FileAccess.file_exists(backup) and DirAccess.copy_absolute(source, backup) != OK:
		return fail("No se pudo respaldar el guardado anterior.")
	if FileAccess.get_sha256(backup) != FileAccess.get_sha256(source):
		return fail("La copia previa y el guardado original difieren. Ambos se conservan.")
	cfg.set_value("profile", "name", "Mi partida original")
	cfg.set_value("profile", "avatar", "goku")
	return _publish(cfg, "legacy")

func _publish(cfg: RefCounted, id: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(ROOT)!=OK: return fail("No se pudo crear la carpeta de perfiles.")
	var dest := _path(id)
	if FileAccess.file_exists(dest) or cfg.save(dest + ".tmp") != OK or DirAccess.rename_absolute(dest + ".tmp", dest) != OK:
		return fail("No se pudo crear el perfil.")
	return true

func valid_name(value: String) -> bool:
	var pattern := RegEx.create_from_string("^[\\p{L}][\\p{L} _-]{1,19}$")
	return pattern.search(value) != null

func _identity_available(value: String, avatar: String, except_id := "") -> bool:
	if not valid_name(value) or avatar not in AVATARS:
		return fail("Usa de 2 a 20 letras, espacios o guiones. El nombre no admite números.")
	for id in ids():
		if id != except_id and str(data(_path(id)).get_value("profile", "name", "")).to_lower() == value.to_lower():
			return fail("Ese nombre ya está en uso.")
	return true

func edit_identity(value: String, avatar: String) -> bool:
	value = value.strip_edges()
	if testing or active in ["","guest"] or not _identity_available(value, avatar, active):
		return false
	var cfg := data()
	cfg.set_value("profile", "name", value)
	cfg.set_value("profile", "avatar", avatar)
	if cfg.save(SaveManager.save_path) != OK:
		return fail("No se pudieron guardar los cambios de perfil.")
	return true

func create_profile(value: String, avatar: String) -> bool:
	value = value.strip_edges()
	if testing or not _identity_available(value, avatar):
		return false
	var id := Crypto.new().generate_random_bytes(16).hex_encode()
	var cfg := SaveManager.new_store()
	cfg.set_value("profile", "name", value)
	cfg.set_value("profile", "avatar", avatar)
	return _publish(cfg, id) and choose(id)

func choose(id: String) -> bool:
	if testing or not valid_id(id):
		return fail("Perfil no disponible.")
	var dest := _path(id)
	if id == "guest" and not FileAccess.file_exists(dest):
		var guest := SaveManager.new_store()
		guest.set_value("profile", "name", "Invitado")
		if not _publish(guest, id):
			return false
	var cfg := SaveManager.new_store()
	if cfg.load(dest) != OK:
		return fail("No se pudo abrir ese perfil.")
	active = id
	SaveManager.save_path = dest
	_restore()
	var session := SaveManager.new_store()
	session.set_value("session", "last", id)
	if session.save(ROOT.path_join("session.ini")) != OK:
		fail("No se pudo recordar el último perfil.")
	return true

func remembered() -> String:
	return str(data(ROOT.path_join("session.ini")).get_value("session", "last", ""))

func _restore() -> void:
	GameData.reset_match()
	GameData.player1_data = null
	GameData.player2_data = null
	GameData.current_mode = GameData.GameMode.LOCAL
	GameData.rounds_to_win = 2
	GameData.ai_difficulty = 1
	GameData.selected_map_id = "valle_del_fin"
	StoryManager.current_chapter = null
	StoryManager.last_match_won = false
	SaveManager.load_game()
	StoryManager.load_chapter(StoryManager.current_chapter_index)
	AudioManager.set_bus_volume("Master", float(data().get_value("prefs", "volume", 1.0)))

func volume(value: float) -> void:
	if active.is_empty():
		return
	var cfg := data()
	cfg.set_value("prefs", "volume", clampf(value, 0, 1))
	if cfg.save(SaveManager.save_path) == OK:
		AudioManager.set_bus_volume("Master", value)

func _record_result(winner: String) -> void:
	if active.is_empty() or GameData.current_mode == GameData.GameMode.TRAINING:
		return
	var cfg := data()
	var mode: String = GameData.GameMode.keys()[GameData.current_mode]
	var match_id := Crypto.new().generate_random_bytes(16).hex_encode()
	cfg.set_value("match_history",match_id,{"mode":mode,"fighter":GameData.player1_data.id if GameData.player1_data else "unknown","winner":winner,"duration":float(GameData.combat_stats.duration) if GameData.current_mode!=GameData.GameMode.STORY else null,"played_at":Time.get_datetime_string_from_system(true)})
	for key in ["matches", "wins" if winner == "player1" else "losses", mode]:
		cfg.set_value("stats", key, int(cfg.get_value("stats", key, 0)) + 1)
	if GameData.player1_data:
		var id := GameData.player1_data.id
		cfg.set_value("picks", id, int(cfg.get_value("picks", id, 0)) + 1)
	if GameData.current_mode != GameData.GameMode.STORY:
		cfg.set_value("stats", "timed", int(cfg.get_value("stats", "timed", 0)) + 1)
		cfg.set_value("stats", "seconds", float(cfg.get_value("stats", "seconds", 0)) + float(GameData.combat_stats.duration))
	if cfg.save(SaveManager.save_path) != OK:
		fail("No se pudieron guardar las estadísticas.", "Partida")

func begin_test() -> bool:
	if not can_admin():
		return false
	if testing:
		return true
	var dir := "user://ecos_lab"
	var dest := dir.path_join(Crypto.new().generate_random_bytes(16).hex_encode() + ".cfg")
	if DirAccess.make_dir_recursive_absolute(dir) != OK or data().save(dest) != OK:
		return fail("No se pudo crear la copia de pruebas.", "Laboratorio")
	_real_path = SaveManager.save_path
	SaveManager.save_path = dest
	testing = true
	return true

func end_test() -> void:
	if testing:
		var temp := SaveManager.save_path
		SaveManager.save_path = _real_path
		testing = false
		test_seconds = 99
		_restore()
		DirAccess.remove_absolute(temp)

func reset_test_memory() -> bool:
	if not testing or not can_admin():
		return false
	var path := SaveManager.save_path
	if DirAccess.copy_absolute(path, path + "." + str(Time.get_ticks_usec()) + ".bak") != OK:
		return fail("No se pudo respaldar la memoria de prueba.", "IA")
	var cfg := data()
	if cfg.has_section("rival"):
		cfg.erase_section("rival")
	return cfg.save(path) == OK
