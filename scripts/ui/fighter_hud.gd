extends Control
var health_ui: Node
var fighter: Node
var right_side := false
var energy := 0.0
var ki_above_threshold := false
var full_flash := 0.0
var portrait: Texture2D
var portrait_region := Rect2()
var font: Font = preload("res://assets/ui/brand/game_text.tres")
const GOLD := Color("ffd23f")
const INK := Color("151515")

func bind(source: Node) -> void:
	health_ui = source
	fighter = source._character_node
	right_side = source.is_player_2
	var cur_e = fighter.get("current_energy")
	energy = (float(cur_e) if cur_e != null else 0.0) / max_energy()
	ki_above_threshold = fighter.current_energy >= GameData.ULTIMATE_KI_COST
	var id: String = fighter.data.id if fighter.data else "dummy"
	if id == "goku_echo": id = "goku"
	var path := "res://assets/ui/menu/banner_%s.png" % id
	if ResourceLoader.exists(path):
		portrait = load(path)
		# Crop existing manga artwork to the face, preserving its proportions.
		var crop := Rect2(0.20,0.055,0.53,0.41) if id == "goku" else Rect2(0.22,0.045,0.57,0.455)
		portrait_region = Rect2(crop.position*portrait.get_size(),crop.size*portrait.get_size())
	fighter.energy_changed.connect(_energy_changed)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position.x = 22 if right_side else -22
	var entrance := create_tween()
	entrance.tween_property(self,"position:x",0.0,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _energy_changed(current: float, _maximum: float) -> void:
	var above := current >= GameData.ULTIMATE_KI_COST
	if above and not ki_above_threshold:
		full_flash = 0.25
	ki_above_threshold = above

func max_energy() -> float:
	return maxf(1,fighter.data.max_energy) if fighter.data else 100.0

func ultimate_status() -> String:
	if not is_instance_valid(fighter) or not fighter.has_method("can_ultimate"):
		return "unavailable"
	var sm := fighter.get("state_machine") as Node
	var state: String = sm.current_state.name if sm and sm.current_state else ""
	if state == "Ultimate": return "active"
	return "ready" if fighter.can_ultimate() and state in ["Idle","Walk"] else "unavailable"

func _process(delta: float) -> void:
	if not is_instance_valid(fighter): return
	var cur_e = fighter.get("current_energy")
	if cur_e == null: return
	energy = move_toward(energy, float(cur_e) / max_energy(), delta * 5.0)
	full_flash = maxf(0,full_flash-delta)
	queue_redraw()

func point(v: Vector2) -> Vector2:
	return Vector2(1152-v.x,v.y) if right_side else v

func poly(points: Array, color: Color, border: Color = Color.TRANSPARENT) -> void:
	var p := PackedVector2Array()
	for v in points: p.append(point(v))
	draw_colored_polygon(p,color)
	if border.a > 0:
		p.append(p[0]); draw_polyline(p,border,2,true)

func bar(x: float,y: float,w: float,h: float,ratio: float,color: Color) -> void:
	var end := w*clampf(ratio,0,1)
	if end <= 0: return
	poly([Vector2(x,y),Vector2(x+end,y),Vector2(x+end- minf(10,end),y+h),Vector2(x,y+h)],color)

func label(x: float,y: float,w: float,text: String,size_px: int,color: Color) -> void:
	var left := 1152-x-w if right_side else x
	draw_string(font,Vector2(left,y),text,HORIZONTAL_ALIGNMENT_CENTER,w,size_px,color)

func _draw() -> void:
	if not is_instance_valid(fighter): return
	var hp: float = health_ui.value / maxf(1,health_ui.max_value)
	var ghost: float = health_ui._ghost_bar.value / maxf(1,health_ui.max_value) if health_ui._ghost_bar else hp
	poly([Vector2(11,17),Vector2(96,17),Vector2(83,95),Vector2(4,95)],INK,INK)
	poly([Vector2(16,12),Vector2(94,12),Vector2(81,88),Vector2(8,88)],Color("3a2f55"),GOLD)
	if portrait:
		var target := Rect2(Vector2(20,17),Vector2(59,66))
		if right_side: target.position.x = 1152-79
		var crop := portrait_region
		var aspect := target.size.x/target.size.y
		if crop.size.x/crop.size.y > aspect:
			crop.position.x += (crop.size.x-crop.size.y*aspect)/2
			crop.size.x = crop.size.y*aspect
		else:
			crop.position.y += (crop.size.y-crop.size.x/aspect)/2
			crop.size.y = crop.size.x/aspect
		draw_texture_rect_region(portrait,target,crop)
	else:
		label(20,61,59,"?",36,GOLD)
	poly([Vector2(10,91),Vector2(209,91),Vector2(194,117),Vector2(20,117)],INK,GOLD)
	label(20,110,175,fighter.data.display_name.to_upper() if fighter.data else fighter.name.to_upper(),18,Color.WHITE)
	poly([Vector2(100,26),Vector2(506,26),Vector2(482,65),Vector2(88,65)],INK,INK)
	poly([Vector2(101,25),Vector2(504,25),Vector2(482,62),Vector2(90,62)],GOLD,INK)
	bar(103,32,382,23,1,Color("25202f"))
	bar(103,32,382,23,ghost if hp > 0 else 0.0,Color("f28c28"))
	var color := Color("40d55c") if hp>0.5 else (GOLD if hp>0.25 else Color("eb454e"))
	bar(103,32,382,23,hp,color)
	for i in range(1,6):
		var x := 103+i*63
		draw_line(point(Vector2(x,33)),point(Vector2(x-4,40)),INK,1)
	poly([Vector2(101,68),Vector2(414,68),Vector2(402,88),Vector2(93,88)],Color("3a2f55"),INK)
	bar(104,72,294,11,1,Color("191224"))
	bar(104,72,294,11,energy,Color("42d9ef") if full_flash<=0 else Color.WHITE)
	var mark := 104+294*GameData.ULTIMATE_KI_COST/max_energy()
	draw_line(point(Vector2(mark,70)),point(Vector2(mark-4,86)),GOLD,2)
	label(91,23,40,"HP",12,GOLD)
	label(410,84,27,"KI",12,Color("65eaff"))
	var active := ultimate_status() == "active"
	var ready := ultimate_status() == "ready"
	poly([Vector2(443,70),Vector2(480,70),Vector2(472,95),Vector2(435,95)],GOLD if ready else (Color("f28c28") if active else Color("3a2f55")),INK)
	label(439,88,35,"U",18,INK if ready or active else Color("91849b"))
	var wins: int = GameData.round_wins.get("player2" if right_side else "player1",0)
	var count := maxi(1,GameData.rounds_to_win)
	var step := minf(20,200.0/count)
	for i in range(count):
		var x := 230+i*step
		poly([Vector2(x,100),Vector2(x+step-4,100),Vector2(x+step-7,112),Vector2(x-3,112)],GOLD if i<wins else Color("3a2f55"),INK)
