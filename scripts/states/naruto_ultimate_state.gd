## Clones are visual actors only; all damage goes through the captured fighter.
extends "res://scripts/states/goku_ultimate_state.gd"

var clones: Array[AnimatedSprite2D] = []
var rasengan: Node2D
var orb_start := Vector2.ZERO
var art: Sprite2D
var sheet_poses: Array[AtlasTexture] = []
var sheet_anchors: Array[Vector2] = []
var landed := false
var _charge_fx := 0.0

func enter() -> void:
	super.enter()
	if not _active:
		return
	ultimate_name = "Ráfaga de clones: Rasengan"
	character.set_facing(_dir > 0)
	beam_color = Color("4bcaff")
	beam_core_color = Color("e8fcff")
	clones.clear()
	rasengan = null
	landed = false
	_load_sheet()
	art = null
	art = _sheet_sprite(0)
	_sprite.hide()
	_update_art()

func physics_update(delta: float) -> void:
	elapsed += delta
	_update_art()
	character.velocity.x = 0
	if captured or character.is_on_floor():
		character.velocity.y = 0
	else:
		character.velocity.y += 980 * delta
	if captured and (not is_instance_valid(_rival) or _rival.current_health <= 0):
		_release()
		state_machine.transition_to("Idle")
		return
	match phase:
		Phase.START:
			if elapsed >= 0.14:
				_next(Phase.RUSH)
		Phase.RUSH:
			character.velocity.x = _dir * 500
			if _contact():
				_confirm()
			elif elapsed >= 0.18:
				character.velocity.x = 0
				_next(Phase.RECOVERY)
		Phase.STRIKE:
			if elapsed >= 0.24:
				if not _cinematic_hit(6):
					return
				_clone_attack(1, "kick")
				_next(Phase.VANISH)
		Phase.VANISH:
			if elapsed >= 0.26:
				if not _cinematic_hit(6):
					return
				_dismiss_clones()
				character.play_animation("punch_2")
				_create_rasengan()
				_next(Phase.CHARGE)
		Phase.CHARGE:
			_charge_fx += delta
			if _charge_fx >= 0.09:
				_charge_fx = 0.0
				_spawn_electric_arcs(character.global_position + Vector2(_dir * 20.0, -8.0), 34.0, beam_color, 2)
			if is_instance_valid(rasengan):
				rasengan.visible = false
				rasengan.scale = Vector2.ONE * lerpf(0.35, 1.0, minf(elapsed / 0.32, 1))
				rasengan.rotation += delta * 12
			if elapsed >= 0.32:
				var destination: Vector2 = _rival.global_position - Vector2(_dir * 65, 0)
				character.move_and_collide(Vector2(destination.x - character.global_position.x, 0))
				character.play_animation("punch_1")
				orb_start = character.global_position + Vector2(_dir * 45, -8)
				_next(Phase.BEAM)
		Phase.BEAM:
			if is_instance_valid(rasengan):
				rasengan.visible = true
				rasengan.global_position = orb_start.lerp(_rival.global_position, minf(elapsed / 0.18, 1))
				rasengan.rotation += delta * 18
			if elapsed >= 0.18:
				landed = true
				var impact: Vector2 = _rival.global_position
				_release()
				_damage_without_energy(20)
				_rival.apply_knockback(Vector2(_dir * 440, -170))
				_ring_world(impact, 7.5, 0.38)
				_ring_world(impact, 10.5, 0.55)
				_burst_at(impact)
				_spawn_electric_arcs(impact, 58.0, beam_core_color, 6)
				_spawn_ground_debris(impact + Vector2(0, 32), _dir, Color("76d5ff"), 8)
				_manga_impact_frame(0.12, beam_color)
				_shake_camera(8.5, 0.30)
				_dramatic_ko_check(_rival)
				if is_instance_valid(rasengan):
					# The base-form impact frame already contains the chakra explosion.
					rasengan.visible = false
					_tween().tween_property(rasengan, "scale", Vector2.ONE * 2.5, 0.18)
					_tween().tween_property(rasengan, "modulate:a", 0.0, 0.22)
				character.invulnerable = false
				_next(Phase.RECOVERY)
		Phase.RECOVERY:
			if elapsed >= 0.38:
				state_machine.transition_to("Idle")

func _on_confirmed_cutin() -> void:
	var accent := Color("ffd23f") if started_transformed else Color("ff9d2e")
	_play_manga_cutin("res://assets/ui/ultimates/cutin_naruto.jpg", "RÁFAGA DE CLONES: RASENGAN", accent, 0.50, 1.24)

func _confirm() -> void:
	super._confirm()
	if not captured:
		return
	character.play_animation("idle")
	for i in range(2):
		var clone := AnimatedSprite2D.new()
		clone.sprite_frames = _sprite.sprite_frames
		clone.scale = _sprite.global_scale
		clone.flip_h = _dir < 0
		clone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clone.z_index = 101
		character.get_parent().add_child(clone)
		var position: Vector2 = _rival.global_position + (Vector2(_dir * 80, 0) if i == 0 else Vector2(-_dir * 30, -95))
		var ray := PhysicsRayQueryParameters2D.create(character.global_position, position, 1)
		ray.exclude = [character.get_rid(), _rival.get_rid()]
		if not character.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			position = character.global_position + Vector2(0, -65 - i * 65)
		clone.global_position = position
		clone.flip_h = position.x > _rival.global_position.x
		_temp.append(clone)
		clones.append(clone)
		_smoke(position)
		clone.play(_animation("idle"))
		var frames := SpriteFrames.new()
		for entry in [["idle", 4], ["punch_2", 5], ["kick", 6]]:
			frames.add_animation(entry[0])
			frames.add_frame(entry[0], sheet_poses[entry[1]])
		clone.sprite_frames = frames
		clone.material = _sheet_material()
		clone.scale = Vector2.ONE
		clone.global_position.y += 60
		clone.play("idle")
		clone.offset = sheet_poses[4].region.size * 0.5 - sheet_anchors[4]
	_clone_attack(0, "punch_2")

func _animation(base: String) -> StringName:
	return StringName(base) if _sprite.sprite_frames.has_animation(base) else &"idle"

func _clone_attack(index: int, animation: String) -> void:
	if index < clones.size() and is_instance_valid(clones[index]):
		clones[index].play(_animation(animation))
		clones[index].speed_scale = 1.35
		var frame := 6 if animation == "kick" else 5
		clones[index].offset = sheet_poses[frame].region.size * 0.5 - sheet_anchors[frame]

func _damage_without_energy(amount: float) -> void:
	var before: float = _rival.current_energy
	_rival.take_damage(amount, character)
	_rival.current_energy = before
	_rival.energy_changed.emit(before, _rival.data.max_energy)

func _cinematic_hit(amount: float) -> bool:
	_rival.invulnerable = rival_invulnerable
	_damage_without_energy(amount)
	_ring_world(_rival.global_position, 2.8, 0.18)
	_spawn_electric_arcs(_rival.global_position, 32.0, Color("ffae42"), 3)
	_shake_camera(3.5, 0.12)
	if _rival.current_health <= 0:
		_release()
		_dismiss_clones()
		character.invulnerable = false
		_next(Phase.RECOVERY)
		return false
	_rival.invulnerable = true
	_rival.velocity = Vector2.ZERO
	return true

func _dismiss_clones() -> void:
	for clone in clones:
		if is_instance_valid(clone):
			_smoke(clone.global_position)
			clone.hide()

func _smoke(position: Vector2) -> void:
	var puff := _sheet_sprite(7)
	puff.global_position = position
	puff.scale = Vector2.ONE * 0.8
	_tween().tween_property(puff, "scale", Vector2.ONE * 1.3, 0.24)
	_tween().tween_property(puff, "modulate:a", 0, 0.24)

func _create_rasengan() -> void:
	rasengan = Node2D.new()
	rasengan.visible = false
	character.get_parent().add_child(rasengan)
	rasengan.global_position = character.global_position + Vector2(_dir * 45, -8)
	rasengan.z_index = 103
	_temp.append(rasengan)
	var orb := _sheet_sprite(9)
	# Ownership transfers to the orb container; cleanup must free it only once.
	_temp.erase(orb)
	orb.reparent(rasengan)
	orb.position = Vector2.ZERO
	orb.offset = Vector2.ZERO
	orb.scale = Vector2.ONE * 0.38
	var sound := character.get_node_or_null("SFX/KiShoot") as AudioStreamPlayer2D
	if sound and sound.stream:
		sound.play()

func _exit_tree() -> void:
	_release()
	if _active:
		_cleanup()

func _sheet_material() -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://assets/sprites/madara/susanoo/chroma.gdshader")
	return result

func _load_sheet() -> void:
	if not sheet_poses.is_empty():
		return
	var sheet := preload("res://assets/sprites/naruto/ultimate/source.webp")
	var regions := [Rect2(40,40,145,128), Rect2(195,40,150,128), Rect2(350,40,130,128), Rect2(515,40,110,128), Rect2(40,210,110,130), Rect2(230,205,165,135), Rect2(395,200,165,125), Rect2(425,328,95,78), Rect2(380,408,133,130), Rect2(535,408,145,130), Rect2(710,408,160,130), Rect2(430,538,250,149), Rect2(695,550,135,137), Rect2(860,550,130,137)]
	sheet_anchors.assign([Vector2(65,123), Vector2(65,123), Vector2(65,123), Vector2(60,123), Vector2(55,123), Vector2(75,128), Vector2(65,110), Vector2(47,39), Vector2(65,122), Vector2(72,65), Vector2(65,122), Vector2(100,142), Vector2(65,132), Vector2(65,132)])
	for region in regions:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = region
		sheet_poses.append(atlas)

func _sheet_sprite(index: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = sheet_poses[index]
	sprite.offset = sheet_poses[index].region.size * 0.5 - sheet_anchors[index]
	sprite.material = _sheet_material()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_as_relative = false
	sprite.z_index = 103
	character.get_parent().add_child(sprite)
	_temp.append(sprite)
	return sprite

func _update_art() -> void:
	if not is_instance_valid(art):
		return
	var index := 0
	match phase:
		Phase.RUSH: index = 1
		Phase.STRIKE: index = 2
		Phase.VANISH: index = 3
		Phase.CHARGE: index = 8
		Phase.BEAM: index = 10
		Phase.RECOVERY: index = 11 if landed and elapsed < 0.16 else (12 if elapsed < 0.26 else 13)
	art.texture = sheet_poses[index]
	art.offset = sheet_poses[index].region.size * 0.5 - sheet_anchors[index]
	art.global_position = character.global_position + Vector2(0, 60)
	art.scale = Vector2(_dir, 1)

func _next(value: Phase) -> void:
	super._next(value)
	_update_art()
	if is_instance_valid(rasengan):
		if value == Phase.BEAM:
			rasengan.global_position = orb_start
			rasengan.visible = true
		elif value == Phase.CHARGE:
			rasengan.visible = false
