extends Node
var failures := 0
var admin := preload("res://scripts/storage/admin_service.gd").new()
var output := "user://admin_captures"

func check(value: bool, message: String) -> void:
	print("PASS " if value else "FAIL ",message)
	if not value: failures += 1

func _ready() -> void:
	call_deferred("run")

func screenshot(name_: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(name_+".png"))

func run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	var owner := ConfigFile.new()
	owner.set_value("owner","sid",admin.sid())
	owner.save("user://admin_access.cfg")
	check(admin.open(SaveManager.database),"Owner authorized")
	if "--reopen" in OS.get_cmdline_user_args():
		check(SaveManager.product("goku_ui").price==310,"Catalog persists after restarting Godot")
		check(not admin.rows("SELECT * FROM admin_audit").is_empty(),"Audit persists")
		get_tree().quit(failures)
		return
	var id := admin.create("Admin Test","goku")
	check(not id.is_empty(),"Create")
	check(admin.edit(id,"Admin Edited","naruto"),"Update")
	Profiles.choose(id)
	SaveManager.grant_reward("",1000)
	check(admin.entitlement(id,"goku_ui",true,true),"Grant free")
	check(SaveManager.get_total_coins()==1000 and SaveManager.owns_shop_character("goku_ui"),"Balance unchanged and game sees grant")
	check(not admin.entitlement(id,"goku_ui",true,true),"No duplicate grant")
	check(admin.entitlement(id,"goku_ui",false,true),"Revoke administrative grant")
	check(not admin.entitlement(id,"vegetto_blue",false,true),"Reject unsafe revocation")
	check(admin.catalog("goku_ui",310,true,true),"Change catalog price")
	var shop = load("res://scenes/ui/shop.tscn").instantiate()
	add_child(shop)
	check(shop.buttons["goku_ui"].text.contains("310"),"Actual game shop shows SQL price")
	await screenshot("tienda_juego")
	shop.free()
	check(admin.catalog("goku_ui",310,false,true) and not SaveManager.purchase_character("goku_ui"),"Disable blocks purchase")
	check(admin.catalog("goku_ui",310,true,true) and SaveManager.purchase_character("goku_ui"),"Reactivate allows purchase")
	check(SaveManager.get_total_coins()==690,"Game charges catalog price")
	check(not admin.delete(id,true),"Cannot delete active profile")
	Profiles.choose("guest")
	check(admin.delete(id,true),"Delete test profile")
	check(id not in Profiles.ids(),"Deleted profile hidden")
	check(not Profiles.choose(id),"Deleted profile cannot return from old source")
	check(SaveManager.database.query("PRAGMA foreign_key_check") and SaveManager.database.db.query_result.is_empty(),"Foreign key integrity")
	check(SaveManager.database.query("PRAGMA integrity_check") and SaveManager.database.db.query_result[0].integrity_check=="ok","SQLite integrity")
	check(admin.rows("SELECT * FROM admin_audit WHERE target=?",[id]).size()>=5,"Audit retained after deletion")
	owner.set_value("owner","sid","invalid")
	owner.save("user://admin_access.cfg")
	check(not admin.catalog("goku_ui",1,true,true) and admin.create("Forbidden","goku").is_empty(),"Wrong Windows account rejected by service")
	owner.set_value("owner","sid",admin.sid())
	owner.save("user://admin_access.cfg")
	var ui = load("res://scenes/ui/sqlite_admin.tscn").instantiate()
	add_child(ui)
	for section in 5:
		ui.show_section(section)
		await screenshot("admin_"+str(section))
	ui.free()
	print("ADMIN failures=",failures)
	get_tree().quit(failures)

