## audio_manager.gd — AUTOLOAD: "AudioManager"
## Centraliza la reproducción y gestión de audio (BGM, SFX, UI, Voces).
## Arquitectura modular y tolerante a fallos:
## Si un archivo de sonido o música no existe en disco, emite una advertencia segura
## y continúa la ejecución sin detener ni crashear el juego.
extends Node

const BUS_MASTER: String = "Master"
const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
const BUS_UI: String = "UI"
const BUS_AMBIENCE: String = "Ambience"

const SFX_POOL_SIZE: int = 12

var _music_player: AudioStreamPlayer = null
var _ambience_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_pool_index: int = 0

var _current_music_path: String = ""
var _music_fade: Tween
const MENU_THEME := "res://Sonidos/Dragon_Ball_ost_-_Mi_corazon_encantado_New_Full_Version_Latina_(mp3.pm).mp3"
const STORY_CALM_THEME := "res://Sonidos/883551__josefpres__piano-loops-217-efect-4-octave-long-loop-120-bpm.wav"
const STAGE_THEMES := {
	"torneo": "res://Sonidos/Dragon_Ball_OST_-_Mezase_Tenka-ichi_(mp3.pm).mp3",
	"valle_del_fin": "res://Sonidos/Dragon_Ball_Ost_-_Jiren_Theme_Song_(mp3.pm).mp3",
	"observatorio": "res://Sonidos/883388__cat-fox_alex__ethereal-music-loop-test-125bpm.mp3",
	"dimension_ecos": "res://Sonidos/883388__cat-fox_alex__ethereal-music-loop-test-125bpm.mp3",
	"story_stage": "res://Sonidos/883388__cat-fox_alex__ethereal-music-loop-test-125bpm.mp3",
}

const UI_CUES := {
	"move": {"path": "res://Sonidos/883620__cat-fox_alex__ui-click-1.wav", "db": -12.5, "pitch": 1.04},
	"tab": {"path": "res://Sonidos/883704__cat-fox_alex__trigger-click-2.wav", "db": -11.5, "pitch": 1.0},
	"confirm": {"path": "res://Sonidos/883705__cat-fox_alex__trigger-click-3.wav", "db": -10.0, "pitch": 1.0},
	"start": {"path": "res://Sonidos/883701__cat-fox_alex__trigger-click-1.wav", "db": -8.5, "pitch": 1.02},
	"back": {"path": "res://Sonidos/883706__cat-fox_alex__trigger-click-4.wav", "db": -10.5, "pitch": 0.96},
	"error": {"path": "res://Sonidos/881958__cat-fox_alex__rm-beep-3.wav", "db": -10.5, "pitch": 0.95},
	"dialogue_tick": {"path": "res://Sonidos/881825__cat-fox_alex__rm-beep.wav", "db": -22.0, "pitch": 1.25},
	"dialogue_next": {"path": "res://Sonidos/883704__cat-fox_alex__trigger-click-2.wav", "db": -14.0, "pitch": 1.08},
	"glitch": {"path": "res://Sonidos/881957__cat-fox_alex__rm-beep-2.wav", "db": -9.5, "pitch": 1.0},
	"reward": {"path": "res://Sonidos/881961__cat-fox_alex__rm-beep-4.wav", "db": -9.5, "pitch": 1.0},
	"rift": {"path": "res://Sonidos/881962__cat-fox_alex__rm-beep-5.wav", "db": -9.0, "pitch": 1.0},
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_buses()
	_create_audio_players()
	get_tree().scene_changed.connect(sync_scene_music)

func sync_scene_music() -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var id := scene.scene_file_path.get_file().get_basename()
	if id == "intro_cinematic":
		play_music(MENU_THEME, 0.0, -13.0)
	elif id == "story_stage":
		play_music(STORY_CALM_THEME, 0.55, -16.5)
	elif id == "chapter_select":
		play_music(STORY_CALM_THEME, 0.50, -16.5)
	elif STAGE_THEMES.has(id):
		play_music(STAGE_THEMES[id], 0.45, -13.5)
	elif id in ["profiles", "main_menu", "character_select", "map_select", "shop"]:
		play_music(MENU_THEME, 0.45, -13.0)
	else:
		stop_music(0.2)

# ---------------------------------------------------------------------------
# Inicialización de buses de audio
# ---------------------------------------------------------------------------

func _setup_audio_buses() -> void:
	var required_buses: Array[String] = [BUS_MUSIC, BUS_SFX, BUS_UI, BUS_AMBIENCE]
	for b_name in required_buses:
		if AudioServer.get_bus_index(b_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, b_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)

func _create_audio_players() -> void:
	# Reproductor de música dedicado
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)

	# Reproductor de ambiente
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = BUS_AMBIENCE
	add_child(_ambience_player)

	# Pool de efectos de sonido
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = BUS_SFX
		add_child(p)
		_sfx_players.append(p)

# ---------------------------------------------------------------------------
# API Pública: Música (BGM)
# ---------------------------------------------------------------------------

## Reproduce una pista de música por recurso AudioStream o ruta de archivo ("res://...").
## Si el archivo no existe, no falla y emite advertencia segura.
func play_music(stream_or_path, fade_duration: float = 0.5, level_db: float = 0.0) -> void:
	var stream: AudioStream = _resolve_stream(stream_or_path)
	if not stream:
		return

	var path_str: String = stream_or_path if stream_or_path is String else stream.resource_path
	if _current_music_path == path_str and (_music_player.playing or (_music_fade and _music_fade.is_running())):
		return
	_current_music_path = path_str
	if _music_fade:
		_music_fade.kill()
	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV and stream.mix_rate > 0:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = maxi(0, int(stream.get_length() * float(stream.mix_rate)))
	if fade_duration <= 0.0:
		_music_player.stream = stream
		_music_player.volume_db = level_db
		_music_player.play()
		return
	_music_fade = create_tween().set_ignore_time_scale(true)
	if _music_player.playing:
		_music_fade.tween_property(_music_player, "volume_db", -50.0, fade_duration * 0.5)
	_music_fade.tween_callback(func():
		_music_player.stream = stream
		_music_player.volume_db = -50.0
		_music_player.play())
	_music_fade.tween_property(_music_player, "volume_db", level_db, fade_duration * 0.5)

func stop_music(fade_duration: float = 0.5) -> void:
	_current_music_path = ""
	if _music_fade:
		_music_fade.kill()
	if not _music_player.playing:
		return
	if fade_duration <= 0.0:
		_music_player.stop()
		return
	_music_fade = create_tween().set_ignore_time_scale(true)
	_music_fade.tween_property(_music_player, "volume_db", -50.0, fade_duration)
	_music_fade.tween_callback(_music_player.stop)

# ---------------------------------------------------------------------------
# API Pública: Ambiente
# ---------------------------------------------------------------------------

## Reproduce un sonido o bucle ambiental en el bus Ambience.
func play_ambience(stream_or_path, fade_duration: float = 0.5, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _resolve_stream(stream_or_path)
	if not stream or not _ambience_player:
		return

	if fade_duration > 0.0 and _ambience_player.playing:
		var tw := create_tween()
		tw.tween_property(_ambience_player, "volume_db", -80.0, fade_duration * 0.5)
		tw.tween_callback(func():
			_ambience_player.stream = stream
			_ambience_player.volume_db = -80.0
			_ambience_player.play()
			var tw_in := create_tween()
			tw_in.tween_property(_ambience_player, "volume_db", volume_db, fade_duration * 0.5)
		)
	else:
		_ambience_player.stream = stream
		_ambience_player.volume_db = volume_db
		_ambience_player.play()

func stop_ambience(fade_duration: float = 0.5) -> void:
	if not _ambience_player or not _ambience_player.playing:
		return
	if fade_duration > 0.0:
		var tw := create_tween()
		tw.tween_property(_ambience_player, "volume_db", -80.0, fade_duration)
		tw.tween_callback(func():
			_ambience_player.stop()
		)
	else:
		_ambience_player.stop()

# ---------------------------------------------------------------------------
# API Pública: Efectos de Sonido (SFX)
# ---------------------------------------------------------------------------

## Reproduce un efecto de sonido en el bus SFX usando el pool de reproductores.
func play_sfx(stream_or_path, volume_db: float = 0.0, pitch_scale: float = 1.0) -> AudioStreamPlayer:
	var stream: AudioStream = _resolve_stream(stream_or_path)
	if not stream:
		return null

	var player: AudioStreamPlayer = _get_available_sfx_player()
	player.bus = BUS_SFX
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()
	return player

## Reproduce un sonido de interfaz (UI)
func play_ui(stream_or_path, volume_db: float = 0.0, pitch_scale: float = 1.0) -> AudioStreamPlayer:
	var stream: AudioStream = _resolve_stream(stream_or_path)
	if not stream:
		return null

	var player: AudioStreamPlayer = _get_available_sfx_player()
	player.bus = BUS_UI
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()
	return player

## Reproduce un efecto semántico de interfaz o narrativa desde Sonidos/.
func play_ui_cue(cue: String, volume_offset_db: float = 0.0) -> AudioStreamPlayer:
	var spec: Dictionary = UI_CUES.get(cue, UI_CUES["confirm"])
	return play_ui(spec.path, float(spec.db) + volume_offset_db, float(spec.pitch))

## Reproduce un efecto semántico de historia/combate en el bus SFX.
func play_sfx_cue(cue: String, volume_offset_db: float = 0.0) -> AudioStreamPlayer:
	var spec: Dictionary = UI_CUES.get(cue, UI_CUES["glitch"])
	return play_sfx(spec.path, float(spec.db) + volume_offset_db, float(spec.pitch))

# ---------------------------------------------------------------------------
# Control de Volumen por Bus
# ---------------------------------------------------------------------------

## Asigna volumen en escala lineal de 0.0 a 1.0 para el bus especificado.
func set_bus_volume(bus_name: String, linear_volume: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped: float = clampf(linear_volume, 0.0, 1.0)
	var db: float = linear_to_db(clamped) if clamped > 0.0001 else -80.0
	AudioServer.set_bus_volume_db(idx, db)

func get_bus_volume(bus_name: String) -> float:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return 1.0
	var db: float = AudioServer.get_bus_volume_db(idx)
	return db_to_linear(db)

# ---------------------------------------------------------------------------
# Helpers internos y resolución segura
# ---------------------------------------------------------------------------

func _resolve_stream(stream_or_path) -> AudioStream:
	if stream_or_path == null:
		return null
	if stream_or_path is AudioStream:
		return stream_or_path
	if stream_or_path is String:
		var path_str: String = stream_or_path.strip_edges()
		if path_str == "":
			return null
		if not ResourceLoader.exists(path_str):
			# Fallback seguro: no crashea si los archivos no han sido agregados todavía
			return null
		var res = load(path_str)
		if res is AudioStream:
			return res
	return null

func _get_available_sfx_player() -> AudioStreamPlayer:
	# Buscar el primer reproductor inactivo en el pool
	for p in _sfx_players:
		if not p.playing:
			return p
	# Si todos están ocupados, reutilizar por round-robin
	var chosen: AudioStreamPlayer = _sfx_players[_sfx_pool_index]
	_sfx_pool_index = (_sfx_pool_index + 1) % _sfx_players.size()
	return chosen

