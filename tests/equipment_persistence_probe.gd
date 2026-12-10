extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var rewards := root.get_node("RewardManager")
	rewards.set("persistence_test_path", "user://equipment_probe.cfg")
	var args := OS.get_cmdline_user_args()
	if args.has("write"):
		if not rewards.call("grant_item", &"training_sword", 1) or not rewards.call("equip_item", &"tigran", &"training_sword"):
			printerr("FAIL: salvar equipamento")
			quit(1)
			return
	elif args.has("read"):
		rewards.call("_load_economy")
		var roster := root.get_node("HeroRoster")
		var hero := roster.call("get_profile", &"tigran") as HeroProfile
		if rewards.call("equipped_count", &"training_sword") != 1 or float(hero.effective_attributes()["physical"]) != float(hero.attack) + 12.0:
			printerr("FAIL: carregar equipamento e bônus")
			quit(1)
			return
	else:
		printerr("FAIL: informe write ou read")
		quit(1)
		return
	print("PASS: persistência de equipamento ", args)
	quit(0)
