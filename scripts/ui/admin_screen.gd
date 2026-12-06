extends "res://scripts/ui/profile_layout.gd"

const TABS := ["Resumen", "Personajes", "Combate", "IA adaptativa", "Economía", "Historia", "Registro"]
const ULTIMATES := ["Kamehameha instantáneo", "Ráfaga de clones · Rasengan", "Susanoo · Corte de sentencia", "Espada espiritual · Ejecución"]
var page := 0
var selected := 0
var prototype: CharacterData
var rounds := 2
var seconds := 99
var status := ""
var actual: RefCounted

func _ready() -> void:
	if not Profiles.can_admin():
		Profiles.fail("Acceso al laboratorio denegado.", "Permisos")
		get_tree().call_deferred("change_scene_to_file", Profiles.LOGIN)
		return
	actual = Profiles.data()
	if not Profiles.begin_test():
		get_tree().call_deferred("change_scene_to_file", Profiles.LOGIN)
		return
	setup("LABORATORIO DE ECOS")
	var nav := VBoxContainer.new()
	place(nav, Rect2(35, 97, 248, 380))
	for i in TABS.size():
		button(nav,["◈","◆","×","◎","●","▤","!"][i] + "   " + TABS[i],display.bind(i))
	button(nav,"←  Volver al juego",leave)
	load_fighter(0)
	display(0)

func leave() -> void:
	Profiles.end_test()
	get_tree().change_scene_to_file(Profiles.MENU)

func display(index: int) -> void:
	if not Profiles.can_admin() or not Profiles.testing:
		return
	clear_column()
	page = index
	line(column, TABS[page].to_upper(), GOLD, 25)
	match page:
		0: dashboard()
		1: fighters()
		2: combat()
		3: intelligence()
		4: economy()
		5: story()
		6: journal()
	notice.text = "DESARROLLO LOCAL   /   " + (status if status else "Pruebas en copia aislada")
	status = ""

func dashboard() -> void:
	var total := int(actual.get_value("stats","matches",0))
	line(column,"Partidas registradas   %d" % total, BLUE, 24)
	line(column,"Victorias J1   %d     /     Derrotas J1   %d" % [actual.get_value("stats","wins",0),actual.get_value("stats","losses",0)])
	var count := int(actual.get_value("stats","timed",0))
	line(column,"Duración media de versus   " + ("%.1f s" % (float(actual.get_value("stats","seconds",0))/count) if count else "Sin datos"))
	for mode in ["LOCAL","VS_AI","STORY"]:
		var used := int(actual.get_value("stats",mode,0))
		line(column,"%s   %d" % [mode,used])
		var meter := ProgressBar.new()
		meter.show_percentage = false
		meter.max_value = maxi(1,total)
		meter.value = used
		meter.custom_minimum_size.y = 8
		column.add_child(meter)
	var picks := PackedStringArray()
	for id in Profiles.AVATARS:
		if actual.has_section_key("picks",id):
			picks.append("%s %d" % [id.capitalize(),actual.get_value("picks",id)])
	line(column,"Selecciones de J1   " + (", ".join(picks) if not picks.is_empty() else "Sin datos"))
	var completed := 0
	for ch in StoryManager.chapters:
		if actual.get_value("rewards",ch.chapter_id,false):
			completed += 1
	line(column,"Capítulos con recompensa   %d / 6" % completed)
	line(column,"Eventos de diagnóstico   %d" % Profiles.events.size())
	line(column,"Versión del juego   " + str(ProjectSettings.get_setting("application/config/version","Sin publicar")))

func load_fighter(index: int) -> void:
	selected = index
	prototype = load("res://resources/characters/%s.tres" % Profiles.AVATARS[index]).duplicate()

func number(title: String, initial: float, maximum: float, changed: Callable, minimum := 1.0) -> void:
	var row := HBoxContainer.new()
	column.add_child(row)
	line(row,title).size_flags_horizontal = SIZE_EXPAND_FILL
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.value = initial
	row.add_child(spin)
	spin.value_changed.connect(changed)

func fighters() -> void:
	var field := choice(column,Profiles.AVATARS)
	field.select(selected)
	field.item_selected.connect(func(i: int): load_fighter(i); display(1))
	line(column,"%s   ·   %s" % [prototype.transform_name, ULTIMATES[selected]],BLUE)
	line(column,"Disponible" if prototype.id in GameData.unlocked_character_ids else "Bloqueado")
	for pair in [["Vida","max_health"],["Daño básico","damage_basic"],["Daño especial","damage_special"],["Velocidad","move_speed"],["Ki de especial","energy_cost_special"],["Ki de transformación","energy_cost_transform"]]:
		var key: String = pair[1]
		number(pair[0], prototype.get(key), 1000, func(v: float): prototype.set(key,v))
	button(column,"Revertir valores",func(): load_fighter(selected); display(1))
	button(column,"Probar en combate",trial)

func combat() -> void:
	line(column,"K.O. al agotar la vida. Cada luchador conserva su Ki entre rondas. Vida oficial con el aumento del 40 %.")
	number("Rondas para ganar",rounds,5,func(v: float): rounds = int(v))
	number("Segundos de ronda",seconds,300,func(v: float): seconds = int(v),10)
	line(column,"Esc abre Reiniciar durante la prueba. Revancha aparece al terminar.")
	button(column,"Iniciar combate de prueba",trial)

func trial() -> void:
	if not Profiles.can_admin() or not Profiles.testing: return
	GameData.reset_match()
	GameData.current_mode = GameData.GameMode.VS_AI
	GameData.rounds_to_win = rounds
	GameData.player1_data = prototype
	GameData.player2_data = load("res://resources/characters/naruto.tres")
	Profiles.test_seconds = seconds
	GameData.selected_map_id = "dimension_ecos"
	get_tree().change_scene_to_file(CharacterFactory.get_map_scene_path(GameData.selected_map_id))

func intelligence() -> void:
	var cfg := Profiles.data()
	var habits: Dictionary = cfg.get_value("rival","habits",{})
	line(column,"Dificultad   " + ["Fácil","Normal","Difícil"][GameData.ai_difficulty])
	line(column,"Partidas aprendidas   %d" % cfg.get_value("rival","matches",0), BLUE)
	for pair in [["Attack","Ataque"],["Blocking","Bloqueo"],["Special","Especial"],["Jump","Salto"]]:
		line(column,pair[1] + "   " + ("%d %%" % roundi(float(habits[pair[0]])*100) if habits.has(pair[0]) else "Sin datos"))
	var sample := EnemyAI.new()
	sample.difficulty = GameData.ai_difficulty
	sample._calibrate_difficulty()
	var memory := preload("res://scripts/ai/rival_memory.gd").new()
	memory.start(cfg.get_value("rival","matches",0), habits)
	line(column,"Reacción inicial / actual   %d ms / %d ms" % [roundi(sample._think_interval*1000), roundi(sample._reaction_interval(memory.experience())*1000)])
	sample.free()
	line(column,"Los porcentajes representan hábitos recientes del jugador. El rival acorta distancia ante especiales repetidos. ")
	button(column,"Restablecer aprendizaje de prueba…",func():
		var dialog := ConfirmationDialog.new()
		dialog.dialog_text = "¿Respaldar y restablecer el aprendizaje de esta copia?"
		add_child(dialog)
		dialog.confirmed.connect(func():
			status = "Memoria respaldada y reiniciada" if Profiles.reset_test_memory() else Profiles.issue
			display(3))
		dialog.visibility_changed.connect(func(): if not dialog.visible: dialog.queue_free())
		dialog.popup_centered())

func economy() -> void:
	line(column,"Saldo del perfil   %d" % actual.get_value("economy","total_coins",0),GOLD)
	line(column,"Saldo de prueba   %d" % SaveManager.get_total_coins(),BLUE)
	line(column,"Historia · 100 por capítulo una vez. VS IA · 40 por victoria, 20 por derrota. Local · 40 por partida.")
	button(column,"Añadir 600 a la copia",func():
		if Profiles.can_admin() and Profiles.testing:
			SaveManager.grant_reward("",600)
			display(4))
	for id in SaveManager.SHOP_IDS:
		var owned := SaveManager.owns_shop_character(id)
		button(column,"%s   ·   %s" % [id, "Adquirido" if owned else str(SaveManager.SHOP_PRICE)+" monedas"],buy.bind(id)).disabled = owned

func buy(id: String) -> void:
	if not Profiles.can_admin() or not Profiles.testing: return
	status = "Compra simulada" if SaveManager.purchase_character(id) else "Saldo insuficiente"
	display(4)

func story() -> void:
	var cfg := Profiles.data()
	line(column,"Capítulo actual   %d" % SaveManager.get_ecos_chapter_index(),BLUE)
	for ch in StoryManager.chapters:
		var earned: bool = cfg.get_value("rewards",ch.chapter_id,false)
		button(column,"%s   ·   %s%s" % [ch.chapter_id.right(2),ch.title,"   ✓" if earned else ""],try_chapter.bind(ch.chapter_id))
	line(column,"Decisiones   " + str(SaveManager.get_ecos_decisions()))
	line(column,"Finales   " + str(SaveManager.get_ecos_unlocked_endings()))

func try_chapter(id: String) -> void:
	if Profiles.can_admin() and Profiles.testing and StoryManager.load_chapter_by_id(id):
		StoryManager.open_current_chapter()

func journal() -> void:
	line(column,"Eventos instrumentados durante esta sesión", BLUE)
	if Profiles.events.is_empty():
		line(column,"Sin incidencias registradas.")
	for entry in Profiles.events:
		line(column,"%s   ·   %s   ·   %s   ·   %s\n%s" % [entry.time,entry.level,entry.category,entry.scene,entry.message])
