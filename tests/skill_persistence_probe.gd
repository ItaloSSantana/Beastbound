extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var roster := root.get_node("HeroRoster")
	roster.set("persistence_test_path", "user://skill_roster_probe.cfg")
	var args := OS.get_cmdline_user_args()
	if args.has("write"):
		if not roster.call("set_equipped_skills", &"tigran", ["brutal", "quake"]) or not roster.call("set_skill_mode", &"tigran", &"brutal", false):
			_fail()
			return
	elif args.has("read"):
		roster.call("_load_roster")
		var hero := roster.call("get_profile", &"tigran") as HeroProfile
		if hero.equipped_skills != [&"brutal", &"quake"] or bool(hero.skill_modes.get(&"brutal", true)):
			_fail()
			return
	else:
		_fail()
		return
	print("PASS: persistência de habilidades ", args)
	quit(0)

func _fail() -> void:
	printerr("FAIL: persistência de habilidades")
	quit(1)
