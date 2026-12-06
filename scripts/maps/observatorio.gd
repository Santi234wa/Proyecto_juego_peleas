extends Node2D

const KI_COLORS := {
	"goku": Color("67dbff"), "naruto": Color("ffac40"),
	"madara": Color("9983ff"), "vegetto": Color("51efee")
}
var surface := ShaderMaterial.new()
var elapsed := 0.0

func _ready() -> void:
	process_priority = 100
	surface.shader = preload("res://shaders/observatorio.gdshader")
	get_parent().material = surface
	_bind_fighters.call_deferred()

func _bind_fighters() -> void:
	var stage := get_parent().get_parent() as CombatStage
	for fighter: CharacterBase in [stage.player1, stage.player2]:
		if fighter and fighter.state_machine:
			fighter.state_machine.state_changed.connect(_on_state_changed.bind(fighter))

func _process(delta: float) -> void:
	elapsed += delta
	surface.set_shader_parameter("clock", elapsed)

func _on_state_changed(_previous: String, next: String, fighter: CharacterBase) -> void:
	if next != "Ultimate":
		return
	var background := get_parent() as Sprite2D
	var local_x := background.to_local(fighter.global_position).x
	surface.set_shader_parameter("origin", local_x / background.texture.get_width() + 0.5)
	surface.set_shader_parameter("ki", KI_COLORS.get(fighter.data.id, Color.WHITE))
	surface.set_shader_parameter("start", elapsed)
