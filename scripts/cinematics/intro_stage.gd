extends Node2D
## Definitive 24-second polished opening for DRAGON BALL: ECOS.
## Preserves all 8 core beats with live map ambience shaders, Goku base vs Madara,
## 3-phase power collision, curved white flash, progressive Shenlong, and seamless menu handoff.

const VIEW_W := 1152.0
const VIEW_H := 648.0
const TOP_BAR_H := 54.0
const BOT_BAR_Y := 585.0
const CENTER := Vector2(VIEW_W * 0.5, VIEW_H * 0.5)
const FIGHT_GROUND_Y := 558.0
const FIGHTER_SCALE := 4.55

const GOLD := Color("ffd23f")
const ORANGE := Color("ff8c28")
const CYAN := Color("4de2ff")
const CRIMSON := Color("ff3158")
const PURPLE := Color("a85cff")
const INK := Color("07050c")

const SHADER_ANIME_FX := preload("res://shaders/intro_anime_fx.gdshader")
const SHADER_RIFT_FX := preload("res://shaders/intro_rift_fx.gdshader")
const SHADER_LOGO_FX := preload("res://shaders/intro_logo_fx.gdshader")
const SHADER_AURA := preload("res://shaders/intro_ki_aura.gdshader")
const SHADER_DRAGON_BALL := preload("res://shaders/intro_dragon_ball.gdshader")
const SHADER_RADAR := preload("res://shaders/intro_radar.gdshader")
const SHADER_SHENLONG := preload("res://shaders/intro_shenlong.gdshader")
const SHADER_BEAM_STRUGGLE := preload("res://shaders/intro_beam_struggle_fx.gdshader")

const SHADER_VALLEY_WATER := preload("res://shaders/valley_water.gdshader")
const SHADER_VALLEY_TREES := preload("res://shaders/valley_trees.gdshader")
const SHADER_VALLEY_CLOUDS := preload("res://shaders/valley_clouds.gdshader")
const SHADER_TORNEO_SWAY := preload("res://shaders/torneo_wind_sway.gdshader")
const SHADER_DIM_ENERGY := preload("res://shaders/dimension_energy.gdshader")
const ATTACK_IMPORT := preload("res://scripts/characters/attack_animation_import.gd")

var clock := 0.0:
	set(value):
		clock = value
		if _ready_done:
			_apply_clock()
var skip_progress := 0.0:
	set(value):
		skip_progress = value
		if is_instance_valid(_bars):
			_bars.queue_redraw()
var reduced_effects := false
var post_fx_suppressed := false

# Populated dynamically by intro_cinematic.gd for viewport-exact menu logo lock.
var menu_logo_stage_center := Vector2(644.0, 69.0)
var menu_logo_stage_width := 364.0
var handoff_logo_swapped := false

var _ready_done := false
var _tex_maps: Dictionary = {}
var _tex_cutins: Dictionary = {}
var _tex_fx: Dictionary = {}
var _actors: Dictionary = {}
var _tex_shenlong: Texture2D
var _tex_climax: Texture2D
var _tex_logo: Texture2D

var _camera_rig: Node2D
var _bg_sprite: Sprite2D
var _bg_scrim: ColorRect
var _valle_fx_root: Node2D
var _valle_mats: Array[ShaderMaterial] = []
var _torneo_sway_mat: ShaderMaterial
var _dim_fx_root: Node2D
var _dim_mats: Array[ShaderMaterial] = []

var _climax_sprite: Sprite2D
var _climax_mat: ShaderMaterial
var _aura_rect: ColorRect
var _aura_mat: ShaderMaterial
var _shenlong_sprite: Sprite2D
var _shenlong_mat: ShaderMaterial
var _arena_draw: Node2D
var _panels_root: Node2D
var _panel_slots: Array[Dictionary] = []
var _dragon_ball_rect: ColorRect
var _dragon_ball_mat: ShaderMaterial
var _radar_rect: ColorRect
var _radar_mat: ShaderMaterial
var _vfx_canvas: Node2D

var _rift_fx: ColorRect
var _rift_mat: ShaderMaterial
var _post_fx: ColorRect
var _post_mat: ShaderMaterial

var _logo_group: Node2D
var _logo_shadow: Sprite2D
var _logo_main: Sprite2D
var _logo_mat: ShaderMaterial

var _bars: Node2D
var _caption_bg: ColorRect
var _caption_label: Label
var _skip_label: Label

var _arena_draw_calls: Array[Dictionary] = []
var _vfx_state: Dictionary = {}
var _bars_alpha := 1.0

func _ready() -> void:
	_load_assets()
	_build_scene_tree()
	_ready_done = true
	_apply_clock()

func set_shake_offset(offset: Vector2) -> void:
	if is_instance_valid(_camera_rig):
		_camera_rig.position = offset

func _load_assets() -> void:
	for id in ["valle_del_fin", "torneo_artes_marciales", "dimension_ecos"]:
		_tex_maps[id] = load("res://assets/maps/%s.png" % id)
	for c in ["goku", "naruto", "madara", "vegetto"]:
		_tex_cutins[c] = load("res://assets/ui/ultimates/cutin_%s.jpg" % c)
		var scene_node = load("res://scenes/characters/%s.tscn" % c).instantiate()
		var spr := scene_node.get_node("AnimatedSprite2D") as AnimatedSprite2D
		var frames := spr.sprite_frames.duplicate(true) as SpriteFrames
		scene_node.free()
		_populate_extra_animations(c, frames)
		_actors[c] = frames

	_tex_fx["kamehameha"] = _load_fx_frames("res://assets/effects/goku_kamehameha")
	_tex_fx["rasenshuriken"] = _load_fx_frames("res://assets/effects/naruto_rasenshuriken")
	_tex_fx["fireball"] = _load_fx_frames("res://assets/effects/madara_fireball")
	_tex_fx["vegetto_ki"] = _load_fx_frames("res://assets/effects/vegetto_ki")

	_tex_shenlong = load("res://assets/ui/intro/shenlong_pixel.png")
	_tex_climax = load("res://assets/ui/intro/climax_beam_struggle.png")
	_tex_logo = load("res://assets/ui/brand/ecos.png")

func _populate_extra_animations(char_id: String, frames: SpriteFrames) -> void:
	var defs: Dictionary = ATTACK_IMPORT.ANIMATIONS.get(char_id, {}).duplicate()
	if char_id == "goku":
		defs["kamehameha"] = {"path": "kamehameha", "speed": 12.0}
		defs["ssj_kamehameha"] = {"path": "ssj_kamehameha", "speed": 12.0}
		defs["hurt"] = {"path": "hurt", "speed": 12.0}
		defs["ssj_hurt"] = {"path": "ssj_hurt", "speed": 12.0}
	for anim_name in defs:
		var def: Dictionary = defs[anim_name]
		if frames.has_animation(anim_name) and not bool(def.get("replace", false)):
			continue
		if frames.has_animation(anim_name):
			frames.remove_animation(anim_name)
		var p := str(def["path"])
		var dir_path := "res://assets/sprites/%s" % p if p.begins_with("imported_animations/") else "res://assets/sprites/%s/%s" % [char_id, p]
		var files := _list_pngs(dir_path)
		if files.is_empty():
			continue
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(def.get("speed", 12.0)))
		frames.set_animation_loop(anim_name, bool(def.get("loop", false)))
		for f in files:
			var tex := load(dir_path.path_join(f)) as Texture2D
			if tex:
				frames.add_frame(anim_name, tex)

func _list_pngs(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if not d:
		return out
	d.list_dir_begin()
	var fn := d.get_next()
	while not fn.is_empty():
		if not d.current_is_dir() and fn.get_extension().to_lower() == "png":
			out.append(fn)
		fn = d.get_next()
	d.list_dir_end()
	out.sort()
	return out

func _load_fx_frames(dir_path: String) -> Array[Texture2D]:
	var arr: Array[Texture2D] = []
	for f in _list_pngs(dir_path):
		var tex := load(dir_path.path_join(f)) as Texture2D
		if tex:
			arr.append(tex)
	return arr

func _build_scene_tree() -> void:
	_camera_rig = Node2D.new()
	add_child(_camera_rig)

	_bg_sprite = Sprite2D.new()
	_bg_sprite.centered = true
	_bg_sprite.position = CENTER
	_bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_camera_rig.add_child(_bg_sprite)

	_torneo_sway_mat = ShaderMaterial.new()
	_torneo_sway_mat.shader = SHADER_TORNEO_SWAY
	_torneo_sway_mat.set_shader_parameter("wind_speed", 1.35)
	_torneo_sway_mat.set_shader_parameter("tree_sway_strength", 0.0016)
	_torneo_sway_mat.set_shader_parameter("banner_wave_strength", 0.0022)
	_torneo_sway_mat.set_shader_parameter("enable_pixel_snap", true)

	_build_valle_ambience_layers()
	_build_dimension_ambience_layers()

	_bg_scrim = ColorRect.new()
	_bg_scrim.position = Vector2(-80, -80)
	_bg_scrim.size = Vector2(VIEW_W + 160, VIEW_H + 160)
	_bg_scrim.color = Color(0.03, 0.02, 0.06, 0.0)
	_bg_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_scrim.visible = false
	_camera_rig.add_child(_bg_scrim)

	_climax_mat = ShaderMaterial.new()
	_climax_mat.shader = SHADER_BEAM_STRUGGLE
	_climax_sprite = Sprite2D.new()
	_climax_sprite.texture = _tex_climax
	_climax_sprite.material = _climax_mat
	_climax_sprite.centered = true
	_climax_sprite.position = Vector2(VIEW_W * 0.5, 320.0)
	_climax_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_climax_sprite.visible = false
	_camera_rig.add_child(_climax_sprite)

	_aura_mat = ShaderMaterial.new()
	_aura_mat.shader = SHADER_AURA
	_aura_rect = ColorRect.new()
	_aura_rect.size = Vector2(VIEW_W, VIEW_H)
	_aura_rect.material = _aura_mat
	_aura_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aura_rect.visible = false
	_camera_rig.add_child(_aura_rect)

	_shenlong_mat = ShaderMaterial.new()
	_shenlong_mat.shader = SHADER_SHENLONG
	_shenlong_sprite = Sprite2D.new()
	_shenlong_sprite.texture = _tex_shenlong
	_shenlong_sprite.material = _shenlong_mat
	_shenlong_sprite.centered = true
	_shenlong_sprite.position = Vector2(VIEW_W * 0.5, 250.0)
	_shenlong_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shenlong_sprite.visible = false
	_camera_rig.add_child(_shenlong_sprite)

	_arena_draw = Node2D.new()
	_arena_draw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arena_draw.draw.connect(_draw_arena_actors)
	_camera_rig.add_child(_arena_draw)

	_panels_root = Node2D.new()
	_camera_rig.add_child(_panels_root)
	for i in range(4):
		_panel_slots.append(_create_panel_slot())

	_dragon_ball_mat = ShaderMaterial.new()
	_dragon_ball_mat.shader = SHADER_DRAGON_BALL
	_dragon_ball_rect = ColorRect.new()
	_dragon_ball_rect.size = Vector2(260, 260)
	_dragon_ball_rect.pivot_offset = Vector2(130, 130)
	_dragon_ball_rect.material = _dragon_ball_mat
	_dragon_ball_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dragon_ball_rect.visible = false
	_camera_rig.add_child(_dragon_ball_rect)

	_radar_mat = ShaderMaterial.new()
	_radar_mat.shader = SHADER_RADAR
	_radar_rect = ColorRect.new()
	_radar_rect.size = Vector2(124, 124)
	_radar_rect.position = Vector2(982, 442)
	_radar_rect.material = _radar_mat
	_radar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_rect.visible = false
	_camera_rig.add_child(_radar_rect)

	_vfx_canvas = Node2D.new()
	_vfx_canvas.draw.connect(_draw_vfx)
	_camera_rig.add_child(_vfx_canvas)

	_rift_mat = ShaderMaterial.new()
	_rift_mat.shader = SHADER_RIFT_FX
	_rift_fx = ColorRect.new()
	_rift_fx.size = Vector2(VIEW_W, VIEW_H)
	_rift_fx.material = _rift_mat
	_rift_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rift_fx.visible = false
	add_child(_rift_fx)

	_post_mat = ShaderMaterial.new()
	_post_mat.shader = SHADER_ANIME_FX
	_post_fx = ColorRect.new()
	_post_fx.size = Vector2(VIEW_W, VIEW_H)
	_post_fx.material = _post_mat
	_post_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_post_fx)

	# Keep LogoGroup above PostFX during final menu glide so it transitions crisply without dark/post-fx tint shifts.
	_logo_group = Node2D.new()
	_logo_group.position = Vector2(VIEW_W * 0.5, 264.0)
	_logo_group.visible = false
	add_child(_logo_group)

	_logo_shadow = Sprite2D.new()
	_logo_shadow.texture = _tex_logo
	_logo_shadow.modulate = Color(0.0, 0.0, 0.0, 0.85)
	_logo_shadow.position = Vector2(7.0, 10.0)
	_logo_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo_group.add_child(_logo_shadow)

	_logo_mat = ShaderMaterial.new()
	_logo_mat.shader = SHADER_LOGO_FX
	_logo_main = Sprite2D.new()
	_logo_main.texture = _tex_logo
	_logo_main.material = _logo_mat
	_logo_main.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo_group.add_child(_logo_main)

	_bars = Node2D.new()
	_bars.draw.connect(_draw_bars)
	add_child(_bars)

	var font := _load_game_font()
	var font_var := FontVariation.new()
	font_var.base_font = font
	font_var.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.16, 1.0), Vector2.ZERO)

	_caption_bg = ColorRect.new()
	_caption_bg.position = Vector2(44, 593)
	_caption_bg.size = Vector2(430, 36)
	_caption_bg.color = Color(0.05, 0.03, 0.09, 0.72)
	_caption_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_bg.visible = false
	_bars.add_child(_caption_bg)

	_caption_label = Label.new()
	_caption_label.position = Vector2(56, 593)
	_caption_label.size = Vector2(720, 36)
	_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption_label.add_theme_font_override("font", font_var)
	_caption_label.add_theme_font_size_override("font_size", 18)
	_caption_label.add_theme_color_override("font_color", Color("ffe084"))
	_caption_label.add_theme_constant_override("outline_size", 3)
	_caption_label.add_theme_color_override("font_outline_color", Color("090512"))
	_caption_label.visible = false
	_bars.add_child(_caption_label)

	_skip_label = Label.new()
	_skip_label.text = "MANTÉN ENTER PARA OMITIR"
	_skip_label.position = Vector2(812, 601)
	_skip_label.size = Vector2(308, 28)
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_skip_label.add_theme_font_override("font", font_var)
	_skip_label.add_theme_font_size_override("font_size", 14)
	_skip_label.add_theme_color_override("font_color", Color("d8d1ea"))
	_bars.add_child(_skip_label)

func _build_valle_ambience_layers() -> void:
	var tex: Texture2D = _tex_maps.get("valle_del_fin")
	if not tex:
		return
	_valle_fx_root = Node2D.new()
	_valle_fx_root.position = -tex.get_size() * 0.5
	_valle_fx_root.visible = false
	_bg_sprite.add_child(_valle_fx_root)

	_add_localized_patch(_valle_fx_root, tex, PackedVector2Array([
		Vector2(0, 0), Vector2(1672, 0), Vector2(1672, 240), Vector2(0, 240)
	]), SHADER_VALLEY_CLOUDS, {"speed": 0.75, "sway_x": 2.5, "sway_y": 0.8}, _valle_mats)

	_add_localized_patch(_valle_fx_root, tex, PackedVector2Array([
		Vector2(200, 460), Vector2(1280, 460), Vector2(1280, 600), Vector2(200, 600)
	]), SHADER_VALLEY_TREES, {"wind_speed": 1.25, "sway_strength": 1.6}, _valle_mats)

	_add_localized_patch(_valle_fx_root, tex, PackedVector2Array([
		Vector2(410, 630), Vector2(846, 630), Vector2(864, 602),
		Vector2(1250, 602), Vector2(1233, 682), Vector2(410, 682)
	]), SHADER_VALLEY_WATER, {"waterfall": false, "strength": 0.75, "ripple_amplitude": 2.0, "mist_opacity": 0.035}, _valle_mats)

	_add_localized_patch(_valle_fx_root, tex, PackedVector2Array([
		Vector2(423, 699), Vector2(1219, 699), Vector2(1219, 748), Vector2(423, 748)
	]), SHADER_VALLEY_WATER, {"waterfall": true, "strength": 0.75, "ripple_amplitude": 2.0, "mist_opacity": 0.04}, _valle_mats)

func _build_dimension_ambience_layers() -> void:
	var tex: Texture2D = _tex_maps.get("dimension_ecos")
	if not tex:
		return
	_dim_fx_root = Node2D.new()
	_dim_fx_root.position = -tex.get_size() * 0.5
	_dim_fx_root.visible = false
	_bg_sprite.add_child(_dim_fx_root)

	_add_localized_patch(_dim_fx_root, tex, PackedVector2Array([
		Vector2(704, 0), Vector2(1000, 0), Vector2(998, 128),
		Vector2(1039, 210), Vector2(992, 289), Vector2(978, 410),
		Vector2(862, 533), Vector2(818, 508), Vector2(846, 391),
		Vector2(883, 303), Vector2(817, 269), Vector2(711, 245),
		Vector2(703, 179), Vector2(803, 130)
	]), SHADER_DIM_ENERGY, {"kind": 0, "phase": 0.0, "strength": 0.85, "pulse_frequency": 0.22}, _dim_mats)

	_add_localized_patch(_dim_fx_root, tex, PackedVector2Array([
		Vector2(96, 735), Vector2(112, 728), Vector2(270, 682), Vector2(491, 681),
		Vector2(491, 695), Vector2(270, 698), Vector2(124, 741), Vector2(121, 765), Vector2(103, 765)
	]), SHADER_DIM_ENERGY, {"kind": 2, "phase": 2.3, "strength": 0.75}, _dim_mats)

	_add_localized_patch(_dim_fx_root, tex, PackedVector2Array([
		Vector2(1070, 689), Vector2(1188, 706), Vector2(1210, 719), Vector2(1429, 751),
		Vector2(1427, 766), Vector2(1200, 733), Vector2(1179, 718), Vector2(1070, 701)
	]), SHADER_DIM_ENERGY, {"kind": 2, "phase": 4.6, "strength": 0.75}, _dim_mats)

func _add_localized_patch(parent: Node2D, tex: Texture2D, outline: PackedVector2Array, shader: Shader, params: Dictionary, mat_list: Array[ShaderMaterial]) -> void:
	var patch := Polygon2D.new()
	patch.polygon = outline
	patch.uv = outline
	patch.texture = tex
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for k in params:
		mat.set_shader_parameter(k, params[k])
	patch.material = mat
	mat_list.append(mat)
	parent.add_child(patch)

func _load_game_font() -> Font:
	return preload("res://assets/ui/brand/game_text.tres")

func _create_panel_slot() -> Dictionary:
	var holder := Node2D.new()
	holder.visible = false
	_panels_root.add_child(holder)

	var mask := Polygon2D.new()
	mask.color = Color.WHITE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	holder.add_child(mask)

	var art := Sprite2D.new()
	art.centered = true
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mask.add_child(art)

	var tint_overlay := Polygon2D.new()
	tint_overlay.color = Color(1, 1, 1, 0)
	mask.add_child(tint_overlay)

	var ink_border := Line2D.new()
	ink_border.width = 9.0
	ink_border.default_color = INK
	ink_border.closed = true
	ink_border.joint_mode = Line2D.LINE_JOINT_SHARP
	holder.add_child(ink_border)

	var accent_border := Line2D.new()
	accent_border.width = 3.2
	accent_border.default_color = GOLD
	accent_border.closed = true
	accent_border.joint_mode = Line2D.LINE_JOINT_SHARP
	holder.add_child(accent_border)

	return {
		"holder": holder,
		"mask": mask,
		"art": art,
		"flash": tint_overlay,
		"ink": ink_border,
		"accent": accent_border
	}

func _ease_out(p: float) -> float:
	var c := clampf(p, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)

func _ease_in_out(p: float) -> float:
	var c := clampf(p, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)

func _hide_all_panels() -> void:
	for slot in _panel_slots:
		slot["holder"].visible = false

func _set_panel(idx: int, poly: PackedVector2Array, tex: Texture2D, art_pos: Vector2, art_scale: Vector2, border_col: Color, overlay_col := Color(1, 1, 1, 0), tint := Color.WHITE) -> void:
	var slot := _panel_slots[idx]
	slot["holder"].visible = true
	slot["mask"].polygon = poly
	var art: Sprite2D = slot["art"]
	art.texture = tex
	art.position = art_pos
	art.scale = art_scale
	art.modulate = tint
	slot["flash"].polygon = poly
	slot["flash"].color = overlay_col
	slot["ink"].points = poly
	var accent: Line2D = slot["accent"]
	accent.points = poly
	accent.default_color = border_col

func _set_map_bg(map_id: String, zoom: float, pan := Vector2.ZERO, tint := Color.WHITE) -> void:
	var tex: Texture2D = _tex_maps.get(map_id)
	if not tex:
		return
	_bg_sprite.visible = true
	_bg_sprite.texture = tex
	var s := tex.get_size()
	var cover := maxf(VIEW_W / maxf(1.0, s.x), VIEW_H / maxf(1.0, s.y)) * 1.06
	_bg_sprite.scale = Vector2.ONE * (cover * zoom)
	_bg_sprite.position = CENTER + pan
	# Keep bg sprite at full color when unshaded map FX patches are active, applying darkness via _bg_scrim.
	var has_unshaded_patches := (map_id == "dimension_ecos")
	if has_unshaded_patches:
		_bg_sprite.modulate = Color(1.0, 1.0, 1.0, tint.a)
		var darkness := clampf(1.0 - (tint.r + tint.g + tint.b) / 3.0, 0.0, 0.92) * tint.a
		_bg_scrim.visible = darkness > 0.01
		_bg_scrim.color = Color(0.04, 0.02, 0.09, darkness)
	else:
		_bg_sprite.modulate = tint
		_bg_scrim.visible = false

	_valle_fx_root.visible = (map_id == "valle_del_fin")
	_dim_fx_root.visible = (map_id == "dimension_ecos")
	_bg_sprite.material = _torneo_sway_mat if map_id == "torneo_artes_marciales" else null

	if _valle_fx_root.visible:
		for mat in _valle_mats:
			mat.set_shader_parameter("clock", clock)
	if _dim_fx_root.visible:
		for mat in _dim_mats:
			mat.set_shader_parameter("clock", clock)

func _set_aura(show: bool, t: float, outer: Color, mid: Color, core: Color, rect: Rect2 = Rect2(0, 0, VIEW_W, VIEW_H)) -> void:
	_aura_rect.visible = show
	if not show:
		return
	_aura_rect.position = rect.position
	_aura_rect.size = rect.size
	_aura_mat.set_shader_parameter("clock", t)
	_aura_mat.set_shader_parameter("outer_color", outer)
	_aura_mat.set_shader_parameter("mid_color", mid)
	_aura_mat.set_shader_parameter("core_color", core)

func _set_dragon_ball(show: bool, center: Vector2, ball_size: float, ignition: float, t: float, alpha := 1.0) -> void:
	_dragon_ball_rect.visible = show and alpha > 0.01
	if not _dragon_ball_rect.visible:
		return
	_dragon_ball_rect.size = Vector2(ball_size, ball_size)
	_dragon_ball_rect.pivot_offset = Vector2(ball_size * 0.5, ball_size * 0.5)
	_dragon_ball_rect.position = center - Vector2(ball_size * 0.5, ball_size * 0.5)
	_dragon_ball_rect.modulate.a = clampf(alpha, 0.0, 1.0)
	_dragon_ball_mat.set_shader_parameter("clock", t)
	_dragon_ball_mat.set_shader_parameter("ignition", clampf(ignition, 0.0, 1.0))

func _add_fighter(char_id: String, anim: String, foot: Vector2, local_t: float, flip_h := false, fscale := FIGHTER_SCALE, tint := Color.WHITE, angle := 0.0, trail_color := Color(0, 0, 0, 0), trail_dir := -1.0) -> void:
	if trail_color.a > 0.01:
		for i in range(2, 0, -1):
			_arena_draw_calls.append({
				"kind": "fighter", "id": char_id, "anim": anim,
				"foot": foot + Vector2(trail_dir * float(i) * 26.0, 0.0),
				"t": maxf(0.0, local_t - float(i) * 0.045),
				"flip": flip_h, "scale": fscale,
				"tint": Color(trail_color.r, trail_color.g, trail_color.b, 0.25 / float(i)),
				"angle": angle, "shadow": false
			})
	_arena_draw_calls.append({
		"kind": "fighter", "id": char_id, "anim": anim, "foot": foot, "t": local_t,
		"flip": flip_h, "scale": fscale, "tint": tint, "angle": angle, "shadow": foot.y >= FIGHT_GROUND_Y - 120.0
	})

func _add_fx(fx_id: String, pos: Vector2, local_t: float, fx_scale: Vector2, flip_h := false, tint := Color.WHITE) -> void:
	_arena_draw_calls.append({
		"kind": "fx", "id": fx_id, "pos": pos, "t": local_t,
		"scale": fx_scale, "flip": flip_h, "tint": tint
	})

func _set_caption(text: String, alpha: float) -> void:
	var vis := not text.is_empty() and alpha > 0.02
	_caption_label.visible = vis
	_caption_bg.visible = vis
	if not vis:
		return
	_caption_label.text = text
	_caption_label.modulate.a = clampf(alpha, 0.0, 1.0)
	_caption_bg.modulate.a = clampf(alpha, 0.0, 1.0) * 0.72
	_caption_bg.size.x = minf(680.0, float(text.length()) * 11.4 + 34.0)

func _apply_clock() -> void:
	var t := clock
	_hide_all_panels()
	_bg_sprite.visible = false
	_bg_scrim.visible = false
	_valle_fx_root.visible = false
	_dim_fx_root.visible = false
	_bg_sprite.material = null
	_climax_sprite.visible = false
	_aura_rect.visible = false
	_shenlong_sprite.visible = false
	_dragon_ball_rect.visible = false
	_radar_rect.visible = false
	_logo_group.visible = false
	_rift_fx.visible = false
	_caption_label.visible = false
	_caption_bg.visible = false
	_bars_alpha = 1.0
	_skip_label.modulate.a = 1.0
	_arena_draw_calls.clear()

	var fx_speed := 0.0
	var fx_center := Vector2(0.5, 0.5)
	var fx_color := GOLD
	var fx_impact_age := 1.0
	var fx_impact_power := 0.0
	var fx_halftone := 0.10
	var fx_invert := 0.0
	var fx_white := 0.0
	var fx_vignette := 0.34
	_vfx_state = {"mode": "none", "t": t}

	if t < 3.80:
		# =====================================================================
		# SCENE 1 (0.00 - 3.80s): Dimensional Rift, Violet Energy & 4-Star Ball
		# =====================================================================
		if t < 1.50:
			var p := t / 1.50
			_set_map_bg("dimension_ecos", lerpf(1.12, 1.08, p), Vector2(sin(t * 0.8) * 3.0, cos(t * 0.6) * 2.0), Color(0.22 + p * 0.24, 0.16 + p * 0.18, 0.34 + p * 0.34))
			var pulse := 0.12 + 0.10 * sin(t * 6.0) + smoothstep(1.10, 1.50, t) * 0.32
			_set_dragon_ball(true, CENTER + Vector2(0, -14.0), lerpf(198.0, 222.0, p), pulse, t)
			_set_caption("CUANDO LOS MUNDOS COLISIONAN...", minf(1.0, (t - 0.35) / 0.45))
			_rift_fx.visible = not reduced_effects
			_rift_mat.set_shader_parameter("clock", t)
			_rift_mat.set_shader_parameter("rift_center", Vector2(0.54, 0.28))
			_rift_mat.set_shader_parameter("intensity", 0.55 + p * 0.45)
			_rift_mat.set_shader_parameter("distortion", 0.007)
			fx_speed = 0.18
			fx_vignette = 0.52
			_vfx_state = {"mode": "rift_layers", "t": t, "center": CENTER + Vector2(0, -14.0), "ign": pulse}
		elif t < 3.05:
			var local := t - 1.50
			var p := local / 1.55
			_set_map_bg("dimension_ecos", lerpf(1.08, 1.03, _ease_out(p)), Vector2(sin(t * 0.9) * 3.0, 0.0), Color(0.62, 0.52, 0.88))
			_set_aura(true, t * 1.4, Color(0.75, 0.25, 0.95, 0.40), Color(1.0, 0.72, 0.20, 0.68), Color(1.0, 0.96, 0.84, 0.78), Rect2(316, 64, 520, 500))
			_set_dragon_ball(true, CENTER + Vector2(0, -14.0), lerpf(244.0, 226.0, _ease_out(clampf(local / 0.28, 0.0, 1.0))), 1.0, t)
			_set_caption("CUANDO LOS MUNDOS COLISIONAN...", clampf((1.45 - local) / 0.25, 0.0, 1.0))
			_rift_fx.visible = not reduced_effects
			_rift_mat.set_shader_parameter("clock", t)
			_rift_mat.set_shader_parameter("rift_center", Vector2(0.53, 0.34))
			_rift_mat.set_shader_parameter("intensity", 0.95)
			_rift_mat.set_shader_parameter("distortion", 0.011)
			fx_speed = lerpf(0.72, 0.36, p)
			fx_color = PURPLE
			fx_impact_age = clampf(local / 0.70, 0.0, 1.0)
			fx_impact_power = 1.25
			_vfx_state = {"mode": "orb_ignited", "t": local, "center": CENTER + Vector2(0, -14.0)}
		else:
			var local := t - 3.05
			var p := _ease_in_out(local / 0.75)
			_set_map_bg("dimension_ecos", lerpf(1.03, 1.12, p), Vector2(0.0, p * 22.0), Color(0.66, 0.56, 0.90))
			var orb_y := lerpf(310.0, 114.0, p)
			_set_dragon_ball(true, Vector2(CENTER.x, orb_y), lerpf(226.0, 150.0, p), 1.0, t)
			fx_speed = 0.72
			fx_color = PURPLE
			fx_white = maxf(0.0, (local - 0.62) / 0.13) * 0.45
			_vfx_state = {"mode": "orb_ascend", "t": local, "orb": Vector2(CENTER.x, orb_y), "ring": Vector2(CENTER.x, 456.0)}

	elif t < 6.80:
		# =====================================================================
		# SCENE 2 (3.80 - 6.80s): Valle del Fin (Animated Water, Trees, Clouds)
		# =====================================================================
		var local := t - 3.80
		var glide := _ease_out(clampf(local / 3.0, 0.0, 1.0))
		_set_map_bg("valle_del_fin", lerpf(1.16, 1.06, glide), Vector2(lerpf(22.0, -24.0, glide), lerpf(-8.0, 6.0, glide)))
		if local < 1.30:
			_add_fighter("goku", "idle", Vector2(296.0 + glide * 28.0, FIGHT_GROUND_Y), local, false, FIGHTER_SCALE)
			_add_fighter("naruto", "idle", Vector2(854.0 - glide * 28.0, FIGHT_GROUND_Y), local, true, FIGHTER_SCALE)
			fx_white = maxf(0.0, 1.0 - local / 0.14) * 0.42
			_vfx_state = {"mode": "valley_ambience", "t": local}
		else:
			var ct := local - 1.30
			if ct < 0.30:
				var dp := _ease_out(ct / 0.30)
				_add_fighter("goku", "run", Vector2(lerpf(316.0, 520.0, dp), FIGHT_GROUND_Y), ct, false, FIGHTER_SCALE, Color.WHITE, 0.0, ORANGE, -1.0)
				_add_fighter("naruto", "walk", Vector2(lerpf(834.0, 624.0, dp), FIGHT_GROUND_Y), ct, true, FIGHTER_SCALE, Color.WHITE, 0.0, CYAN, 1.0)
				fx_speed = 0.72
			elif ct < 0.96:
				var ht := ct - 0.30
				if ht < 0.34:
					var hp := _ease_out(ht / 0.34)
					var gx := lerpf(520.0, 528.0, hp)
					var nx := lerpf(624.0, 622.0, hp)
					var hit_tint := Color(1.35, 1.25, 1.15) if ht < 0.12 else Color.WHITE
					_add_fighter("goku", "punch_2", Vector2(gx, FIGHT_GROUND_Y - 6.0), 0.22 + ht * 0.65, false, FIGHTER_SCALE, Color.WHITE, 0.0, GOLD, -1.0)
					_add_fighter("naruto", "punch_1", Vector2(nx, FIGHT_GROUND_Y - 6.0), 0.20 + ht * 0.65, true, FIGHTER_SCALE, hit_tint, 0.0, CYAN, 1.0)
					_vfx_state = {"mode": "hit_burst", "t": ht, "center": Vector2((gx + nx) * 0.5, FIGHT_GROUND_Y - 98.0), "c1": GOLD, "c2": CYAN}
				else:
					var rt := ht - 0.34
					var rp := _ease_out(rt / 0.32)
					var gx := lerpf(528.0, 542.0, rp)
					var nx := lerpf(622.0, 642.0, rp)
					var hit_tint := Color(1.40, 1.20, 1.15) if rt < 0.14 else Color.WHITE
					_add_fighter("goku", "attack", Vector2(gx, FIGHT_GROUND_Y - 4.0), 0.12 + rt * 1.1, false, FIGHTER_SCALE, Color.WHITE, 0.0, ORANGE, -1.0)
					_add_fighter("naruto", "jump", Vector2(nx, FIGHT_GROUND_Y), 0.05, true, FIGHTER_SCALE, hit_tint, 0.14 * rp, Color.WHITE, 1.0)
					_vfx_state = {"mode": "hit_burst", "t": rt, "center": Vector2(nx - 24.0, FIGHT_GROUND_Y - 102.0), "c1": ORANGE, "c2": GOLD}
				fx_speed = 0.72
				fx_impact_age = clampf(fmod(ht, 0.34) / 0.32, 0.0, 1.0)
				fx_impact_power = 1.25
			else:
				var kt := ct - 0.96
				var contact_p := clampf(kt / 0.16, 0.0, 1.0)
				var launch_p := _ease_out(clampf((kt - 0.14) / 0.60, 0.0, 1.0))
				var gx := lerpf(542.0, 566.0, _ease_out(clampf(kt / 0.24, 0.0, 1.0)))
				var nx := lerpf(642.0, 662.0, contact_p) if kt < 0.14 else lerpf(662.0, 855.0, launch_p)
				var ny := FIGHT_GROUND_Y - sin(launch_p * PI) * 78.0
				var hit_tint := Color(1.45, 1.28, 1.15) if kt < 0.18 else Color.WHITE
				_add_fighter("goku", "kick", Vector2(gx, FIGHT_GROUND_Y), 0.18 + kt * 1.05, false, FIGHTER_SCALE, Color.WHITE, 0.0, ORANGE, -1.0)
				_add_fighter("naruto", "jump", Vector2(nx, ny), kt, true, FIGHTER_SCALE, hit_tint, 0.16 + 0.18 * launch_p, Color.WHITE, -1.0)
				fx_speed = 0.74
				fx_impact_age = clampf(kt / 0.42, 0.0, 1.0)
				fx_impact_power = 1.15
				_vfx_state = {"mode": "hit_burst", "t": kt, "center": Vector2(624.0, FIGHT_GROUND_Y - 102.0), "c1": ORANGE, "c2": Color.WHITE}

	elif t < 9.80:
		# =====================================================================
		# SCENE 3 (6.80 - 9.80s): Torneo de Artes Marciales (Sway Trees & Flags)
		# =====================================================================
		var local := t - 6.80
		var pan := _ease_in_out(clampf(local / 3.0, 0.0, 1.0))
		_set_map_bg("torneo_artes_marciales", lerpf(1.12, 1.05, pan), Vector2(lerpf(-28.0, 26.0, pan), lerpf(-6.0, 4.0, pan)))
		if local < 1.25:
			# Vegetto leaps over Madara's fireball straight into close melee range
			var vp := local / 1.25
			_add_fighter("madara", "fireball", Vector2(290.0, FIGHT_GROUND_Y), local, false, FIGHTER_SCALE)
			if local >= 0.28:
				_add_fx("fireball", Vector2(lerpf(365.0, 960.0, _ease_out((local - 0.28) / 0.88)), FIGHT_GROUND_Y - 96.0), local * 15.0, Vector2(3.4, 3.4), false)
			_add_fighter("vegetto", "jump" if local >= 0.25 else "run", Vector2(lerpf(930.0, 384.0, _ease_out(vp)), FIGHT_GROUND_Y - sin(vp * PI) * 168.0), local, true, FIGHTER_SCALE, Color.WHITE, -0.14, CYAN, 1.0)
			fx_speed = 0.62
			_vfx_state = {"mode": "torneo_wind", "t": local}
		else:
			var ct := local - 1.25
			if ct < 0.36:
				var kp := _ease_out(ct / 0.36)
				var vx := lerpf(384.0, 366.0, kp)
				var mx := lerpf(290.0, 272.0, kp)
				var hit_tint := Color(1.38, 1.26, 1.38) if ct < 0.16 else Color.WHITE
				_add_fighter("vegetto", "kick", Vector2(vx, FIGHT_GROUND_Y), 0.14 + ct * 1.1, true, FIGHTER_SCALE, Color.WHITE, 0.0, CYAN, 1.0)
				_add_fighter("madara", "hurt", Vector2(mx, FIGHT_GROUND_Y), ct * 1.1, false, FIGHTER_SCALE, hit_tint, -0.10 * kp)
				fx_impact_age = clampf(ct / 0.36, 0.0, 1.0)
				_vfx_state = {"mode": "hit_burst", "t": ct, "center": Vector2((vx + mx) * 0.5 - 6.0, FIGHT_GROUND_Y - 102.0), "c1": CYAN, "c2": GOLD}
			elif ct < 1.22:
				var bt := ct - 0.36
				var bp := _ease_out(bt / 0.86)
				var vx := lerpf(366.0, 318.0, bp)
				var mx := lerpf(272.0, 224.0, bp)
				var beat := fmod(bt, 0.28)
				var hit_tint := Color(1.36, 1.24, 1.36) if beat < 0.09 else Color.WHITE
				_add_fighter("vegetto", "combo", Vector2(vx, FIGHT_GROUND_Y), bt * 1.65, true, FIGHTER_SCALE, Color.WHITE, 0.0, CYAN, 1.0)
				_add_fighter("madara", "hurt", Vector2(mx, FIGHT_GROUND_Y), bt * 1.4, false, FIGHTER_SCALE, hit_tint, -0.09 - 0.05 * sin(bt * 24.0))
				fx_impact_age = clampf(beat / 0.28, 0.0, 1.0)
				_vfx_state = {"mode": "hit_burst", "t": beat, "center": Vector2((vx + mx) * 0.5 - 4.0, FIGHT_GROUND_Y - 96.0), "c1": CYAN, "c2": Color.WHITE}
			else:
				var ft := ct - 1.22
				var fp := _ease_out(ft / 0.53)
				var vx := lerpf(318.0, 302.0, fp)
				var mx := lerpf(224.0, 148.0, fp)
				var hit_tint := Color(1.42, 1.28, 1.20) if ft < 0.14 else Color.WHITE
				_add_fighter("vegetto", "punch_2", Vector2(vx, FIGHT_GROUND_Y), 0.14 + ft * 1.2, true, FIGHTER_SCALE, Color.WHITE, 0.0, GOLD, 1.0)
				_add_fighter("madara", "hurt", Vector2(mx, FIGHT_GROUND_Y - sin(fp * PI) * 24.0), ft * 1.2, false, FIGHTER_SCALE, hit_tint, -0.22 * fp)
				fx_impact_age = clampf(ft / 0.40, 0.0, 1.0)
				_vfx_state = {"mode": "hit_burst", "t": ft, "center": Vector2(246.0, FIGHT_GROUND_Y - 98.0), "c1": GOLD, "c2": CYAN}
			fx_speed = 0.76
			fx_color = CYAN
			fx_impact_power = 1.25

	elif t < 13.40:
		# =====================================================================
		# SCENE 4 (9.80 - 13.40s): Intense Manga Confrontation — GOKU BASE vs MADARA
		# =====================================================================
		var local := t - 9.80
		if local < 1.85:
			# Manga split entrance -> subtle push toward faces -> split contrast lighting!
			var enter_p := _ease_out(clampf(local / 0.38, 0.0, 1.0))
			var cam_push := lerpf(1.24, 1.36, _ease_in_out(clampf((local - 0.38) / 1.47, 0.0, 1.0)))
			var slide_l := lerpf(-220.0, 0.0, enter_p)
			var slide_r := lerpf(220.0, 0.0, enter_p)
			# Left half: Goku BASE (warm orange/gold contrast)
			_set_panel(0, PackedVector2Array([
				Vector2(0, TOP_BAR_H), Vector2(616, TOP_BAR_H),
				Vector2(536, BOT_BAR_Y), Vector2(0, BOT_BAR_Y)
			]), _tex_cutins["goku"], Vector2(315.0 + slide_l, 322.0), Vector2(cam_push, cam_push), ORANGE, Color(1.0, 0.55, 0.12, 0.12), Color(1.0, 0.94, 0.86))
			# Right half: Madara (cool crimson/violet contrast)
			_set_panel(1, PackedVector2Array([
				Vector2(624, TOP_BAR_H), Vector2(VIEW_W, TOP_BAR_H),
				Vector2(VIEW_W, BOT_BAR_Y), Vector2(544, BOT_BAR_Y)
			]), _tex_cutins["madara"], Vector2(835.0 + slide_r, 322.0), Vector2(cam_push, cam_push), CRIMSON, Color(0.55, 0.10, 0.45, 0.14), Color(0.92, 0.86, 1.0))
			fx_speed = 0.72
			fx_color = ORANGE if fmod(local, 0.4) < 0.2 else CRIMSON
			_vfx_state = {"mode": "split_tension", "t": local, "a": Vector2(620, TOP_BAR_H), "b": Vector2(540, BOT_BAR_Y)}
		else:
			# Tension standoff (11.65-12.60s) -> Simultaneous Blast Launch (12.60-13.40s)!
			var st := local - 1.85
			var tension_p := clampf(st / 0.95, 0.0, 1.0)
			_set_map_bg("dimension_ecos", lerpf(1.06, 1.13, _ease_in_out(st / 1.75)), Vector2.ZERO, Color(0.72, 0.64, 0.94))
			_set_aura(true, t * 2.0, Color(0.95, 0.48, 0.10, 0.34), Color(0.55, 0.22, 0.92, 0.42), Color(1.0, 0.90, 0.68, 0.50), Rect2(140, 120, 872, 460))
			var is_firing := st >= 0.95
			# Goku STRICTLY IN BASE FORM + Madara facing each other!
			_add_fighter("goku", "kamehameha" if not is_firing else "kamehameha", Vector2(265.0, FIGHT_GROUND_Y), 0.18 + tension_p * 0.35 if not is_firing else 0.72, false, 4.75)
			_add_fighter("madara", "sharingan_transform" if not is_firing else "fireball", Vector2(885.0, FIGHT_GROUND_Y), st * 0.8 if not is_firing else 0.45, true, 4.75)
			if is_firing:
				var ft := (st - 0.95) / 0.80
				_add_fx("kamehameha", Vector2(lerpf(330.0, 520.0, _ease_out(ft)), FIGHT_GROUND_Y - 102.0), st * 18.0, Vector2(lerpf(2.2, 4.0, ft), 3.0), false)
				_add_fx("vegetto_ki", Vector2(lerpf(820.0, 630.0, _ease_out(ft)), FIGHT_GROUND_Y - 102.0), st * 18.0, Vector2(lerpf(2.2, 4.0, ft), 3.0), true, Color(0.90, 0.35, 1.0))
				fx_speed = 0.86
				fx_impact_age = clampf(ft, 0.0, 1.0)
				fx_impact_power = 1.1
			else:
				fx_speed = lerpf(0.25, 0.55, tension_p)
			_vfx_state = {"mode": "dual_charge", "t": st, "g_hand": Vector2(308.0, FIGHT_GROUND_Y - 102.0), "m_hand": Vector2(842.0, FIGHT_GROUND_Y - 102.0), "firing": is_firing}

	elif t < 17.35:
		# =====================================================================
		# SCENE 5 (13.40 - 17.35s): Choque de Poderes (A. Aproximación -> B. Contacto -> C. Dispersión)
		# + Destello Blanco Corregido (rápido ascenso -> pico breve -> descenso suave)
		# =====================================================================
		var local := t - 13.40
		var bp := clampf(local / 3.95, 0.0, 1.0)
		_climax_sprite.visible = true
		var s := _tex_climax.get_size()
		var cover := maxf(VIEW_W / maxf(1.0, s.x), (BOT_BAR_Y - TOP_BAR_H) / maxf(1.0, s.y)) * 1.04
		var push_zoom := lerpf(1.00, 1.08, _ease_in_out(clampf(bp * 0.85, 0.0, 1.0)))
		_climax_sprite.scale = Vector2.ONE * (cover * push_zoom)
		_climax_sprite.position = Vector2(VIEW_W * 0.5, 320.0)

		var surge := 0.25
		if local < 1.50:
			# A. Aproximación
			surge = lerpf(0.25, 0.65, _ease_in_out(local / 1.50))
			fx_speed = lerpf(0.58, 0.82, local / 1.50)
			fx_color = GOLD
		elif local < 3.15:
			# B. Contacto
			var ct := local - 1.50
			surge = lerpf(0.65, 1.00, clampf(ct / 1.10, 0.0, 1.0))
			fx_speed = 0.94
			fx_color = PURPLE
			fx_impact_age = clampf(fmod(ct, 0.65) / 0.65, 0.0, 1.0)
			fx_impact_power = 1.55
			if t >= 16.40 and t < 16.45 and not reduced_effects:
				fx_invert = 1.0
		else:
			# C. Dispersión + Curved brief white flash (16.65 -> 17.25s!)
			var dt := local - 3.15
			surge = lerpf(1.00, 0.45, dt / 0.80)
			fx_speed = lerpf(0.85, 0.25, dt / 0.80)
			fx_color = PURPLE
			# Curve: fast rise (0.08s), very short peak (0.05s at 0.08..0.13), smooth gentle decay (0.13..0.48)
			if dt < 0.08:
				fx_white = _ease_out(dt / 0.08) * 0.86
			elif dt < 0.13:
				fx_white = 0.86
			elif dt < 0.52:
				fx_white = 0.86 * pow(1.0 - (dt - 0.13) / 0.39, 1.8)
			_climax_sprite.modulate.a = clampf(1.0 - (dt - 0.12) / 0.55, 0.0, 1.0)

		_climax_mat.set_shader_parameter("clock", t)
		_climax_mat.set_shader_parameter("surge", surge)
		_set_caption("EL CHOQUE DE PODER REVIENTA EL ESPACIO...", clampf(local / 0.25, 0.0, 1.0) * clampf((3.95 - local) / 0.35, 0.0, 1.0))
		fx_center = Vector2(0.50, 0.54)
		_vfx_state = {"mode": "climax_clash", "t": local, "center": Vector2(576.0, 345.0), "fade": 1.0 - clampf((local - 3.25) / 0.65, 0.0, 1.0)}

	elif t < 20.15:
		# =====================================================================
		# SCENE 6 (17.35 - 20.15s): SHENLONG Progressive Reveal & Living Ruins
		# =====================================================================
		var local := t - 17.35
		var p := local / 2.80
		_set_map_bg("dimension_ecos", lerpf(1.08, 1.02, _ease_out(p)), Vector2(sin(t * 0.7) * 5.0, cos(t * 0.5) * 3.0), Color(0.46, 0.36, 0.68))
		_set_aura(true, t * 1.1, Color(0.42, 0.16, 0.78, 0.34), Color(0.75, 0.35, 1.0, 0.44), Color(1.0, 0.80, 0.25, 0.48), Rect2(226, 70, 700, 500))

		_shenlong_sprite.visible = true
		var sh_prog := _ease_out(clampf(local / 0.95, 0.0, 1.0))
		_shenlong_sprite.scale = Vector2.ONE * lerpf(0.68, 0.77, _ease_out(p))
		_shenlong_sprite.position = Vector2(VIEW_W * 0.5 + sin(t * 0.6) * 4.0, lerpf(286.0, 246.0, sh_prog))
		_shenlong_mat.set_shader_parameter("clock", t)
		_shenlong_mat.set_shader_parameter("visibility", sh_prog)
		_shenlong_mat.set_shader_parameter("eye_glow", 1.38)

		_set_dragon_ball(true, Vector2(VIEW_W * 0.5, 432.0), 180.0, 1.0, t, clampf(local / 0.45, 0.0, 1.0))

		_radar_rect.visible = true
		_radar_mat.set_shader_parameter("clock", t)
		_radar_mat.set_shader_parameter("fade_alpha", _ease_out(clampf((local - 0.35) / 0.40, 0.0, 1.0)) * clampf((2.80 - local) / 0.30, 0.0, 1.0))

		_set_caption("UNA NUEVA ERA COMIENZA...", clampf((local - 0.20) / 0.40, 0.0, 1.0) * clampf((2.80 - local) / 0.30, 0.0, 1.0))
		fx_speed = 0.0
		fx_color = GOLD
		fx_white = maxf(0.0, 1.0 - local / 0.18) * 0.22
		_vfx_state = {"mode": "shenlong_glow", "t": local, "center": Vector2(VIEW_W * 0.5, 246.0)}

	elif t < 22.35:
		# =====================================================================
		# SCENE 7 (20.15 - 22.35s): DRAGON BALL: ECOS Logo Impact & Legible Hold
		# =====================================================================
		var local := t - 20.15
		var p := local / 2.20
		_set_map_bg("dimension_ecos", lerpf(1.02, 1.00, p), Vector2.ZERO, Color(0.36, 0.28, 0.54))
		# Energy gathers first (0.0..0.24s) then disperses smoothly outward!
		var gather := clampf(local / 0.22, 0.0, 1.0)
		_set_aura(true, t * 1.15, Color(0.45, 0.20, 0.84, 0.34), Color(0.78, 0.45, 1.0, 0.46), Color(1.0, 0.85, 0.35, 0.54), Rect2(200, 60, 752, 510))

		_shenlong_sprite.visible = true
		_shenlong_sprite.scale = Vector2.ONE * 0.77
		_shenlong_sprite.position = Vector2(VIEW_W * 0.5, 246.0)
		_shenlong_mat.set_shader_parameter("clock", t)
		_shenlong_mat.set_shader_parameter("visibility", lerpf(0.85, 0.55, gather))
		_shenlong_mat.set_shader_parameter("eye_glow", 1.50)

		_set_dragon_ball(true, Vector2(VIEW_W * 0.5, 474.0), 148.0, 1.0, t)

		_logo_group.visible = local >= 0.16
		var lt := maxf(0.0, local - 0.16)
		var logo_in := clampf(lt / 0.20, 0.0, 1.0)
		# Minimal natural settle overshoot (1.16 -> 0.98 -> 1.00)
		var settle := 1.0 + 0.18 * pow(1.0 - _ease_out(logo_in), 2.0) - sin(clampf((lt - 0.20) / 0.24, 0.0, 1.0) * PI) * 0.025
		var target_w := 760.0
		var base_s := target_w / maxf(1.0, _tex_logo.get_width())
		_logo_group.position = Vector2(VIEW_W * 0.5, 264.0)
		_logo_group.scale = Vector2.ONE * (base_s * settle)
		_logo_group.modulate.a = clampf(lt / 0.08, 0.0, 1.0)
		_logo_shadow.modulate.a = 0.82

		var sweep := lerpf(-0.30, 1.48, clampf((lt - 0.20) / 0.95, 0.0, 1.0)) if lt >= 0.20 and lt < 1.25 else -0.45
		_logo_mat.set_shader_parameter("sweep_progress", sweep)
		_logo_mat.set_shader_parameter("pulse_clock", lt)
		_logo_mat.set_shader_parameter("glow_strength", 0.30)

		fx_impact_age = clampf(lt / 0.55, 0.0, 1.0) if local >= 0.16 else 1.0
		fx_impact_power = 0.65 if local >= 0.16 else 0.0
		fx_vignette = 0.42
		_vfx_state = {"mode": "logo_scatter", "t": lt, "gather": gather, "center": Vector2(VIEW_W * 0.5, 264.0)}

	else:
		# =====================================================================
		# SCENE 8 (22.35 - 24.00s): Seamless Menu Handoff (No black flash, no duplicate logo)
		# =====================================================================
		var local := t - 22.35
		var glide := _ease_in_out(clampf(local / 1.22, 0.0, 1.0))
		var bg_fade := 1.0 - _ease_out(clampf(local / 1.25, 0.0, 1.0))

		_set_map_bg("dimension_ecos", 1.00, Vector2.ZERO, Color(0.36, 0.28, 0.54, bg_fade))
		_set_aura(bg_fade > 0.02, t * 1.1, Color(0.45, 0.20, 0.84, 0.30 * bg_fade), Color(0.78, 0.45, 1.0, 0.40 * bg_fade), Color(1.0, 0.85, 0.35, 0.44 * bg_fade), Rect2(200, 60, 752, 510))

		_shenlong_sprite.visible = bg_fade > 0.02
		_shenlong_sprite.scale = Vector2.ONE * 0.77
		_shenlong_sprite.position = Vector2(VIEW_W * 0.5, 246.0)
		_shenlong_mat.set_shader_parameter("clock", t)
		_shenlong_mat.set_shader_parameter("visibility", 0.55 * bg_fade)
		_shenlong_mat.set_shader_parameter("eye_glow", 1.35 * bg_fade)

		_set_dragon_ball(bg_fade > 0.02, Vector2(VIEW_W * 0.5, 474.0), 148.0, 1.0, t, bg_fade)

		_bars_alpha = clampf(1.0 - local / 0.55, 0.0, 1.0)
		_skip_label.modulate.a = _bars_alpha

		# Glide our own logo straight onto MainMenu's exact logo rect, hiding seamlessly at handoff!
		_logo_group.visible = not handoff_logo_swapped and local < 1.24
		if _logo_group.visible:
			var cur_pos := Vector2(VIEW_W * 0.5, 264.0).lerp(menu_logo_stage_center, glide)
			var cur_w := lerpf(760.0, menu_logo_stage_width, glide)
			_logo_group.position = cur_pos
			_logo_group.scale = Vector2.ONE * (cur_w / maxf(1.0, _tex_logo.get_width()))
			_logo_group.modulate.a = 1.0
			_logo_shadow.modulate.a = lerpf(0.82, 0.35, glide)
			_logo_mat.set_shader_parameter("sweep_progress", -0.45)
			_logo_mat.set_shader_parameter("glow_strength", lerpf(0.30, 0.0, glide))

		_vfx_state = {"mode": "embers_fade", "t": t, "col": GOLD, "alpha": bg_fade}

	_post_fx.visible = (t < 22.10) and not post_fx_suppressed
	if _post_fx.visible:
		_post_mat.set_shader_parameter("clock", t)
		_post_mat.set_shader_parameter("speed_strength", 0.0 if reduced_effects else fx_speed)
		_post_mat.set_shader_parameter("action_center", fx_center)
		_post_mat.set_shader_parameter("energy_color", fx_color)
		_post_mat.set_shader_parameter("impact_age", fx_impact_age)
		_post_mat.set_shader_parameter("impact_power", 0.0 if reduced_effects else fx_impact_power)
		_post_mat.set_shader_parameter("halftone_strength", fx_halftone)
		_post_mat.set_shader_parameter("invert_flash", 0.0 if reduced_effects else fx_invert)
		_post_mat.set_shader_parameter("vignette_strength", fx_vignette)
		_post_mat.set_shader_parameter("white_flash", fx_white)

	_arena_draw.queue_redraw()
	_vfx_canvas.queue_redraw()
	_bars.queue_redraw()

func _draw_arena_actors() -> void:
	for call_data in _arena_draw_calls:
		var kind: String = call_data["kind"]
		if kind == "fighter":
			var frames: SpriteFrames = _actors.get(call_data["id"])
			if not frames:
				continue
			var clip: String = call_data["anim"]
			if not frames.has_animation(clip):
				clip = "idle"
			var count := frames.get_frame_count(clip)
			if count <= 0:
				continue
			var speed := frames.get_animation_speed(clip)
			var idx := int(maxf(0.0, float(call_data["t"])) * speed) % count
			var tex := frames.get_frame_texture(clip, idx)
			if not tex:
				continue
			var foot: Vector2 = call_data["foot"]
			var fscale: float = call_data["scale"]
			if bool(call_data.get("shadow", false)):
				_arena_draw.draw_set_transform(Vector2(foot.x, FIGHT_GROUND_Y + 4.0), 0.0, Vector2(2.7, 0.36))
				_arena_draw.draw_circle(Vector2.ZERO, 16.0, Color(0.03, 0.02, 0.07, 0.42))
				_arena_draw.draw_set_transform(Vector2.ZERO)
			var dims := tex.get_size() * fscale
			var sx := -1.0 if bool(call_data["flip"]) else 1.0
			_arena_draw.draw_set_transform(foot.round(), float(call_data["angle"]), Vector2(sx, 1.0))
			_arena_draw.draw_texture_rect(tex, Rect2(Vector2(-dims.x * 0.5, -dims.y * 0.855), dims), false, call_data["tint"])
			_arena_draw.draw_set_transform(Vector2.ZERO)
		elif kind == "fx":
			var arr: Array = _tex_fx.get(call_data["id"], [])
			if arr.is_empty():
				continue
			var tex: Texture2D = arr[int(maxf(0.0, float(call_data["t"]))) % arr.size()]
			var dims := tex.get_size() * Vector2(call_data["scale"])
			var sx := -1.0 if bool(call_data["flip"]) else 1.0
			_arena_draw.draw_set_transform(Vector2(call_data["pos"]).round(), 0.0, Vector2(sx, 1.0))
			_arena_draw.draw_texture_rect(tex, Rect2(-dims * 0.5, dims), false, call_data["tint"])
			_arena_draw.draw_set_transform(Vector2.ZERO)

func _draw_vfx() -> void:
	var mode: String = _vfx_state.get("mode", "none")
	var t: float = float(_vfx_state.get("t", 0.0))
	match mode:
		"rift_layers":
			var c: Vector2 = _vfx_state["center"]
			var ign: float = float(_vfx_state["ign"])
			_draw_soft_bloom(c, 185.0, Color(0.62, 0.25, 0.96, 0.20 + ign * 0.20))
			# Far slow dust motes + near faster sparks
			for i in range(18):
				var ang := float(i) * 0.72 - t * 0.95
				var rad := lerpf(260.0, 120.0, float(i % 6) / 5.0)
				var pt := c + Vector2(cos(ang), sin(ang) * 0.75) * rad
				_vfx_canvas.draw_rect(Rect2(pt.round(), Vector2(2, 2)), Color(PURPLE, 0.35 + float(i % 3) * 0.12))
			for i in range(18):
				var ang := float(i) * 0.55 - t * 2.1
				var rad := lerpf(150.0, 82.0, float(i % 5) / 4.0)
				var pt := c + Vector2(cos(ang), sin(ang) * 0.72) * rad
				_vfx_canvas.draw_rect(Rect2(pt.round(), Vector2(3, 3)), Color(GOLD, 0.52 + float(i % 3) * 0.14))
		"orb_ignited":
			var c: Vector2 = _vfx_state["center"]
			_draw_soft_bloom(c, 195.0, Color(1.0, 0.72, 0.20, 0.30))
			if t < 0.85:
				var rp := _ease_out(t / 0.85)
				_vfx_canvas.draw_arc(c, lerpf(65.0, 490.0, rp), 0.0, TAU, 56, Color(GOLD, (1.0 - rp) * 0.75), 5.0)
				_vfx_canvas.draw_arc(c, lerpf(55.0, 370.0, rp), 0.0, TAU, 48, Color(PURPLE, (1.0 - rp) * 0.62), 3.0)
			_draw_radial_sparks(c, t, GOLD, PURPLE, 18, 110.0 + t * 220.0)
		"orb_ascend":
			var orb: Vector2 = _vfx_state["orb"]
			var ring: Vector2 = _vfx_state["ring"]
			var p := clampf(t / 0.75, 0.0, 1.0)
			for i in range(16):
				var frac := float(i) / 16.0
				var pt := orb.lerp(ring, frac) + Vector2(sin(float(i) * 2.1 + t * 18.0) * 12.0, 0.0)
				_vfx_canvas.draw_rect(Rect2(pt.round(), Vector2(4, 4)), Color(GOLD, (1.0 - frac) * 0.80))
			_vfx_canvas.draw_set_transform(ring, 0.0, Vector2(1.0, 0.34))
			_vfx_canvas.draw_arc(Vector2.ZERO, lerpf(90.0, 290.0, p), 0.0, TAU, 48, Color(PURPLE, 0.78), 7.0)
			_vfx_canvas.draw_set_transform(Vector2.ZERO)
		"valley_ambience":
			_draw_embers(t, Color(1.0, 0.90, 0.65), Vector2(0.85, 0.18), 10)
		"torneo_wind":
			# Crisp slow sky cirrus streaks & subtle breeze leaves
			for i in range(3):
				var cx := fposmod(180.0 + float(i) * 380.0 + t * 18.0, 1280.0) - 80.0
				var cy := 82.0 + float(i) * 24.0
				_vfx_canvas.draw_rect(Rect2(Vector2(cx, cy), Vector2(96.0 - float(i) * 14.0, 6.0)), Color(1.0, 0.98, 0.95, 0.22))
			for i in range(4):
				var lx := fposmod(80.0 + float(i) * 240.0 + t * 72.0, 1180.0)
				var ly := 150.0 + float(i) * 55.0 + sin(t * 4.0 + float(i)) * 18.0
				_vfx_canvas.draw_rect(Rect2(Vector2(lx, ly).round(), Vector2(5, 3)), Color(0.42, 0.68, 0.18, 0.82))
		"split_tension":
			var a: Vector2 = _vfx_state["a"]
			var b: Vector2 = _vfx_state["b"]
			var pulse := 0.8 + 0.2 * sin(t * 24.0)
			_vfx_canvas.draw_line(a, b, Color(ORANGE, 0.45 * pulse), 10.0)
			_vfx_canvas.draw_line(a, b, Color(CRIMSON, 0.75 * pulse), 4.0)
			_vfx_canvas.draw_line(a, b, Color.WHITE, 1.5)
		"dual_charge":
			var gh: Vector2 = _vfx_state["g_hand"]
			var mh: Vector2 = _vfx_state["m_hand"]
			var intensity := clampf(t / 0.95, 0.2, 1.0)
			_draw_soft_bloom(gh, 48.0 * intensity, Color(CYAN, 0.65))
			_draw_flare_star(gh, 36.0 * intensity, Color(0.85, 0.98, 1.0, 0.90))
			_draw_soft_bloom(mh, 48.0 * intensity, Color(CRIMSON, 0.65))
			_draw_flare_star(mh, 36.0 * intensity, Color(1.0, 0.55, 0.88, 0.90))
		"hit_burst":
			var c: Vector2 = _vfx_state["center"]
			var c1: Color = _vfx_state["c1"]
			var c2: Color = _vfx_state["c2"]
			var rp := clampf(t / 0.42, 0.0, 1.0)
			_draw_soft_bloom(c, 74.0 * (1.0 - rp * 0.35), Color(c1, 0.55))
			_draw_flare_star(c, 58.0 * (1.0 - rp * 0.45), Color(1.0, 0.96, 0.82, 0.90))
			_vfx_canvas.draw_arc(c, lerpf(24.0, 155.0, _ease_out(rp)), 0.0, TAU, 36, Color(c2, (1.0 - rp) * 0.72), 3.5)
			_draw_radial_sparks(c, t, c1, c2, 16, 40.0 + t * 300.0)
		"climax_clash":
			var c: Vector2 = _vfx_state["center"]
			var fade: float = float(_vfx_state.get("fade", 1.0))
			var pulse := 0.88 + 0.14 * sin(t * 36.0)
			_draw_flare_star(c, 72.0 * pulse, Color(1.0, 0.98, 0.90, 0.82 * fade))
			_draw_radial_sparks(c, t, GOLD, PURPLE, 20, 110.0 + t * 260.0, fade)
		"shenlong_glow":
			var c: Vector2 = _vfx_state["center"]
			var a := clampf(t / 0.65, 0.0, 1.0)
			_draw_soft_bloom(c, 220.0, Color(0.60, 0.28, 0.95, 0.22 * a))
			_draw_embers(t, GOLD, Vector2(0.14, -1.0), 22, a)
		"logo_scatter":
			var c: Vector2 = _vfx_state["center"]
			if t < 0.75:
				var rp := clampf(t / 0.75, 0.0, 1.0)
				_vfx_canvas.draw_arc(c, lerpf(40.0, 440.0, _ease_out(rp)), 0.0, TAU, 48, Color(GOLD, (1.0 - rp) * 0.55), 3.5)
				_draw_radial_sparks(c, t, GOLD, PURPLE, 16, 70.0 + t * 280.0, 1.0 - rp)
			_draw_embers(t, GOLD, Vector2(0.12, -1.0), 18)
		"embers_fade":
			var a := float(_vfx_state.get("alpha", 1.0))
			if a > 0.02:
				_draw_embers(t, _vfx_state["col"], Vector2(0.16, -1.0), 18, a)

func _draw_soft_bloom(pos: Vector2, radius: float, col: Color) -> void:
	for k in range(5):
		var frac := 1.0 - float(k) / 5.0
		_vfx_canvas.draw_circle(pos, radius * frac, Color(col.r, col.g, col.b, col.a * (0.14 + float(k) * 0.13)))

func _draw_flare_star(pos: Vector2, radius: float, col: Color) -> void:
	_draw_soft_bloom(pos, radius * 0.42, Color(col.r, col.g, col.b, col.a * 0.62))
	var h := radius
	var w := maxf(2.0, radius * 0.08)
	_vfx_canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(-h, 0), pos + Vector2(0, -w), pos + Vector2(h, 0), pos + Vector2(0, w)]), col)
	_vfx_canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -h * 0.8), pos + Vector2(w, 0), pos + Vector2(0, h * 0.8), pos + Vector2(-w, 0)]), col)

func _draw_embers(t: float, col: Color, dir: Vector2, count: int, alpha_mult := 1.0) -> void:
	var n_dir := dir.normalized()
	for i in range(count):
		var sx := fposmod(float(i) * 197.3, VIEW_W)
		var sy := fposmod(float(i) * 113.7, BOT_BAR_Y - TOP_BAR_H) + TOP_BAR_H
		var spd := 85.0 + float(i % 5) * 38.0
		var pos := Vector2(fposmod(sx + n_dir.x * t * spd, VIEW_W), fposmod(sy - TOP_BAR_H + n_dir.y * t * spd, BOT_BAR_Y - TOP_BAR_H) + TOP_BAR_H)
		var sz := 3.0 if i % 2 == 0 else 2.0
		_vfx_canvas.draw_rect(Rect2(pos.round(), Vector2(sz, sz)), Color(col, (0.42 + float(i % 4) * 0.14) * alpha_mult))

func _draw_radial_sparks(center: Vector2, t: float, c1: Color, c2: Color, count: int, base_dist: float, alpha_mult := 1.0) -> void:
	for i in range(count):
		var ang := float(i) * TAU / float(count) + 0.19 * float(i % 3)
		var dir := Vector2(cos(ang), sin(ang))
		var travel := fposmod(base_dist + float(i % 5) * 42.0, 420.0)
		var p1 := center + dir * travel
		var p2 := center + dir * (travel + 20.0 + float(i % 4) * 10.0)
		var col := c1 if i % 2 == 0 else c2
		var alpha := clampf(1.0 - travel / 420.0, 0.0, 1.0) * 0.85 * alpha_mult
		_vfx_canvas.draw_line(p1, p2, Color(col, alpha), 2.5)

func _draw_bars() -> void:
	if _bars_alpha <= 0.01:
		return
	var a := _bars_alpha
	_bars.draw_rect(Rect2(-80, -80, VIEW_W + 160, TOP_BAR_H + 80), Color(0.031, 0.024, 0.059, a))
	_bars.draw_rect(Rect2(-80, BOT_BAR_Y, VIEW_W + 160, VIEW_H - BOT_BAR_Y + 80), Color(0.031, 0.024, 0.059, a))
	_bars.draw_line(Vector2(-80, TOP_BAR_H), Vector2(VIEW_W + 80, TOP_BAR_H), Color(GOLD, 0.24 * a), 1.5)
	_bars.draw_line(Vector2(-80, BOT_BAR_Y), Vector2(VIEW_W + 80, BOT_BAR_Y), Color(GOLD, 0.24 * a), 1.5)
	if skip_progress > 0.0:
		_bars.draw_rect(Rect2(874, 632, 246, 3), Color(1, 1, 1, 0.14 * a))
		_bars.draw_rect(Rect2(874, 632, 246.0 * skip_progress, 3), Color(GOLD, a))
