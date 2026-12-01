extends SceneTree
func _initialize() -> void: call_deferred("boot")
func boot() -> void:
	var arguments := OS.get_cmdline_user_args()
	assert(arguments.size()==1)
	var test_script = load(arguments[0])
	set_script(test_script)
	call("_initialize")
