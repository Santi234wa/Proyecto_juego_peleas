extends Control

var selected := 0
var shifts := [0.0, 0.0, 0.0, 0.0, 0.0]
var font: Font = preload("res://assets/ui/brand/game_text.tres")
const YELLOW := Color("ffd23f")
const BLACK := Color("151515")
const ORANGE := Color("f28c28")
const TITLES := ["CONTINUAR", "REINICIAR", "PERSONAJES", "MENÚ PRINCIPAL", ""]

func shape(points: Array, color: Color, border: Color = Color.TRANSPARENT, width: float = 2) -> void:
	var polygon := PackedVector2Array(points)
	draw_colored_polygon(polygon, color)
	if border.a > 0:
		polygon.append(polygon[0])
		draw_polyline(polygon, border, width, true)

func button_polygon(index: int) -> PackedVector2Array:
	var y := 225 + index * 64
	var x: float = 28 + shifts[index]
	return PackedVector2Array([Vector2(x + 12, y), Vector2(x + 390, y), Vector2(x + 375, y + 52), Vector2(x, y + 52)])

func _draw() -> void:
	shape([Vector2(0,18), Vector2(440,18), Vector2(498,327), Vector2(450,636), Vector2(0,636)], BLACK)
	shape([Vector2(0,8), Vector2(426,8), Vector2(482,320), Vector2(432,624), Vector2(0,624)], Color("21162f"), BLACK, 12)
	shape([Vector2(0,8), Vector2(426,8), Vector2(482,320), Vector2(432,624), Vector2(0,624)], Color("21162f"), YELLOW, 3)
	for i in range(3):
		var x := 30 + i * 25
		shape([Vector2(x,45),Vector2(x+13,45),Vector2(x+32,23),Vector2(x+19,23)], ORANGE)
	shape([Vector2(0,91),Vector2(533,91),Vector2(459,196),Vector2(0,196)], BLACK)
	shape([Vector2(0,80),Vector2(520,80),Vector2(446,185),Vector2(0,185)], YELLOW, BLACK, 4)
	draw_string(preload("res://assets/ui/brand/ecos.fnt"),Vector2(35,160),"PAUSA",HORIZONTAL_ALIGNMENT_LEFT,-1,76,Color.WHITE)
	shape([Vector2(0,193),Vector2(360,193),Vector2(345,209),Vector2(0,209)], ORANGE)
	for i in range(TITLES.size()):
		var polygon := button_polygon(i)
		draw_colored_polygon(polygon, YELLOW if i == selected else Color("3a2f55"))
		polygon.append(polygon[0])
		draw_polyline(polygon,YELLOW if i==selected else Color("8f75ad"),2,true)
		var y := 225 + i * 64
		var x: float = 28 + shifts[i]
		if i == selected:
			shape([Vector2(x+19,y+16),Vector2(x+33,y+26),Vector2(x+19,y+36)],BLACK)
		draw_string(font,Vector2(x+49,y+35),("FPS (F7) · " + ("SÍ" if get_meta("fps_enabled", false) else "NO") if i == 4 else TITLES[i]),HORIZONTAL_ALIGNMENT_LEFT,-1,25,BLACK if i==selected else Color.WHITE)
		for j in range(2):
			var dx := x+350+j*9
			draw_line(Vector2(dx,y+8),Vector2(dx-10,y+44),BLACK if i==selected else ORANGE,3)
	draw_line(Vector2(30,556),Vector2(410,556),ORANGE,3)
	draw_string(font,Vector2(30,582),"COMBATE EN PAUSA",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("b5a3c8"))
	draw_string(font,Vector2(30,605),get_meta("help", "↑ ↓ Navegar · Enter Confirmar · Esc Continuar"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
