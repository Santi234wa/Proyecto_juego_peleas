## Reuses contact/capture cleanup from Goku, but never its teleport or beam sequence.
extends "res://scripts/states/goku_ultimate_state.gd"

const REACH := 205.0
var blade: Node2D
var blade_length := 0.0
var art: Sprite2D
var poses: Array[AtlasTexture] = []
var anchors: Array[Vector2] = []
var did_cut := false
var _strike_fx_timer := 0.0

func enter() -> void:
	super.enter()
	if not _active:
		return
	ultimate_name = "Espada espiritual: ejecución"
	character.set_facing(_dir > 0)
	beam_color = Color("66dbff")
	beam_core_color = Color("f1ffff")
	blade_length = 0.0
	character.play_animation("punch_1")
	_sprite.speed_scale = 0.65
	blade = Node2D.new()
	blade.z_index = 101
	character.get_parent().add_child(blade)
	_temp.append(blade)
	_build_art()
	did_cut = false
	_strike_fx_timer = 0.0
	_sprite.hide()
	_update_blade(12.0, 0.0)
	_update_art()

func physics_update(delta: float) -> void:
	elapsed += delta
	_update_art()
	character.velocity.x = 0.0
	if captured or character.is_on_floor():
		character.velocity.y = 0.0
	else:
		character.velocity.y += 980.0 * delta
	if captured and (not is_instance_valid(_rival) or _rival.current_health <= 0.0):
		state_machine.transition_to("Idle")
		return
	match phase:
		Phase.START:
			_update_blade(lerpf(12, 42, minf(elapsed / 0.24, 1)), 0)
			if elapsed >= 0.24:
				_sprite.speed_scale = sprite_speed
				character.play_animation("energy_attack")
				_next(Phase.RUSH)
		Phase.RUSH:
			_update_blade(lerpf(42, REACH, minf(elapsed / 0.12, 1)), 0)
			if _contact():
				_confirm()
			elif elapsed >= 0.22:
				_next(Phase.RECOVERY)
		Phase.STRIKE:
			_update_blade(REACH, 0)
			_strike_fx_timer += delta
			if _strike_fx_timer >= 0.06 and is_instance_valid(_rival):
				_strike_fx_timer = 0.0
				_spawn_electric_arcs(_rival.global_position, 38.0, beam_core_color, 3)
			if elapsed >= 0.18:
				character.play_animation("punch_1")
				_next(Phase.BEAM)
		Phase.BEAM:
			_update_blade(REACH, -1.15 * minf(elapsed / 0.20, 1.0))
			if elapsed >= 0.12:
				_finish_cut()
		Phase.RECOVERY:
			pass
			if elapsed >= 0.40:
				state_machine.transition_to("Idle")

func _update_blade(length: float, angle: float) -> void:
	if not is_instance_valid(blade):
		return
	blade_length = length
	blade.global_position = character.global_position + Vector2(_dir * 24, -12)
	blade.scale = Vector2(_dir, 1)
	blade.rotation = angle * _dir

func _contact() -> bool:
	if not is_instance_valid(_rival) or _rival.current_health <= 0 or _rival.invulnerable:
		return false
	var origin: Vector2 = character.global_position + Vector2(_dir * 24, -12)
	var ray := PhysicsRayQueryParameters2D.create(origin, _rival.global_position, 1)
	ray.exclude = [character.get_rid(), _rival.get_rid()]
	if not character.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(1, blade_length), 24)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0, origin + Vector2(_dir * blade_length * 0.5, 0))
	query.collision_mask = 16
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in character.get_world_2d().direct_space_state.intersect_shape(query):
		if _rival.is_ancestor_of(hit.collider):
			return true
	return false

func _on_confirmed_cutin() -> void:
	_play_manga_cutin("res://assets/ui/ultimates/cutin_vegetto.jpg", "ESPADA ESPIRITUAL: EJECUCIÓN", Color("33d6ff"), 0.50, 1.26)

func _confirm() -> void:
	super._confirm()
	if captured:
		character.play_animation("energy_attack")
		_sprite.set_frame_and_progress(mini(2, _sprite.sprite_frames.get_frame_count(_sprite.animation) - 1), 0.0)
		_sprite.pause()

func _finish_cut() -> void:
	var sound := character.get_node_or_null("SFX/Hit") as AudioStreamPlayer2D
	if sound and sound.stream:
		sound.play()
	did_cut = true
	var impact: Vector2 = _rival.global_position
	_release()
	var energy_before: float = _rival.current_energy
	_rival.take_damage(32.0, character)
	_rival.current_energy = energy_before
	_rival.energy_changed.emit(energy_before, _rival.data.max_energy)
	_rival.apply_knockback(Vector2(_dir * 400, -260))
	_spawn_slash_arc(character.global_position + Vector2(_dir * 24.0, -12.0), _dir, 215.0, 0.25, -1.25, Color(0.20, 0.84, 1.0, 0.72), Color("f1ffff"), 0.24)
	_ring_world(impact, 6.5, 0.32)
	_ring_world(impact, 9.5, 0.48)
	_burst_at(impact)
	_spawn_electric_arcs(impact, 62.0, beam_core_color, 6)
	_manga_impact_frame(0.12, beam_color)
	_shake_camera(8.5, 0.28)
	_dramatic_ko_check(_rival)
	character.invulnerable = false
	_next(Phase.RECOVERY)

func _exit_tree() -> void:
	_release()
	if _active:
		_cleanup()

func _build_art() -> void:
	art = Sprite2D.new()
	art.z_as_relative = false
	art.z_index = 101
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://assets/sprites/madara/susanoo/chroma.gdshader")
	art.material = shader_material
	character.get_parent().add_child(art)
	_temp.append(art)
	if poses.is_empty():
		var sheet := preload("res://assets/sprites/vegetto/ultimate/source.png")
		var regions := [Rect2(0,30,100,138), Rect2(200,30,105,138), Rect2(305,30,115,138), Rect2(420,30,105,138), Rect2(525,30,215,138), Rect2(120,205,225,138), Rect2(345,205,350,138), Rect2(695,205,329,138), Rect2(200,374,170,145), Rect2(370,344,150,175), Rect2(520,344,145,175), Rect2(665,344,165,175), Rect2(730,550,100,137), Rect2(830,550,100,137)]
		anchors.assign([Vector2(50,134), Vector2(55,134), Vector2(55,134), Vector2(55,134), Vector2(55,134), Vector2(60,134), Vector2(65,134), Vector2(65,134), Vector2(55,141), Vector2(65,171), Vector2(55,171), Vector2(60,171), Vector2(50,134), Vector2(50,134)])
		for region in regions:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = region
			poses.append(atlas)

func _update_art() -> void:
	if not is_instance_valid(art):
		return
	var frame := 0
	match phase:
		Phase.START: frame = mini(4, int(elapsed / 0.048))
		Phase.RUSH: frame = 5 + mini(2, int(elapsed / 0.06))
		Phase.STRIKE: frame = 7
		Phase.BEAM: frame = 8 + mini(1, int(elapsed / 0.06))
		Phase.RECOVERY:
			frame = 10 + mini(1, int(elapsed / 0.10)) if did_cut and elapsed < 0.20 else 12 + mini(1, int(elapsed / 0.20))
	art.texture = poses[frame]
	art.offset = poses[frame].region.size * 0.5 - anchors[frame]
	art.scale = Vector2(_dir, 1)
	art.global_position = character.global_position + Vector2(0, 65)
