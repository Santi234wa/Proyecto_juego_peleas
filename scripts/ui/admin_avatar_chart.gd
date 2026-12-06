extends Control
var distribution: Dictionary = {}
const COLORS := [Color("#ffd23f"),Color("#8a47df"),Color("#5edbff"),Color("#f28c28")]
func _draw() -> void:
	var total := 0.0
	for value in distribution.values(): total+=float(value)
	var center := Vector2(50,44)
	if total==0:
		draw_arc(center,31,0,TAU,64,Color("#463152"),14,true)
		draw_string(preload("res://assets/ui/brand/game_text.tres"),Vector2(112,55),"Sin datos",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#c2accf"))
		return
	var start := -PI/2
	var index := 0
	for key in distribution:
		var fraction := float(distribution[key])/total
		draw_arc(center,31,start,start+TAU*fraction,48,COLORS[index%4],14,true)
		draw_rect(Rect2(112,12+index*20,9,9),COLORS[index%4])
		draw_string(preload("res://assets/ui/brand/game_text.tres"),Vector2(127,21+index*20),"%s · %d" % [str(key).capitalize(),distribution[key]],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
		start+=TAU*fraction
		index+=1
	var number := str(int(total))
	draw_string(preload("res://assets/ui/brand/game_text.tres"),center+Vector2(-8*number.length(),6),number,HORIZONTAL_ALIGNMENT_LEFT,-1,27,Color.WHITE)
