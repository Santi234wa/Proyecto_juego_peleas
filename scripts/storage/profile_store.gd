extends RefCounted
## ConfigFile-compatible boundary. Test snapshots remain standalone ConfigFiles.
var cfg := ConfigFile.new()
var version := -1
var loaded_path := ""
var readable := false
var expected_product := {}

func managed(path: String) -> bool:
	return path.get_base_dir()=="user://profiles" and path.ends_with(".cfg") and Profiles.valid_id(path.get_file().get_basename())

func load(path: String) -> Error:
	cfg = ConfigFile.new()
	readable = false
	loaded_path = path
	if not managed(path): return cfg.load(path)
	var id := path.get_file().get_basename()
	var repo = SaveManager.database
	if repo.open() and repo.query("SELECT id FROM deleted_profiles WHERE id=?",[id]) and not repo.db.query_result.is_empty():
		return ERR_FILE_NOT_FOUND
	version = repo.revision(id)
	if version == -2: return ERR_CANT_OPEN
	if version >= 0:
		var result: Error = repo.read_profile(id,cfg)
		readable = result == OK
		return result
	var result := cfg.load(path)
	if result != OK: return result
	var backup := path+".pre-sqlite.bak"
	if not FileAccess.file_exists(backup) and DirAccess.copy_absolute(path,backup)!=OK:
		return ERR_CANT_CREATE
	if FileAccess.get_sha256(path)!=FileAccess.get_sha256(backup): return ERR_FILE_CORRUPT
	result = repo.write_profile(id,cfg,-1,{"hash":FileAccess.get_sha256(path),"backup":backup})
	if result == OK:
		version = 0
		readable = true
	return result

func save(path: String) -> Error:
	if not managed(path): return cfg.save(path)
	if path != loaded_path or not readable: return ERR_INVALID_PARAMETER
	var result: Error = SaveManager.database.write_profile(path.get_file().get_basename(),cfg,version,{},expected_product)
	if result==OK: version+=1
	return result

func get_value(section: String, key: String, default = null):
	return cfg.get_value(section,key,default)

func set_value(section: String,key: String,value) -> void:
	cfg.set_value(section,key,value)

func has_section(section: String) -> bool: return cfg.has_section(section)
func has_section_key(section: String,key: String) -> bool: return cfg.has_section_key(section,key)
func erase_section(section: String) -> void: cfg.erase_section(section)
func get_sections() -> PackedStringArray: return cfg.get_sections()
func get_section_keys(section: String) -> PackedStringArray: return cfg.get_section_keys(section)
