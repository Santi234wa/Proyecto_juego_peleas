## torneo_stage.gd
## Controlador especializado del escenario Torneo de Artes Marciales.
## Extiende CombatStage preservando 100% de la lógica de combate, HUD y spawns,
## e incorpora animación ambiental de vegetación, banderas, nubes y hojas.
class_name TorneoStage
extends CombatStage

@export_group("Viento y Vegetación")
@export var wind_speed: float = 1.35
@export var tree_sway_strength: float = 0.0016
@export var banner_wave_strength: float = 0.0022
@export var enable_pixel_snap: bool = true

@export_group("Hojas Ambientales")
@export var enable_leaves: bool = true
@export var max_leaves: int = 4

@export_group("Cielo")
@export var enable_clouds: bool = true
@export var cloud_speed: float = 7.0

@export_group("Audio Ambiental")
@export var ambience_audio_path: String = "res://assets/audio/ambience/torneo_breeze.ogg"
@export var ambience_volume_db: float = -6.0

var _wind_clock := 0.0
var _wind_material: ShaderMaterial
var _bg_sprite: Sprite2D = null
var _leaves_node: Node2D = null
var _clouds_node: Node2D = null
var _ambience_player: AudioStreamPlayer = null

func _ready() -> void:
	super._ready()
	_setup_ambient_shader()
	_setup_ambient_clouds()
	_setup_ambient_leaves()
	_setup_ambient_audio()

func _setup_ambient_shader() -> void:
	_bg_sprite = get_node_or_null("Background") as Sprite2D
	if not _bg_sprite:
		return

	var shader_path := "res://shaders/torneo_wind_sway.gdshader"
	if ResourceLoader.exists(shader_path):
		var shader_res := load(shader_path) as Shader
		if shader_res:
			var mat := ShaderMaterial.new()
			mat.shader = shader_res
			mat.set_shader_parameter("wind_speed", wind_speed)
			mat.set_shader_parameter("tree_sway_strength", tree_sway_strength)
			mat.set_shader_parameter("banner_wave_strength", banner_wave_strength)
			mat.set_shader_parameter("enable_pixel_snap", enable_pixel_snap)
			_bg_sprite.material = mat
			_wind_material = mat

func _process(delta: float) -> void:
	if _wind_material:
		_wind_clock += delta
		_wind_material.set_shader_parameter("clock", _wind_clock)

func _setup_ambient_clouds() -> void:
	if not enable_clouds:
		return
	var cloud_script = load("res://scripts/maps/torneo_ambient_clouds.gd")
	if cloud_script:
		_clouds_node = cloud_script.new() as Node2D
		_clouds_node.name = "AmbientClouds"
		_clouds_node.set("scroll_speed", cloud_speed)
		add_child(_clouds_node)
		move_child(_clouds_node, 1)

func _setup_ambient_leaves() -> void:
	if not enable_leaves:
		return
	var leaves_script = load("res://scripts/maps/torneo_ambient_leaves.gd")
	if leaves_script:
		_leaves_node = leaves_script.new() as Node2D
		_leaves_node.name = "AmbientLeaves"
		_leaves_node.set("max_leaves", max_leaves)
		add_child(_leaves_node)

func _setup_ambient_audio() -> void:
	if ambience_audio_path == "":
		return
	var audio_mgr = get_node_or_null("/root/AudioManager")
	if audio_mgr and ResourceLoader.exists(ambience_audio_path):
		if audio_mgr.has_method("play_ambience"):
			audio_mgr.play_ambience(ambience_audio_path, 1.0)
	elif ResourceLoader.exists(ambience_audio_path):
		_ambience_player = AudioStreamPlayer.new()
		_ambience_player.name = "StageAmbiencePlayer"
		_ambience_player.bus = "Ambience" if AudioServer.get_bus_index("Ambience") != -1 else "Master"
		_ambience_player.stream = load(ambience_audio_path)
		_ambience_player.volume_db = ambience_volume_db
		add_child(_ambience_player)
		_ambience_player.play()

func _exit_tree() -> void:
	var audio_mgr = get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("stop_ambience"):
		audio_mgr.stop_ambience(0.5)
	if _ambience_player and is_instance_valid(_ambience_player) and _ambience_player.playing:
		_ambience_player.stop()
