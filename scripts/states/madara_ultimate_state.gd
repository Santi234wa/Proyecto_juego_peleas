## Single spatial hit, interruptible startup, no forced transformation or capture.
extends UltimateState

const STARTUP := 0.48
const SWING := 0.30
const RECOVERY := 0.55
const LENGTH := 245.0
var elapsed := 0.0
var struck := false
var guardian: Node2D
var susanoo_sprite: Sprite2D
var poses: Array[AtlasTexture] = []
var anchors: Array[Vector2] = []
var old_speed := 1.0

func enter() -> void:
	_sprite = character.get_node("AnimatedSprite2D")
	_sprite_pos0 = _sprite.position
	_sprite_scale0 = _sprite.scale
	old_speed = _sprite.speed_scale
	_z0 = character.z_index
	_cam = get_viewport().get_camera_2d()
	if _cam:
		_cam_zoom0 = _cam.zoom
	_active = true
	if not character.begin_ultimate():
		state_machine.transition_to("Idle")
		return
	character.invulnerable = false
	character.velocity = Vector2.ZERO
	_dir = 1.0 if character.is_facing_right else -1.0
	character.set_facing(_dir > 0)
	_rival = _get_rival()
	elapsed = 0.0
	struck = false
	ultimate_name = "Susanoo: corte de sentencia"
	beam_color = Color("76b9ff")
	beam_core_color = Color("e9faff")
	character.play_animation("fireball")
	_sprite.speed_scale = 0.6
	_build_guardian()
	_update_pose(0)

func physics_update(delta: float) -> void:
	var previous := elapsed
	elapsed += delta
	character.velocity.x = 0
	if not character.is_on_floor():
		character.velocity.y += 980 * delta
	else:
		character.velocity.y = 0
	_update_pose(elapsed)
	if elapsed >= STARTUP and previous < STARTUP + SWING:
		# Sample the swept blade so a low frame rate cannot skip an opponent.
		var first := clampf((previous - STARTUP) / SWING, 0, 1)
		var last := clampf((elapsed - STARTUP) / SWING, 0, 1)
		for i in range(9):
			if not struck:
				_try_hit(lerpf(-1.05, 0.65, lerpf(first, last, i / 8.0)))
	if previous < STARTUP + SWING and elapsed >= STARTUP + SWING and character.is_on_floor():
		_ground_crack()
	if elapsed >= STARTUP + SWING + RECOVERY:
		state_machine.transition_to("Idle")

func _update_pose(time: float) -> void:
	if not is_instance_valid(guardian):
		return
	guardian.global_position = character.global_position + Vector2(-20 * _dir, 60)
	guardian.scale = Vector2(_dir * 1.65, 1.65)
	var pose := 0
	if time < STARTUP:
		pose = mini(2, int(time / 0.16))
	elif time < STARTUP + SWING:
		pose = 3 + mini(2, int((time - STARTUP) / (SWING / 3.0)))
	else:
		pose = 6 if time < STARTUP + SWING + 0.22 else 0
	susanoo_sprite.texture = poses[pose]
	susanoo_sprite.offset = poses[pose].region.size * 0.5 - anchors[pose]
	guardian.modulate.a = minf(time / 0.12, 0.95)
	if time > STARTUP + SWING + 0.20:
		guardian.modulate.a *= maxf(0, 1.0 - (time - STARTUP - SWING - 0.20) / (RECOVERY - 0.20))

func _try_hit(angle: float) -> void:
	if not is_instance_valid(_rival) or _rival.current_health <= 0 or _rival.invulnerable:
		return
	var origin: Vector2 = character.global_position + Vector2(38 * _dir, -92)
	var ray := PhysicsRayQueryParameters2D.create(origin, _rival.global_position, 1)
	ray.exclude = [character.get_rid(), _rival.get_rid()]
	if not character.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return
	var direction := Vector2(cos(angle) * _dir, sin(angle))
	var shape := RectangleShape2D.new()
	shape.size = Vector2(LENGTH, 24)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(direction.angle(), origin + direction * LENGTH * 0.5)
	query.collision_mask = 16
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in character.get_world_2d().direct_space_state.intersect_shape(query):
		if _rival.is_ancestor_of(hit.collider):
			struck = true
			var blocked: bool = _rival.is_blocked
			_rival.take_damage(40.0, character)
			_rival.apply_knockback(Vector2(_dir * (100 if blocked else 420), 0 if blocked else -120))
			_ring_world(_rival.global_position, 2.0 if blocked else 5.0, 0.25)
			_shake_camera(2.0 if blocked else 6.0, 0.20)
			if not blocked:
				_flash(0.10)
			var sound := character.get_node_or_null("SFX/Hit") as AudioStreamPlayer2D
			if sound and sound.stream:
				sound.play()
			return

func _polygon(parent: Node2D, points: Array, color: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array(points)
	p.color = color
	parent.add_child(p)
	var edge := Line2D.new()
	edge.points = p.polygon
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Color("8cd9ff")
	parent.add_child(edge)

func _ground_crack() -> void:
	var crack := Line2D.new()
	crack.width = 3
	crack.default_color = Color("86bfff")
	var start: Vector2 = character.global_position + Vector2(70 * _dir, 60)
	for i in range(8):
		crack.add_point(start + Vector2(i * 24 * _dir, -5 if i % 2 else 0))
	character.get_parent().add_child(crack)
	_temp.append(crack)
	_tween().tween_property(crack, "modulate:a", 0.0, 0.45)

func _build_guardian() -> void:
	guardian = Node2D.new()
	guardian.z_as_relative = false
	guardian.z_index = 95
	character.z_index = 100
	character.get_parent().add_child(guardian)
	_temp.append(guardian)
	susanoo_sprite = Sprite2D.new()
	susanoo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/sprites/madara/susanoo/chroma.gdshader")
	susanoo_sprite.material = material
	guardian.add_child(susanoo_sprite)
	if poses.is_empty():
		var sheet := preload("res://assets/sprites/madara/susanoo/source.webp")
		# Hand-aligned feet, including the different widths of the slash poses.
		var regions := [Rect2(0, 0, 190, 180), Rect2(190, 0, 195, 180), Rect2(0, 180, 195, 170), Rect2(195, 180, 225, 170), Rect2(420, 180, 220, 170), Rect2(640, 180, 210, 170), Rect2(850, 180, 174, 170)]
		anchors.assign([Vector2(80, 174), Vector2(85, 174), Vector2(90, 164), Vector2(80, 164), Vector2(75, 164), Vector2(70, 164), Vector2(85, 164)])
		for region in regions:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = region
			poses.append(atlas)

func exit() -> void:
	if is_instance_valid(_sprite):
		_sprite.speed_scale = old_speed
	super.exit()

func _exit_tree() -> void:
	if _active:
		_cleanup()
