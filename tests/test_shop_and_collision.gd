extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var save=root.get_node("SaveManager")
	var data=root.get_node("GameData")
	save.save_path="user://test_shop_isolated.cfg"
	save.delete_save()
	for i in range(1,7):
		assert(save.grant_reward("chapter_%02d"%i,100))
		assert(not save.grant_reward("chapter_%02d"%i,100))
	assert(save.get_total_coins()==600)
	assert(save.purchase_character("goku_ui"))
	assert(not save.purchase_character("goku_ui"))
	assert(not save.purchase_character("vegetto_blue"))
	for i in range(15): assert(save.grant_reward("",40))
	assert(save.purchase_character("vegetto_blue"))
	assert(save.get_total_coins()==0)
	data.current_mode=data.GameMode.LOCAL
	data.player1_data=load("res://resources/characters/goku.tres")
	data.player2_data=load("res://resources/characters/naruto.tres")
	var stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
	root.add_child(stage)
	current_scene=stage
	for i in range(60): await physics_frame
	stage.player1.global_position=stage.player2.global_position-Vector2(0,180)
	stage.player1.velocity=Vector2.ZERO
	for i in range(100): await physics_frame
	assert(absf(stage.player1.global_position.y-stage.player2.global_position.y)<50)
	assert(stage.player1.is_on_floor())
	for i in range(stage.player1.get_slide_collision_count()):
		assert(not stage.player1.get_slide_collision(i).get_collider().is_in_group("fighters"))
	stage.free()
	var shop=load("res://scenes/ui/shop.tscn").instantiate()
	root.add_child(shop)
	current_scene=shop
	await process_frame
	assert(shop.buttons.goku_ui.disabled and shop.buttons.vegetto_blue.disabled)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://shop_preview.png")
	shop.free()
	save.delete_save()
	save.save_path=save.DEFAULT_SAVE_PATH
	print("SHOP AND COLLISION passed")
	quit()
