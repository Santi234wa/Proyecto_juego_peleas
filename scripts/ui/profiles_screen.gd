extends "res://scripts/ui/profile_layout.gd"

var portrait := TextureRect.new()
var identity := Label.new()
var listing := true
var selected_id := ""
var cards := {}
var actions := GridContainer.new()
var continue_button: Button
var facts := Label.new()
var leaving := false
var avatar_transition: Tween
var progress := ProgressBar.new()


func _ready() -> void:
	setup("PERFILES DE JUGADOR")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.clip_contents = true
	place(portrait, Rect2(30,87,268,179))
	identity.add_theme_font_size_override("font_size", 23)
	place(identity, Rect2(44,267,245,40))
	_update_portrait("goku")
	facts.add_theme_font_size_override("font_size", 14)
	facts.modulate = MUTED
	place(facts,Rect2(45,312,245,156))
	progress.show_percentage = false
	progress.max_value = 6
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#40214f")
	progress.add_theme_stylebox_override("background",track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	progress.add_theme_stylebox_override("fill",fill)
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(progress,Rect2(46,357,238,7))
	actions.columns = 2
	actions.add_theme_constant_override("h_separation",12)
	actions.add_theme_constant_override("v_separation",7)
	place(actions,Rect2(344,389,570,91))
	var scroll := column.get_parent() as ScrollContainer
	scroll.position = Vector2(338,91)
	scroll.size = Vector2(580,211)
	scroll.follow_focus = true
	if Profiles.prepare():
		list_profiles()
	else:
		list_profiles()
		notice.text = Profiles.issue
		button(column,"Reintentar",func(): get_tree().reload_current_scene())

func _avatar_texture(avatar: String) -> AtlasTexture:
	var id := avatar if avatar in Profiles.AVATARS else "goku"
	var art: Texture2D = load("res://assets/ui/menu/banner_%s.png" % id)
	# Faces occupy the upper part of these tall manga banners.
	var framed := AtlasTexture.new()
	framed.atlas = art
	framed.region = Rect2(Vector2.ZERO,art.get_size()*Vector2(1.0,0.58))
	return framed

func _update_portrait(avatar: String) -> void:
	portrait.texture = _avatar_texture(avatar)

func show_avatar(id: String, title: String) -> void:
	_update_portrait(id)
	identity.text = title
	facts.text = "Avatar · " + id.capitalize()
	animate_identity()

func animate_identity() -> void:
	if avatar_transition and avatar_transition.is_valid():
		avatar_transition.kill()
	identity.modulate.a = 0.35
	facts.modulate.a = 0.35
	avatar_transition = create_tween().set_parallel(true)
	avatar_transition.tween_property(identity,"modulate:a",1.0,0.14)
	avatar_transition.tween_property(facts,"modulate:a",1.0,0.14)

func clear_column() -> void:
	super.clear_column()
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	if is_instance_valid(continue_button):
		continue_button.queue_free()
	continue_button = null
	var scroll := column.get_parent() as ScrollContainer
	scroll.size.y = 211 if listing else 382

func list_profiles() -> void:
	listing = true
	clear_column()
	cards.clear()
	var ids := Array(Profiles.ids())
	var recent := Profiles.remembered()
	if recent in ids:
		ids.erase(recent)
		ids.push_front(recent)
	if selected_id not in ids:
		selected_id = str(ids[0]) if not ids.is_empty() else ""
	for id: String in ids:
		add_card(id)
	continue_button = button(canvas,"CONTINUAR   ❯❯",func(): enter(selected_id))
	continue_button.position = Vector2(338,311)
	continue_button.size = Vector2(580,60)
	continue_button.disabled = selected_id.is_empty()
	continue_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	continue_button.add_theme_font_size_override("font_size",30)
	button(actions,"＋ Crear perfil",create_form).custom_minimum_size.x = 278
	button(actions,"Invitado",enter.bind("guest")).custom_minimum_size.x = 278
	var settings := button(actions,"Mi perfil y ajustes",details)
	settings.disabled = Profiles.active.is_empty()
	button(actions,"Volver",back)
	if Profiles.can_admin():
		button(actions,"Laboratorio",func(): get_tree().change_scene_to_file(Profiles.ADMIN))
	select_profile(selected_id)
	notice.text = "↑ ↓  Elegir perfil     Enter  Continuar     Tab  Acciones     Esc  Volver"
	if is_inside_tree() and can_process():
		focus_first.call_deferred()

func add_card(id: String) -> void:
	var cfg := Profiles.data(Profiles.ROOT.path_join(id + ".cfg"))
	var name_ := str(cfg.get_value("profile","name","Jugador"))
	var avatar := str(cfg.get_value("profile","avatar","goku"))
	if avatar not in Profiles.AVATARS: avatar = "goku"
	var card := button(column,"",func(): select_profile(id); cards[id].grab_focus())
	card.custom_minimum_size.y = 66
	card.clip_contents = true
	var image_ := TextureRect.new()
	image_.texture = _avatar_texture(avatar)
	image_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_.position = Vector2(18,5)
	image_.size = Vector2(77,56)
	image_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(image_)
	var label := Label.new()
	label.text = name_
	label.add_theme_font_size_override("font_size",22)
	var subtitle := Label.new()
	subtitle.text = "Cap. %d de 6    /    %d partidas    /    %d victorias" % [cfg.get_value("story","ecos_chapter_index",1),cfg.get_value("stats","matches",0),cfg.get_value("stats","wins",0)]
	subtitle.position = Vector2(109,38)
	subtitle.add_theme_font_size_override("font_size",14)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(subtitle)
	label.position = Vector2(109,8)
	label.size = Vector2(380,54)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(label)
	var marker := Label.new()
	marker.name = "SelectedMark"
	marker.text = "✓"
	marker.modulate = GOLD
	marker.position = Vector2(520,23)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(marker)
	card.focus_entered.connect(select_profile.bind(id))
	card.gui_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_accept") and not event.is_echo():
			card.accept_event()
			enter(id))
	cards[id] = card

func select_profile(id: String) -> void:
	selected_id = id
	if cards.has(id) and not cards[id].has_focus():
		cards[id].grab_focus()
	for key in cards:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#4b294d") if key == id else Color("#251c38")
		style.border_color = GOLD if key == id else Color("#684a7e")
		style.set_border_width_all(2)
		style.border_width_left = 6 if key == id else 2
		cards[key].queue_redraw()
		var focus_style := StyleBoxEmpty.new()
		cards[key].add_theme_stylebox_override("focus", focus_style)
		cards[key].get_node("SelectedMark").visible = key == id
		cards[key].tooltip_text = "Seleccionado" if key == id else "Seleccionar perfil"
	if id.is_empty():
		_update_portrait("goku")
		identity.text = "TU HISTORIA EMPIEZA AQUÍ"
		identity.add_theme_font_size_override("font_size",17)
		facts.text = "Crea un perfil o entra como invitado."
		return
	var cfg := Profiles.data(Profiles.ROOT.path_join(id + ".cfg"))
	identity.add_theme_font_size_override("font_size",23)
	_update_portrait(str(cfg.get_value("profile","avatar","goku")))
	identity.text = str(cfg.get_value("profile","name","Jugador"))
	facts.text = "Avatar · %s\nHistoria · Capítulo %d de 6\n\nPartidas   %d\nVictorias   %d\nMonedas   %d\nÚltima partida · Sin registros" % [str(cfg.get_value("profile","avatar","goku")).capitalize(),cfg.get_value("story","ecos_chapter_index",1),cfg.get_value("stats","matches",0),cfg.get_value("stats","wins",0),cfg.get_value("economy","total_coins",0)]
	progress.value = cfg.get_value("story","ecos_chapter_index",1)
	animate_identity()
	if continue_button: continue_button.disabled = false

func focus_first() -> void:
	if cards.has(selected_id):
		cards[selected_id].grab_focus()
	elif actions.get_child_count():
		actions.get_child(0).grab_focus()

func button(parent: Control, caption: String, callback: Callable) -> Button:
	var b := preload("res://scripts/ui/profile_manga_button.gd").new()
	b.highlight_focus = true
	b.text = caption.to_upper()
	b.custom_minimum_size.y = 39
	b.add_theme_font_size_override("font_size",17)
	parent.add_child(b)
	_connect_button_audio(b, caption)
	b.pressed.connect(callback)
	return b

func _draw() -> void:
	super._draw()
	if not canvas: return
	var frame := PackedVector2Array([Vector2(27,83),Vector2(309,88),Vector2(301,479),Vector2(29,482)])
	draw_colored_polygon(frame,Color("#1a1029"))
	frame.append(frame[0])
	draw_polyline(frame,GOLD,4,true)
	draw_line(Vector2(32,484),Vector2(300,481),ORANGE,3)
	draw_colored_polygon(PackedVector2Array([Vector2(31,258),Vector2(275,258),Vector2(299,284),Vector2(31,305)]),Color("#d66715"))
	draw_line(Vector2(40,367),Vector2(288,367),Color("#8445ac"),1)

func enter(id: String) -> void:
	if leaving or id.is_empty(): return
	if Profiles.choose(id):
		leaving = true
		get_tree().change_scene_to_file(Profiles.MENU)
	else:
		notice.text = Profiles.issue

func create_form() -> void:
	listing = false
	clear_column()
	line(column,"Nuevo perfil", GOLD, 26)
	line(column,"Nombre de jugador")
	var name_field := LineEdit.new()
	name_field.name = "PlayerName"
	name_field.max_length = 20
	name_field.placeholder_text = "Tu nombre en el juego"
	column.add_child(name_field)
	line(column,"Avatar")
	var avatars := choice(column, Profiles.AVATARS)
	avatars.item_selected.connect(func(i: int): show_avatar(Profiles.AVATARS[i], Profiles.AVATARS[i].capitalize()))
	show_avatar("goku","NUEVO PERFIL")
	button(column,"Crear y entrar",func():
		if Profiles.create_profile(name_field.text, Profiles.AVATARS[avatars.selected]):
			get_tree().change_scene_to_file(Profiles.MENU)
		else:
			notice.text = Profiles.issue)
	button(column, "Volver a perfiles", list_profiles)
	name_field.grab_focus()

func details() -> void:
	listing = false
	clear_column()
	var cfg := Profiles.data()
	show_avatar(str(cfg.get_value("profile","avatar","goku")),str(cfg.get_value("profile","name","Invitado")))
	line(column, str(cfg.get_value("profile","name","Invitado")), GOLD, 26)
	line(column, "%d monedas   ·   %d victorias   ·   %d derrotas" % [SaveManager.get_total_coins(),cfg.get_value("stats","wins",0),cfg.get_value("stats","losses",0)])
	line(column, "Volumen general")
	var slider := HSlider.new()
	slider.max_value = 1
	slider.step = 0.05
	slider.value = AudioManager.get_bus_volume("Master")
	column.add_child(slider)
	slider.value_changed.connect(Profiles.volume)
	if Profiles.active != "guest":
		button(column,"Editar nombre y avatar",edit_form)
	button(column,"Volver a perfiles",list_profiles)

func back() -> void:
	get_tree().change_scene_to_file(Profiles.MENU if Profiles.active != "" else "res://scenes/cinematics/intro_cinematic.tscn")

func edit_form() -> void:
	listing = false
	clear_column()
	var cfg := Profiles.data()
	show_avatar(str(cfg.get_value("profile","avatar","goku")),str(cfg.get_value("profile","name","Invitado")))
	var name_field := LineEdit.new()
	name_field.text = cfg.get_value("profile","name","")
	name_field.name = "PlayerName"
	name_field.max_length = 20
	line(column,"Nombre de jugador", GOLD)
	column.add_child(name_field)
	line(column,"Avatar")
	var avatars := choice(column,Profiles.AVATARS)
	avatars.select(maxi(0,Profiles.AVATARS.find(cfg.get_value("profile","avatar","goku"))))
	avatars.item_selected.connect(func(i: int): show_avatar(Profiles.AVATARS[i], Profiles.AVATARS[i].capitalize()))
	button(column,"Guardar perfil",func():
		if Profiles.edit_identity(name_field.text, Profiles.AVATARS[avatars.selected]):
			list_profiles()
		else:
			notice.text = Profiles.issue)
	button(column,"Volver",details)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("back")
		if listing:
			back()
		else:
			list_profiles()
