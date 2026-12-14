extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")

func _initialize() -> void:
	call_deferred("_prepare")

func _prepare() -> void:
	if not OS.is_debug_build() or OS.get_environment("BEASTBOUND_DIAGNOSTIC") != "1" or not OS.get_environment("APPDATA").contains("BeastboundDiagnostic"):
		push_error("DiagnÃƒÂ³stico exige perfil isolado.")
		quit(1)
		return
	await process_frame
	var scenario := OS.get_environment("BEASTBOUND_SCENARIO")
	var map := root.get_node("MapProgression")
	var tutorial := root.get_node("TutorialManager")
	map.set("persistence_test_path", "user://map_progression.cfg")
	root.get_node("HeroRoster").set("persistence_test_path", "user://hero_roster.cfg")
	root.get_node("RewardManager").set("persistence_test_path", "user://economy.cfg")
	if OS.get_environment("BEASTBOUND_DIAGNOSTIC_REPAIR") == "skills":
		var roster := root.get_node("HeroRoster")
		roster.call("_load_roster")
		for hero in roster.call("get_roster"):
			if hero.is_unlocked and hero.equipped_skills.is_empty():
				if not bool(roster.call("set_equipped_skills", hero.id, [&"brutal", &"quake"])):
					push_error("Falha ao atualizar habilidades de diagnóstico.")
					quit(1)
					return
		quit(0)
		return
	if scenario != "novo":
		tutorial.call("start_onboarding", true)
		tutorial.call("skip_tutorial")
	var limits := {"recrutamento": "1-4", "campanha": "3-5", "dificil": "4-10", "extremo": "4-10", "completo": "1-3", "offline": "1-2"}
	if limits.has(scenario):
		for difficulty in ([&"normal", &"hard", &"extreme"] if scenario == "completo" else ([&"normal", &"hard"] if scenario == "extremo" else [&"normal"])):
			if difficulty != &"normal":
				map.call("set_active_difficulty", difficulty)
			for chapter_id in map.call("get_chapter_ids"):
				if String(map.call("get_current_phase_id")) == limits[scenario] and ((scenario != "extremo" and scenario != "completo") or (scenario == "extremo" and difficulty == &"hard") or (scenario == "completo" and difficulty == &"extreme")):
					break
				var chapter: Variant = map.call("get_chapter", chapter_id)
				for phase in chapter.phases:
					if String(phase.phase_id) == limits[scenario] and ((scenario != "extremo" and scenario != "completo") or (scenario == "extremo" and difficulty == &"hard") or (scenario == "completo" and difficulty == &"extreme")):
						break
					if not bool(map.call("complete_phase", phase.phase_id)):
						push_error("Falha ao preparar fase %s" % phase.phase_id)
						quit(1)
						return
	var rewards := root.get_node("RewardManager")
	if scenario in ["campanha", "inventario", "reserva", "loot", "completo", "offline", "backup"]:
		rewards.set("_currency_balance", 100000)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4612
		var count := 40 if scenario == "inventario" else 8
		for index in count:
			var gear := Catalog.generate_reforged(rng, 10, 800000 + index, Catalog.TEMPLATES[index % Catalog.TEMPLATES.size()], index % Catalog.RARITIES.size())
			if gear == &"" or not bool(rewards.call("grant_item", gear, 1)):
				push_error("Falha ao criar equipamento de diagnÃƒÂ³stico.")
				quit(1)
				return
		if scenario in ["reserva", "completo"]:
			var state: Dictionary = rewards.get("_inventory")
			var reserved: Dictionary = rewards.get("_reserved_inventory")
			var keys := state.keys()
			for index in range(mini(4, keys.size())):
				reserved[keys[index]] = state[keys[index]]
				state.erase(keys[index])
		if not bool(rewards.call("_save_economy")):
			push_error("Falha ao salvar economia de diagnÃƒÂ³stico.")
			quit(1)
			return
	if scenario == "completo":
		var roster := root.get_node("HeroRoster")
		roster.call("_reconcile_campaign_recruits", false)
		for hero in roster.call("get_roster"):
			roster.call("award_experience", hero.id, 200000)
			for talent_id in preload("res://scripts/heroes/talent_catalog.gd").DEFINITIONS:
				roster.call("invest_talent", hero.id, String(talent_id))
			if not bool(roster.call("set_equipped_skills", hero.id, [&"brutal", &"quake"])):
				push_error("Falha ao equipar habilidades de diagnóstico.")
				quit(1)
				return
		for material in [&"slime_jelly", &"mushroom_spore"]:
			rewards.call("grant_item", material, 200)
		var bonds := root.get_node("BondManager")
		bonds.call("award_offline_phase", ["tigran", "fyra"], 2500)
		var profile := root.get_node("PlayerProfile")
		profile.call("grant_account_xp", "diagnostic:phase", &"phase_victory", 1000)
		var bestiary := root.get_node("BestiaryManager")
		bestiary.call("record_encountered", &"slime_green", 1)
		bestiary.call("record_defeated", &"slime_green", "diagnostic:enemy", 1)
		var goals := root.get_node("PermanentProgressManager")
		goals.call("record_event", "diagnostic:goals", {"enemies_defeated": 10, "phases_won": 5})
		var presets := root.get_node("BuildPresets")
		presets.call("create_from_current", &"tigran", "FormaÃƒÂ§ÃƒÂ£o inicial")
		var history := root.get_node("BattleHistoryManager")
		var party: Array = roster.call("get_combat_party")
		if not party.is_empty():
			history.call("begin_battle", &"1-1", &"normal", party, 1)
			history.call("advance_combat_time", 20.0, [party[0].id])
			history.call("record_action", party[0].id)
			history.call("finish_battle", "victory", 1, 1)
	if scenario == "offline":
		var offline := root.get_node("OfflineProgression")
		offline.set("_game_manager", root.get_node("GameManager"))
		offline.set("_hero_roster", root.get_node("HeroRoster"))
		offline.set("_reward_manager", rewards)
		offline.set("_map_progression", map)
		offline.set("_bond_manager", root.get_node("BondManager"))
		if (offline.get("_state") as Dictionary).is_empty():
			offline.set("_state", offline.call("_new_state"))
		var team: Array[StringName] = root.get_node("HeroRoster").call("get_team_ids")
		var checkpoint: Dictionary = offline.call("_capture_checkpoint")
		checkpoint["team_ids"] = team.map(func(id: StringName) -> String: return String(id))
		checkpoint["team_signature"] = offline.call("_team_signature", team)
		checkpoint["phase_id"] = "1-1"
		checkpoint["difficulty_id"] = "normal"
		var state: Dictionary = offline.get("_state")
		state["samples"] = [{"phase_id": "1-1", "difficulty_id": "normal", "signature": checkpoint["team_signature"], "duration_seconds": 60.0, "victory": true}]
		offline.set("_state", state)
		var now := int(Time.get_unix_time_from_system())
		offline.call("_process_return", now - 3600, now, checkpoint)
		if not bool(offline.call("has_pending_report")):
			push_error("NÃƒÂ£o foi possÃƒÂ­vel preparar o retorno offline.")
			quit(1)
			return
	if scenario == "backup":
		var saver := root.get_node("SaveManager")
		saver.set("_snapshot_dirty", true)
		if not bool(saver.call("flush_backups")):
			push_error("NÃƒÂ£o foi possÃƒÂ­vel criar backup de diagnÃƒÂ³stico.")
			quit(1)
			return
		var damaged := FileAccess.open("user://economy.cfg", FileAccess.WRITE)
		if damaged == null:
			quit(1)
			return
		damaged.store_string("[arquivo corrompido")
		damaged.close()
	var file := FileAccess.open("user://diagnostico_preparado.txt", FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(scenario)
	quit(0)
