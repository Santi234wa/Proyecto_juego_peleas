## Iluminación del plano de combate, dibujada entre el escenario y los personajes.
extends Node2D

var stage: CombatStage
var floor_y: float
var focus := 0.0
var focus_target := 0.0
var bodies: Array[CollisionShape2D] = []

func _ready() -> void:
	stage = get_parent() as CombatStage
	var ground := stage.get_node("Ground/CollisionShape2D") as CollisionShape2D
	floor_y = to_local(ground.to_global(Vector2(0, ground.shape.get_rect().position.y))).y
	for fighter in [stage.player1, stage.player2]:
		bodies.append(fighter.get_node("CollisionShape2D") as CollisionShape2D)
		fighter.state_machine.state_changed.connect(_on_state_changed)
		var sprite := fighter.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite:
			sprite.self_modulate *= stage.fighter_light

func _on_state_changed(previous: String, next: String) -> void:
	if previous != "Ultimate" and next != "Ultimate":
		return
	focus_target = 0.0
	for fighter in [stage.player1, stage.player2]:
		if fighter.state_machine.current_state.name == "Ultimate":
			focus_target = 0.22

func _process(delta: float) -> void:
	focus = move_toward(focus, focus_target, delta * 1.35)
	queue_redraw()

func _draw() -> void:
	if focus > 0:
		var visible_world := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		draw_rect(visible_world, Color(0.08, 0.05, 0.16, focus))
	for body in bodies:
		if not is_instance_valid(body) or not body.is_visible_in_tree():
			continue
		var rect := body.shape.get_rect()
		var feet := to_local(body.to_global(Vector2(rect.get_center().x, rect.end.y)))
		var lift := clampf((floor_y - feet.y) / 210.0, 0.0, 1.0)
		var radius := lerpf(27, 13, lift)
		draw_set_transform(Vector2(roundf(feet.x), floor_y), 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, radius, Color(0.09, 0.05, 0.14, lerpf(0.36, 0.12, lift)))
		draw_circle(Vector2.ZERO, radius * 0.60, Color(0.09, 0.05, 0.14, 0.22 * (1.0 - lift)))
	draw_set_transform(Vector2.ZERO)
