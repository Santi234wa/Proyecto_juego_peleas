extends CanvasLayer
var fighter: Node2D
var caption := "¡GUARDIA PERFECTA!"
var accent := Color(0.25,0.9,1)
var age := 0.0
var visual: Control
const DURATION := 0.55

func _ready() -> void:
	layer=105
	visual=Control.new()
	visual.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(visual)
	visual.draw.connect(_draw_effect)

func _process(delta: float) -> void:
	age+=delta
	if age>=DURATION or not is_instance_valid(fighter):
		queue_free()
		return
	visual.queue_redraw()

func _draw_effect() -> void:
	if not is_instance_valid(fighter): return
	var center:=fighter.get_global_transform_with_canvas().origin+Vector2(0,-30)
	var fade:=1.0-age/DURATION
	var tint := Color(accent, fade)
	if age<0.24:
		var radius:=20+age*150
		visual.draw_arc(center,radius,0,TAU,16,tint,3,true)
		for i in range(8):
			var ray:=Vector2.from_angle(i*TAU/8)
			visual.draw_line(center+ray*radius,center+ray*(radius+12),Color(1,1,1,fade),2,true)
	var label_pos:=center+Vector2(-91,-70-age*25)
	label_pos.x=clampf(label_pos.x,8,maxf(8,get_viewport().get_visible_rect().size.x-190))
	visual.draw_style_box(_style(fade),Rect2(label_pos+Vector2(-6,-22),Vector2(192,33)))
	visual.draw_string(preload("res://assets/ui/brand/game_text.tres"),label_pos,caption,HORIZONTAL_ALIGNMENT_CENTER,180,16,tint)

func _style(alpha: float) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.07,0.04,0.12,alpha*0.92)
	style.border_color=Color(accent,alpha)
	style.set_border_width_all(2)
	return style
