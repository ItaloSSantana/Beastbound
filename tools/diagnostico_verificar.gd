extends SceneTree

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	await process_frame
	await process_frame
	var scenario := OS.get_environment("BEASTBOUND_SCENARIO")
	var ok := true
	if scenario == "completo":
		var roster := root.get_node("HeroRoster")
		roster.set("persistence_test_path", "user://hero_roster.cfg")
		roster.call("_load_roster")
		var rewards := root.get_node("RewardManager")
		rewards.set("persistence_test_path", "user://economy.cfg")
		rewards.call("_load_economy")
		for hero in roster.call("get_roster"):
			ok = ok and hero.is_unlocked and hero.level > 1 and not hero.equipped_skills.is_empty()
		print("heroes ", ok)
		ok = ok and (root.get_node("RewardManager").call("get_inventory") as Dictionary).size() > 0
		ok = ok and (root.get_node("RewardManager").call("get_reserved_inventory") as Dictionary).size() > 0
		print("storage ", ok)
		ok = ok and (root.get_node("BuildPresets").call("list_presets", &"tigran") as Array).size() > 0
		print("presets ", ok)
		ok = ok and (root.get_node("BattleHistoryManager").call("get_history") as Array).size() > 0
	elif scenario == "offline":
		root.get_node("OfflineProgression").call("_load_state")
		ok = bool(root.get_node("OfflineProgression").call("has_pending_report"))
	elif scenario == "backup":
		ok = bool(root.get_node("SaveManager").get("last_recovery").get("recovered", false))
	print("DiagnÃ³stico %s: %s" % [scenario, "OK" if ok else "FALHOU"])
	quit(0 if ok else 1)
