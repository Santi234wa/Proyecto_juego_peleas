extends Node
var failures := 0
func check(value: bool,label_: String) -> void:
	print("PASS " if value else "FAIL ",label_)
	if not value: failures+=1
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	if "--reopen" in OS.get_cmdline_user_args():
		check(Profiles.choose(Profiles.remembered()),"Open persisted SQLite profile")
		check(SaveManager.get_total_coins()==275,"Wallet after process restart")
		check(Profiles.data().get_value("rival","matches",0)==4,"Learned AI after restart")
		get_tree().quit(failures)
		return
	assert(not DirAccess.dir_exists_absolute(Profiles.ROOT))
	check(Profiles.prepare(),"Initialize profile directory")
	check(Profiles.create_profile("Connor","vegetto"),"Create SQLite profile")
	var id := Profiles.active
	var original_hash := FileAccess.get_sha256(SaveManager.save_path)
	SaveManager.grant_reward("chapter_01",875)
	check(SaveManager.purchase_character("goku_ui"),"Purchase")
	check(not SaveManager.grant_reward("chapter_01",875),"Unique chapter reward")
	var memory = GameData.rival_memory
	memory.matches = 4
	memory.habits = {"Attack":0.75}
	SaveManager.save_rival_memory(memory)
	var repo = SaveManager.database
	check(repo.query("PRAGMA foreign_key_check") and repo.db.query_result.is_empty(),"Foreign keys")
	check(repo.query("PRAGMA integrity_check") and repo.db.query_result[0].integrity_check=="ok","Database integrity")
	var a=Profiles.data()
	var b=Profiles.data()
	a.set_value("prefs","volume",0.4)
	check(a.save(SaveManager.save_path)==OK,"First writer commits")
	b.set_value("economy","total_coins",999)
	check(b.save(SaveManager.save_path)!=OK,"Stale writer rejected")
	check(SaveManager.get_total_coins()==275,"Conflict preserves committed wallet")
	var invalid=Profiles.data()
	invalid.set_value("economy","total_coins",-1)
	check(invalid.save(SaveManager.save_path)!=OK and SaveManager.get_total_coins()==275,"Constraint rolls back whole transaction")
	check(FileAccess.get_sha256(SaveManager.save_path)==original_hash,"Legacy source preserved")
	check(FileAccess.get_sha256(SaveManager.save_path+".pre-sqlite.bak")==original_hash,"Migration backup")
	check(Profiles.begin_test(),"Laboratory snapshot")
	SaveManager.grant_reward("",600)
	check(SaveManager.get_total_coins()==875,"Snapshot reads current database state")
	Profiles.end_test()
	check(SaveManager.get_total_coins()==275,"Laboratory preserves real SQLite wallet")
	GameData.current_mode=GameData.GameMode.VS_AI
	Profiles._record_result("player1")
	check(repo.query("SELECT count(*) AS n FROM matches WHERE profile_id=?",[id]) and repo.db.query_result[0].n==1,"Match stored with relation to profile")
	check(repo.query("SELECT sum(delta) AS total FROM coin_movements WHERE profile_id=?",[id]) and repo.db.query_result[0].total==275,"Coin audit matches balance")
	check(repo.query("SELECT * FROM unlocks WHERE profile_id=? AND resource_id='goku_ui'",[id]) and repo.db.query_result.size()==1,"Relational unlock")
	# Another player's state must start fresh.
	check(Profiles.choose("guest") and SaveManager.get_total_coins()==0,"Guest isolation")
	Profiles.choose(id)
	print("SQLITE failures=",failures)
	get_tree().quit(failures)

