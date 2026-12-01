extends Node2D
## Drawn in a 1152x648 composition, with deterministic particles and original art.
const GOLD := Color("ffd23f")
const ORANGE := Color("f28c28")
const VIOLET := Color("aa62ff")
const INK := Color("100b1d")
var clock := 0.0
var skip_progress := 0.0
var reduced_effects := false
var maps: Array[Texture2D] = []
var banners: Array[Texture2D] = []
var frames: Array[SpriteFrames] = []
var logo: Texture2D
var names := ["GOKU","NARUTO","MADARA","VEGETTO"]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["valle_del_fin","torneo_artes_marciales","dimension_ecos"]:
		maps.append(load("res://assets/maps/%s.png"%id))
	for id in ["goku","naruto","madara","vegetto"]:
		banners.append(load("res://assets/ui/menu/banner_%s.png"%id))
		var character = load("res://scenes/characters/%s.tscn"%id).instantiate()
		frames.append(character.get_node("AnimatedSprite2D").sprite_frames)
		character.free()
	logo = load("res://assets/ui/menu/logo_dragon_ball_ecos.png")

func _process(_delta: float) -> void: queue_redraw()
func curve(value: float) -> float: return 1.0-pow(1.0-clampf(value,0,1),3)
func polygon(points: Array, color: Color) -> void: draw_colored_polygon(PackedVector2Array(points),color)
func image_poly(points: Array, texture: Texture2D, tint: Color, offset := Vector2.ZERO) -> void:
	var uv := PackedVector2Array()
	for point in points: uv.append((point+offset)/Vector2(1152,648))
	draw_polygon(PackedVector2Array(points),PackedColorArray([tint]),uv,texture)
func caption(text: String, point: Vector2, font_size: int, color: Color, width := -1.0) -> void:
	draw_string(ThemeDB.fallback_font,point,text,HORIZONTAL_ALIGNMENT_LEFT,width,font_size,color)

func _draw() -> void:
	if maps.is_empty(): return
	draw_rect(Rect2(0,0,1152,648),INK)
	var t := clock
	var visible_world := clampf((t-0.9)*0.4,0,0.42)
	if t>=7.0: visible_world = 0.20
	draw_texture_rect(maps[2],Rect2(-10+sin(t*0.25)*10,-8,1172,664),false,Color(0.65,0.46,0.85,visible_world))
	_particles(t)
	_rifts(t)
	if t>=2 and t<5.65: _warriors(t)
	if t>=5 and t<7.7: _collision(t)
	if t>=7: _title(t)
	# Ink letterbox and a quiet progress cue; the composition stays readable.
	draw_rect(Rect2(0,0,1152,30),Color("08060f"))
	draw_rect(Rect2(0,610,1152,38),Color("08060f"))
	caption("MANTÉN ENTER PARA OMITIR",Vector2(852,633),14,Color("c7b6da"))
	draw_line(Vector2(852,641),Vector2(1119,641),Color("453252"),2)
	if skip_progress>0: draw_line(Vector2(852,641),Vector2(852+267*skip_progress,641),GOLD,2)
	if t<2:
		caption("DOS UNIVERSOS / UNA FRACTURA",Vector2(46,580),15,Color(0.7,0.58,0.8,clampf(t-0.5,0,1)))

func _particles(t: float) -> void:
	for i in range(62):
		var x := fposmod(i*193.7+t*(9+i%5),1152)
		var y := fposmod(i*79.3-t*(8+i%7),580)+30
		var alpha := (0.22+0.35*sin(i*1.3+t)*sin(i*1.3+t))*minf(1,t)
		draw_rect(Rect2(Vector2(x,y).round(),Vector2(2,2) if i%4 else Vector2(3,3)),Color(ORANGE if i%3 else VIOLET,alpha))

func _rifts(t: float) -> void:
	var open := curve((t-0.7)/1.25)
	var phase := t>=5 and t<7.5
	var extent := (135.0 if phase else 34.0)*open
	for i in range(3):
		var x := 330.0+i*245
		var points := [Vector2(x+40,95),Vector2(x+extent*0.45,205),Vector2(x+extent*0.72,255),Vector2(x+extent*0.47,315),Vector2(x+extent*0.62,382),Vector2(x+extent*0.15,455),Vector2(x-35,554),Vector2(x-extent*0.47,447),Vector2(x-extent*0.69,392),Vector2(x-extent*0.40,322),Vector2(x-extent*0.57,264),Vector2(x-extent*0.12,192)]
		if phase:
			image_poly(points,maps[i],Color(0.8,0.65,1,0.75),Vector2(sin(t+i)*26,0))
			var outline := PackedVector2Array(points); outline.append(outline[0])
			draw_polyline(outline,Color(VIOLET,0.65),2)
		var seam := PackedVector2Array([Vector2(x-80,550),Vector2(x+25,389),Vector2(x-12,302),Vector2(x+95,104)])
		draw_polyline(seam,Color(VIOLET,0.11*open),14)
		draw_polyline(seam,Color(VIOLET,0.65*open),3)
		draw_polyline(seam,Color(0.83,0.72,1,0.7*open),1)
	if t<2.1:
		var width := 570*curve((t-0.25)/1.0)
		draw_line(Vector2(576-width,324),Vector2(576+width,324),Color(VIOLET,0.17),9)
		draw_line(Vector2(576-width,324),Vector2(576+width,324),Color(GOLD,0.8),2)

func _warriors(t: float) -> void:
	var exit := curve((t-5)/0.6)
	for i in range(4):
		var arrival := curve((t-2-i*0.43)/0.48)
		if arrival<=0: continue
		var side := -1.0 if i%2==0 else 1.0
		var x := -23+i*290+(1-arrival)*side*650+exit*side*1100
		var y := 93+(1-arrival)*(-170 if i%2==0 else 170)
		var color := ORANGE if i%2==0 else VIOLET
		var p := [Vector2(x+64,y),Vector2(x+337,y),Vector2(x+255,y+470),Vector2(x-18,y+470)]
		polygon(p,Color("1c132b"))
		# Use the existing banner as a clipped portrait, never stretch a new face.
		var uv := PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
		draw_polygon(PackedVector2Array(p),PackedColorArray([Color(0.65,0.55,0.7,0.55)]),uv,banners[i])
		for j in range(7):
			var ly := y+28+j*48
			draw_line(Vector2(x+50,ly),Vector2(x+245,ly-20),Color(color,0.15),1)
		var border := PackedVector2Array(p); border.append(border[0])
		draw_polyline(border,color,3)
		var animation := "idle"
		var n := frames[i].get_frame_count(animation)
		var frame := int((t-2)*frames[i].get_animation_speed(animation))%maxi(1,n)
		var texture := frames[i].get_frame_texture(animation,frame)
		var factor := 4
		var dimensions := texture.get_size()*factor
		var position := Vector2(x+145-dimensions.x/2,y+278-dimensions.y/2).round()
		draw_texture_rect(texture,Rect2(position,dimensions),false)
		polygon([Vector2(x+8,y+378),Vector2(x+281,y+378),Vector2(x+264,y+421),Vector2(x-5,y+421)],color)
		caption(names[i],Vector2(x+23,y+409),27,INK)
	caption("CUATRO GUERREROS. UN MISMO ECO.",Vector2(350,65),19,GOLD)

func _collision(t: float) -> void:
	var advance := curve((t-5.35)/0.95)
	var burst := clampf((t-6.25)/0.65,0,1)
	for side in [-1,1]:
		var x: float = 576+side*(590*(1-advance))
		var color := ORANGE if side<0 else VIOLET
		for j in range(5):
			var y := 324+(j-2)*7
			draw_line(Vector2(x+side*340,y),Vector2(x,y),Color(color,0.18+(0.3 if j==2 else 0)),3)
		polygon([Vector2(x-side*21,324),Vector2(x+side*22,310),Vector2(x+side*100,324),Vector2(x+side*22,338)],color)
	if burst>0:
		var alpha := 1-burst
		for j in range(20):
			var angle := j*TAU/20
			var direction := Vector2(cos(angle),sin(angle))
			var p := Vector2(576,324)+direction*burst*500
			draw_line(p-direction*40,p,Color(GOLD if j%2 else VIOLET,alpha),2)
		var length := 70+burst*900
		polygon([Vector2(576-length,324),Vector2(562,305),Vector2(576,240),Vector2(590,305),Vector2(576+length,324),Vector2(590,343),Vector2(576,408),Vector2(562,343)],Color(0.93,0.83,1,alpha*0.65))

func _title(t: float) -> void:
	var enter := curve((t-7)/0.35)
	var settle := 1.0+0.18*(1-enter)-0.014*sin(clampf(t-7.35,0,0.3)*PI/0.3)
	var dimensions := logo.get_size()*(720.0/logo.get_width())*settle
	var center := Vector2(576,319+(1-enter)*-45)
	draw_texture_rect(logo,Rect2(center-dimensions/2+Vector2(8,10),dimensions),false,Color(0,0,0,0.75*enter))
	draw_texture_rect(logo,Rect2(center-dimensions/2,dimensions),false,Color(1,1,1,enter))
	if t>7.45:
		caption("LOS MUNDOS CAMBIAN. LOS GUERREROS PERMANECEN.",Vector2(296,510),17,Color("d4c2e8"))
		for side in [-1,1]: draw_line(Vector2(576+side*260,543),Vector2(576+side*70,543),ORANGE,2)
