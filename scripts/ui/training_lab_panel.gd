extends Control
var lab: Node
var font: Font = preload("res://assets/ui/brand/game_text.tres")
const GOLD := Color("ffd23f")
const CYAN := Color("42d9ef")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func box(rect: Rect2, color: Color, border: Color) -> void:
	var x:=rect.position.x
	var y:=rect.position.y
	var w:=rect.size.x
	var h:=rect.size.y
	var points:=PackedVector2Array([Vector2(x+10,y),Vector2(x+w,y),Vector2(x+w-10,y+h),Vector2(x,y+h)])
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,border,2,true)

func text_at(x: float,y: float,text: String,px: int=16,color: Color=Color.WHITE) -> void:
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func key_for(action: String) -> String:
	for event in InputMap.action_get_events(InputManager.ACTIONS[1][action]):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
	return "—"

func _draw() -> void:
	if not lab: return
	box(Rect2(14,610,1124,29),Color("151515"),Color("3a2f55"))
	text_at(30,630,"F2  RIVAL: "+lab.MODES[lab.dummy_mode],14,GOLD)
	text_at(325,630,"F3 Reiniciar    F4 Panel    F5 Borrar datos    Esc Pausa",14)
	text_at(905,630,"KI + VIDA INFINITOS",14,CYAN)
	if not lab.expanded: return
	box(Rect2(18,135,236,234),Color(0.07,0.045,0.12,0.94),Color("3a2f55"))
	box(Rect2(18,135,236,30),GOLD,GOLD)
	text_at(36,156,"LABORATORIO ECOS",17,Color("151515"))
	text_at(34,194,"%02d" % lab.hits,30,GOLD if lab.chain_time>0 else Color.WHITE)
	text_at(88,190,"GOLPES EN CADENA",12)
	text_at(88,207,"Ventana: 0,9 s entre impactos",10,Color("b4a6c6"))
	text_at(34,236,"Daño de cadena",14)
	text_at(181,236,"%.1f" % lab.chain_damage,16,CYAN)
	text_at(34,260,"Último golpe: %.1f" % lab.last_damage,14)
	text_at(34,285,"Récord: %d golpes / %.1f" % [lab.best_hits,lab.best_damage],14,GOLD)
	text_at(34,309,"Bloqueados: %d" % lab.blocked_hits,14)
	if lab.chain_time>0:
		draw_rect(Rect2(34,325,198*lab.chain_time/0.9,3),CYAN)
	var attack_key:=key_for("attack")
	text_at(28,360,"Prueba: %s  ›  %s  ›  %s" % [attack_key,attack_key,attack_key],14,GOLD)
	box(Rect2(895,135,239,212),Color(0.07,0.045,0.12,0.94),Color("3a2f55"))
	text_at(914,159,"DOMINA A TU LUCHADOR",15,GOLD)
	var names: Array[String]=["Encadena 3 golpes", "Transformación · "+key_for("transform"), "Ultimate · "+key_for("ultimate"), "Especial · "+key_for("special"),"Guardia perfecta · "+key_for("block")]
	if lab.p1.data.transform_name.is_empty(): names[1]="Bloquea un golpe · "+key_for("block")
	for i in range(5):
		text_at(914,188+i*26,("✓  " if lab.goals[i] else "·  ")+names[i],14,CYAN if lab.goals[i] else Color.WHITE)
	text_at(914,326,"Bloquea justo antes del golpe",12,Color("b4a6c6"))
	box(Rect2(240,566,672,30),Color(0.07,0.045,0.12,0.94),Color("3a2f55"))
	text_at(258,586,"P1  "+"  ‹  ".join(lab.history) if not lab.history.is_empty() else "P1  Historial de entradas — prueba un combo",14,CYAN)
