extends Node
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var admin := preload("res://scripts/storage/admin_service.gd").new()
	var owner := ConfigFile.new()
	owner.set_value("owner","sid",admin.sid())
	owner.save("user://admin_access.cfg")
	var ui = load("res://scenes/ui/sqlite_admin.tscn").instantiate()
	add_child(ui)
	DirAccess.make_dir_recursive_absolute("user://visual")
	for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1024,768)]:
		get_viewport().size=dimensions
		ui.show_section(0)
		await get_tree().create_timer(0.3).timeout
		var scroll: ScrollContainer = ui.column.get_parent()
		check(scroll.get_v_scroll_bar().max_value<=scroll.size.y+1,"Summary fits without vertical cutoff")
		check(ui.canvas.position.x>=0 and ui.canvas.position.y>=0,"Uniform viewport fit")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://visual/summary_"+str(dimensions.x)+".png")
	# Zero-data chart is a distinct, supported visual state.
	var chart := preload("res://scripts/ui/admin_avatar_chart.gd").new()
	add_child(chart)
	await get_tree().process_frame
	chart.free()
	ui.profile_form({})
	check(not ui.column.find_children("*","LineEdit",true,false).is_empty(),"Profile form remains usable")
	ui.show_section(4)
	check(ui.navigation_buttons[4].selected,"Navigation tracks active section")
	ui.free()
	print("ADMIN_VISUAL passed")
	get_tree().quit()
func check(value: bool, label_: String) -> void:
	if not value:
		push_error(label_)
		get_tree().quit(1)
