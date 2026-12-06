## Efectos locales en coordenadas del PNG HD (1672 x 941).
## El fondo y la geometría de combate permanecen estáticos.
extends Node2D

@export_range(0.0, 1.0) var intensity: float = 0.7
@export_range(0.0, 2.0) var speed: float = 1.0
@export_range(0.0, 0.6) var particle_opacity: float = 0.32
@export_range(0, 12) var particle_count: int = 7
@export_range(0.05, 0.5) var pulse_frequency: float = 0.16
@export_range(0.0, 3.0) var oscillation_pixels: float = 1.8
@export var reduced_effects: bool = false
@export var ambience_stream: AudioStream
@export_range(-40.0, 0.0) var ambience_volume_db: float = -24.0

const CENTER := Vector2(910, 215)
const FRAGMENT_ANCHORS: Array[Vector2] = [Vector2(741, 302), Vector2(969, 357), Vector2(1147, 163)]
const MOTE_ANCHORS: Array[Vector2] = [Vector2(774, 160), Vector2(945, 57), Vector2(968, 279), Vector2(846, 331), Vector2(1069, 224), Vector2(789, 245), Vector2(920, 398), Vector2(733, 129), Vector2(985, 118), Vector2(830, 88), Vector2(1019, 356), Vector2(866, 422)]

var elapsed: float = 0.0
var _materials: Array[ShaderMaterial] = []
var _fragments: Array[Node2D] = []
var _motes: Node2D
var _owns_audio: bool = false
var _source_scale: float = 1.0

func _ready() -> void:
	var background := get_parent() as Sprite2D
	if not background or not background.texture:
		return
	position = -background.texture.get_size() * 0.5
	_source_scale = maxf(absf(background.scale.y), 0.001)
	var texture := background.texture
	_add_patch("CentralRift", texture, PackedVector2Array([
		Vector2(704, 0), Vector2(1000, 0), Vector2(998, 128),
		Vector2(1039, 210), Vector2(992, 289), Vector2(978, 410),
		Vector2(862, 533), Vector2(818, 508), Vector2(846, 391),
		Vector2(883, 303), Vector2(817, 269), Vector2(711, 245),
		Vector2(703, 179), Vector2(803, 130)
	]), 0, 0.0)
	# Bandas estrechas que siguen los contornos irregulares de los dos portales.
	_add_portal("ValleyPortal", texture, PackedVector2Array([
		Vector2(208, 112), Vector2(300, 54), Vector2(414, 87),
		Vector2(500, 111), Vector2(544, 158), Vector2(584, 205),
		Vector2(567, 238), Vector2(519, 251), Vector2(490, 283),
		Vector2(444, 270), Vector2(413, 287), Vector2(359, 264),
		Vector2(310, 236), Vector2(235, 208), Vector2(214, 168), Vector2(189, 138)
	]), 1.7)
	_add_portal("TournamentPortal", texture, PackedVector2Array([
		Vector2(1168, 250), Vector2(1201, 204), Vector2(1262, 170),
		Vector2(1338, 120), Vector2(1436, 79), Vector2(1502, 87),
		Vector2(1573, 77), Vector2(1592, 125), Vector2(1586, 177),
		Vector2(1517, 207), Vector2(1461, 246), Vector2(1411, 289),
		Vector2(1334, 329), Vector2(1297, 295), Vector2(1223, 281)
	]), 3.4)
	_add_patch("LeftFloorCrack", texture, PackedVector2Array([
		Vector2(96, 735), Vector2(112, 728), Vector2(270, 682), Vector2(491, 681),
		Vector2(491, 695), Vector2(270, 698), Vector2(124, 741), Vector2(121, 765), Vector2(103, 765)
	]), 2, 2.3)
	_add_patch("RightFloorCrack", texture, PackedVector2Array([
		Vector2(1070, 689), Vector2(1188, 706), Vector2(1210, 719), Vector2(1429, 751),
		Vector2(1427, 766), Vector2(1200, 733), Vector2(1179, 718), Vector2(1070, 701)
	]), 2, 4.6)
	_build_fragments()
	_motes = Node2D.new()
	_motes.name = "RiftMotes"
	_motes.draw.connect(_draw_motes)
	add_child(_motes)
	_update_effects()
	if ambience_stream:
		AudioManager.play_ambience(ambience_stream, 0.0, ambience_volume_db)
		_owns_audio = true

func _add_patch(label: String, texture: Texture2D, outline: PackedVector2Array, kind: int, phase: float) -> Polygon2D:
	var patch := Polygon2D.new()
	patch.name = label
	patch.polygon = outline
	patch.uv = outline
	patch.texture = texture
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/dimension_energy.gdshader")
	material.set_shader_parameter("kind", kind)
	material.set_shader_parameter("phase", phase)
	patch.material = material
	_materials.append(material)
	add_child(patch)
	return patch

func _add_portal(label: String, texture: Texture2D, contour: PackedVector2Array, phase: float) -> void:
	# Triángulos de una cinta: no se dibuja el interior del portal.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles: Array[PackedInt32Array] = []
	for i in range(contour.size()):
		var previous := contour[(i - 1 + contour.size()) % contour.size()]
		var following := contour[(i + 1) % contour.size()]
		var normal := (following - previous).normalized().orthogonal() * 9.0
		points.append(contour[i] + normal)
		points.append(contour[i])
		points.append(contour[i] - normal)
		colors.append(Color(1, 1, 1, 0))
		colors.append(Color.WHITE)
		colors.append(Color(1, 1, 1, 0))
	for i in range(contour.size()):
		var next := (i + 1) % contour.size()
		for side in range(2):
			triangles.append(PackedInt32Array([i * 3 + side, i * 3 + side + 1, next * 3 + side]))
			triangles.append(PackedInt32Array([i * 3 + side + 1, next * 3 + side + 1, next * 3 + side]))
	var patch := _add_patch(label, texture, points, 1, phase)
	patch.polygons = triangles
	patch.vertex_colors = colors

func _build_fragments() -> void:
	for i in range(FRAGMENT_ANCHORS.size()):
		var fragment := Node2D.new()
		fragment.name = "FloatingShard%d" % i
		fragment.position = FRAGMENT_ANCHORS[i]
		var rock := Polygon2D.new()
		rock.polygon = PackedVector2Array([Vector2(-5, -3), Vector2(1, -8), Vector2(6, -2), Vector2(3, 7), Vector2(-3, 4)])
		rock.color = Color("47316d")
		fragment.add_child(rock)
		var face := Polygon2D.new()
		face.polygon = PackedVector2Array([Vector2(-5, -3), Vector2(1, -8), Vector2(2, -1), Vector2(-3, 4)])
		face.color = Color("9470b4")
		fragment.add_child(face)
		fragment.scale = Vector2.ONE * [0.8, 0.65, 0.5][i]
		add_child(fragment)
		_fragments.append(fragment)

func _process(delta: float) -> void:
	elapsed += delta * speed
	_update_effects()

func _update_effects() -> void:
	var amount := intensity * (0.35 if reduced_effects else 1.0)
	for material in _materials:
		material.set_shader_parameter("clock", elapsed)
		material.set_shader_parameter("strength", amount)
		material.set_shader_parameter("pulse_frequency", pulse_frequency)
	for i in range(_fragments.size()):
		var offset := sin(elapsed * (0.63 + float(i) * 0.13) + float(i) * 2.1)
		_fragments[i].position = FRAGMENT_ANCHORS[i] + Vector2(0.0, roundf(offset * oscillation_pixels * amount / _source_scale))
		_fragments[i].visible = amount > 0.0
	if _motes:
		_motes.queue_redraw()

func _draw_motes() -> void:
	if not reduced_effects:
		# Alternate the two portal links. Each pulse unwinds toward the central rift.
		for portal in 2:
			var origin := Vector2(395, 242) if portal == 0 else Vector2(1344, 248)
			var phase := fposmod(elapsed * 0.19 + portal * 0.5, 1.0)
			if phase >= 0.60:
				continue
			var lead := phase / 0.60
			var last := origin
			for segment in 13:
				var u := clampf(lead - (12 - segment) * 0.018, 0, 1)
				var bend := sin(PI * u)
				var point := origin.lerp(CENTER, u)
				point.y += bend * (71.0 + 8.0 * sin(u * TAU * 3.0 - elapsed * 2.0))
				if segment > 0 and last.distance_squared_to(point) > 1:
					var alpha := sin(PI * lead) * intensity * float(segment) / 12.0
					_motes.draw_line(last.round(), point.round(), Color(0.76, 0.40, 1, alpha * 0.30), 5)
					_motes.draw_line(last.round(), point.round(), Color(0.98, 0.81, 1, alpha), 2)
				last = point
		for i in 12:
			var orbit := elapsed * (0.55 + (i % 3) * 0.12) + i * 2.39
			var radius := 52.0 + i * 6.0
			var head := CENTER + Vector2(cos(orbit), sin(orbit) * 0.43) * radius
			var tail := CENTER + Vector2(cos(orbit - 0.15), sin(orbit - 0.15) * 0.43) * radius
			_motes.draw_line(tail.round(), head.round(), Color(0.81, 0.53, 1, 0.53 * intensity), 2)

	var count := mini(particle_count, 3) if reduced_effects else particle_count
	for i in range(clampi(count, 0, MOTE_ANCHORS.size())):
		var progress := fposmod(elapsed * 0.095 + float(i) * 0.137, 1.0)
		var point := MOTE_ANCHORS[i].lerp(CENTER, progress * 0.65).round()
		var alpha := sin(progress * PI) * particle_opacity * intensity * (0.35 if reduced_effects else 1.0)
		_motes.draw_rect(Rect2(point, Vector2(2, 2)), Color(0.85, 0.52, 1.0, alpha))

func _notification(what: int) -> void:
	if _owns_audio and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]:
		var player := AudioManager.get_node_or_null("AmbiencePlayer") as AudioStreamPlayer
		if player:
			player.stream_paused = what == NOTIFICATION_PAUSED

func _exit_tree() -> void:
	if _owns_audio:
		AudioManager.stop_ambience(0.0)
