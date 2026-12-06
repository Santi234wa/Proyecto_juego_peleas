extends Dummy
## Definitive Eco Inestable entity using bespoke 64x80 pixel-art strips and void energy shader.

const SPRITE_CELL := Vector2i(64, 80)
const SPRITE_SCALE := Vector2(2.15, 2.15)
const SPRITE_GROUND_OFFSET_Y := -14.0

var clock := 0.0
var strike_delay := 0.0
var reacting := 0.0
var _echo_material: ShaderMaterial
var _dissolve_started := false

func _ready() -> void:
	super._ready()
	var sprite := get_node("AnimatedSprite2D") as AnimatedSprite2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = _build_echo_frames()
	sprite.scale = SPRITE_SCALE
	sprite.position = Vector2(0.0, SPRITE_GROUND_OFFSET_Y)

	_echo_material = ShaderMaterial.new()
	_echo_material.shader = preload("res://shaders/unstable_echo.gdshader")
	_echo_material.set_shader_parameter("instability", 0.35)
	_echo_material.set_shader_parameter("hit_glitch", 0.0)
	_echo_material.set_shader_parameter("energy_pulse", 1.0)
	sprite.material = _echo_material
	sprite.play("idle")

	for path in ["CollisionShape2D", "Hurtbox/CollisionShape2D"]:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(48, 126)
		get_node(path).shape = shape

	data = data.duplicate()
	data.display_name = "Eco Inestable"

func _build_echo_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var specs := [
		["idle", "res://assets/sprites/story_echo/idle.png", 6, 8.0, true],
		["walk", "res://assets/sprites/story_echo/walk.png", 8, 10.5, true],
		["attack", "res://assets/sprites/story_echo/attack.png", 6, 12.0, false],
		["hurt", "res://assets/sprites/story_echo/hurt.png", 3, 12.0, false],
		["dissolve", "res://assets/sprites/story_echo/dissolve.png", 8, 11.0, false],
	]
	for spec in specs:
		var anim_name: String = spec[0]
		var strip_tex: Texture2D = load(spec[1])
		var frame_count: int = spec[2]
		var fps: float = spec[3]
		var loops: bool = spec[4]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, fps)
		sf.set_animation_loop(anim_name, loops)
		if strip_tex:
			for i in range(frame_count):
				var atlas := AtlasTexture.new()
				atlas.atlas = strip_tex
				atlas.region = Rect2(i * SPRITE_CELL.x, 0, SPRITE_CELL.x, SPRITE_CELL.y)
				sf.add_frame(anim_name, atlas)
	return sf

func _physics_process(delta: float) -> void:
	if _is_defeated:
		velocity = Vector2.ZERO
		_trigger_dissolve()
		return
	clock += delta
	strike_delay = maxf(0.0, strike_delay - delta)
	reacting = maxf(0.0, reacting - delta)
	if _echo_material:
		_echo_material.set_shader_parameter("hit_glitch", clampf(reacting / 0.25, 0.0, 1.0))
		_echo_material.set_shader_parameter("instability", 0.35 + (0.45 if strike_delay > 0.65 else 0.0))

	var rival := get_opponent() as CharacterBase
	var sprite := get_node("AnimatedSprite2D") as AnimatedSprite2D
	var distance := rival.global_position.x - global_position.x if rival else 0.0
	sprite.flip_h = distance < 0.0

	velocity.y += GRAVITY * delta
	velocity.x = signf(distance) * 95.0 if absf(distance) > 112.0 and reacting == 0.0 else 0.0

	if reacting > 0.0:
		play_animation("hurt")
	elif strike_delay > 0.65:
		play_animation("attack")
	else:
		play_animation("walk" if velocity.x != 0.0 else "idle")

	if rival and absf(distance) < 126.0 and strike_delay == 0.0 and reacting == 0.0:
		strike_delay = 1.25
		if absf(rival.global_position.y - global_position.y) < 85.0:
			rival.take_damage(6, self)

	move_and_slide()
	_resolve_body_contact(global_position.x - velocity.x * delta)

func take_damage(amount: float, attacker: Node = null) -> void:
	super.take_damage(amount, attacker)
	if _is_defeated:
		_trigger_dissolve()

func _flash_hit() -> void:
	reacting = 0.25
	if _echo_material:
		_echo_material.set_shader_parameter("hit_glitch", 1.0)
	if _is_defeated:
		_trigger_dissolve()

func _trigger_dissolve() -> void:
	if _dissolve_started:
		return
	_dissolve_started = true
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("dissolve"):
		sprite.play("dissolve")
	if _echo_material:
		_echo_material.set_shader_parameter("instability", 1.0)
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
