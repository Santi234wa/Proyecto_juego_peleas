extends Node
## Plays only the official opening song through AudioManager so it continues uninterrupted into the menus.

func _ready() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_music"):
		am.play_music(am.MENU_THEME, 0.0, -13.0)

func play_cue(_id: String) -> void:
	pass

func stop_all() -> void:
	pass
