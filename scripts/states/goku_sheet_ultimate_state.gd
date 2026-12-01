## Presentation of the supplied base-form sheet; combat rules stay in the parent.
extends "res://scripts/states/goku_ultimate_state.gd"

var sheet_actor: Sprite2D
var frames: Array[AtlasTexture] = []
var feet: Array[Vector2] = []

func enter() -> void:
	sheet_actor = null
	super.enter()
	if not _active or started_transformed:
		return
	_load_frames()
	sheet_actor = Sprite2D.new()
	sheet_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sheet_actor.z_as_relative = false
	sheet_actor.z_index = 101
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/sprites/madara/susanoo/chroma.gdshader")
	sheet_actor.material = mat
	character.get_parent().add_child(sheet_actor)
	_temp.append(sheet_actor)
	_update_sheet()

func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if _active:
		_update_sheet()

func _next(value: Phase) -> void:
	super._next(value)
	_update_sheet()

func _draw_beam() -> void:
	if not is_instance_valid(sheet_actor):
		super._draw_beam()
		return
	var sound := character.get_node_or_null("SFX/KiShoot") as AudioStreamPlayer2D
	if sound and sound.stream:
		sound.play()
	_ring_world(character.global_position + Vector2(_dir * 56, -8), 4.2, 0.32)
	_ring_world(_rival.global_position, 7.5, 0.45)
	_spawn_electric_arcs(_rival.global_position, 54.0, beam_core_color, 6)
	_burst_at(_rival.global_position)
	_manga_impact_frame(0.11, beam_color)
	_shake_camera(8.5, 0.38)

func _update_sheet() -> void:
	if not _active or not is_instance_valid(sheet_actor):
		return
	_sprite.hide()
	var index := 0
	match phase:
		Phase.RUSH: index = 1
		Phase.STRIKE: index = 2 if elapsed < 0.10 else 3
		Phase.VANISH: index = 4 if elapsed < 0.04 else 5
		Phase.CHARGE: index = 6 + mini(4, int(elapsed / 0.096))
		Phase.BEAM: index = 11 if elapsed < 0.06 else (12 if elapsed < 0.54 else 13)
		Phase.RECOVERY: index = 13
	sheet_actor.texture = frames[index]
	sheet_actor.offset = frames[index].region.size * 0.5 - feet[index]
	sheet_actor.global_position = character.global_position + Vector2(0, 66)
	sheet_actor.scale = Vector2(_dir * 1.15, 1.15)

func _load_frames() -> void:
	if not frames.is_empty():
		return
	var sheet := preload("res://assets/sprites/goku/ultimate/source.webp")
	var regions := [Rect2(5,27,155,113), Rect2(165,27,175,113), Rect2(340,27,150,113), Rect2(20,164,105,120), Rect2(150,164,110,120), Rect2(285,164,225,120), Rect2(10,310,125,114), Rect2(145,310,115,114), Rect2(290,302,130,122), Rect2(440,302,145,122), Rect2(600,302,160,122), Rect2(150,447,130,129), Rect2(280,443,525,133), Rect2(805,443,115,133)]
	feet.assign([Vector2(75,109), Vector2(95,109), Vector2(65,109), Vector2(45,117), Vector2(60,117), Vector2(155,117), Vector2(65,110), Vector2(60,110), Vector2(65,118), Vector2(65,118), Vector2(65,118), Vector2(65,126), Vector2(75,130), Vector2(65,130)])
	for region in regions:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = region
		frames.append(atlas)

func _exit_tree() -> void:
	_release()
	if _active:
		_cleanup()
