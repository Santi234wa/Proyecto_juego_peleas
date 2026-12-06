extends Node
func _ready() -> void:
	call_deferred("run")
func capture(ui: Control, filename: String) -> void:
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://" + filename + ".png")
func run() -> void:
	assert(not DirAccess.dir_exists_absolute(Profiles.ROOT))
	Profiles.prepare()
	Profiles.create_profile("Jugador uno","vegetto")
	var first := Profiles.active
	SaveManager.grant_reward("",240)
	Profiles.create_profile("Jugador dos","naruto")
	var second := Profiles.active
	var ui := load(Profiles.LOGIN).instantiate() as Control
	add_child(ui)
	await capture(ui,"01_inicial")
	ui.select_profile(first)
	await capture(ui,"02_primero")
	assert(ui.identity.text=="Jugador uno" and ui.facts.text.contains("240"))
	assert(ui.portrait.texture.atlas.resource_path.ends_with("banner_vegetto.png"))
	ui.select_profile(second)
	await capture(ui,"03_segundo")
	assert(ui.identity.text=="Jugador dos")
	assert(ui.portrait.texture.atlas.resource_path.ends_with("banner_naruto.png"))
	for avatar in Profiles.AVATARS:
		ui.show_avatar(avatar,avatar)
		await capture(ui,"encuadre_"+avatar)
		assert(ui.portrait.texture.atlas.resource_path.ends_with("banner_%s.png" % avatar))
	ui.show_avatar("unknown","Fallback")
	assert(ui.portrait.texture.atlas.resource_path.ends_with("banner_goku.png"))
	ui.create_form()
	await capture(ui,"04_creacion")
	for i in 7:
		Profiles.create_profile("Jugador " + ["tres","cuatro","cinco","seis","siete","ocho","nueve"][i],"goku")
	ui.list_profiles()
	await capture(ui,"05_varios")
	assert(ui.cards.size()==9)
	ui.cards[first].grab_focus()
	assert(ui.selected_id==first)
	ui.cards[second].pressed.emit()
	assert(ui.selected_id==second)
	Profiles.choose(first)
	ui.details()
	assert(ui.portrait.texture.atlas.resource_path.ends_with("banner_vegetto.png"))
	await capture(ui,"06_ajustes")
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1024,768)]:
		get_viewport().size=dims
		ui.list_profiles()
		await capture(ui,"res_" + str(dims.x))
		assert(ui.canvas.position.x>=0 and ui.canvas.position.y>=0)
	ui.free()
	print("PROFILE_UI passed")
	get_tree().quit()
