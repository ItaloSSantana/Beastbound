extends Node
## Run only through run_crash_recovery.ps1 with isolated APPDATA.
var stage := ""
@onready var root: Window = get_tree().root
func _ready() -> void:
	call_deferred("_run")

func _stop_at(point: String) -> void:
	if stage != point:
		return
	var marker := FileAccess.open(OS.get_environment("BEAST_CRASH_MARKER"), FileAccess.WRITE)
	marker.store_string(point)
	marker.close()
	while true:
		OS.delay_msec(100)

func _reward() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	return root.get_node("RewardManager").call("register_enemy_defeat", &"slime", 1, "crash_reward_501", [&"tigran"], rng)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or OS.get_environment("BEAST_CRASH_MARKER").is_empty():
		quit(2)
		return
	var mode := args[0]
	stage = args[1]
	var rewards := root.get_node("RewardManager")
	var map := root.get_node("MapProgression")
	if mode in ["victory_crash", "victory_seed", "victory_verify", "choice_crash", "choice_verify"]:
		var game := root.get_node("GameManager")
		if mode in ["victory_crash", "victory_seed"]:
			if not bool(game.call("start_phase", &"1-1", &"normal", true)):
				quit(1)
				return
			if mode == "victory_crash":
				rewards.connect("chests_changed", func(): _stop_at("inside"))
				_stop_at("before")
			game.call("_on_campaign_completed")
			if (rewards.call("get_pending_victory") as Dictionary).is_empty():
				quit(1)
				return
			if mode == "victory_seed":
				quit(0)
				return
			_stop_at("after")
		elif mode == "choice_crash":
			rewards.connect("currency_changed", func(_value): _stop_at("inside"))
			_stop_at("before")
			if not bool(game.call("resolve_final_chest", true)):
				quit(1)
				return
			_stop_at("after")
		else:
			var pending := not (rewards.call("get_pending_victory") as Dictionary).is_empty()
			var completed := bool(map.call("is_phase_completed", &"normal", &"1-1"))
			var ok := true
			if mode == "victory_verify":
				ok = pending == (stage == "after") and not completed
				if pending:
					ok = ok and bool(game.call("resolve_final_chest", false))
					ok = ok and bool(map.call("is_phase_completed", &"normal", &"1-1"))
			else:
				ok = pending == (stage != "after") and completed == (stage == "after")
				if pending:
					ok = ok and bool(game.call("resolve_final_chest", true))
				var coins := int(rewards.call("get_currency_balance"))
				ok = ok and not bool(game.call("resolve_final_chest", true))
				ok = ok and int(rewards.call("get_currency_balance")) == coins
			print("VICTORY/CHOICE recovery ", mode, " ", stage, " pending=", pending, " completed=", completed, " ok=", ok)
			quit(0 if ok else 1)
			return
	if mode == "offline_seed":
		var offline := root.get_node("OfflineProgression")
		var state: Dictionary = offline.get("_state")
		state["pending_report"] = {"id": "crash_offline_501", "status": "pending", "coins": 10, "items": {}, "experience_by_hero": [], "affinity_experience": 0, "enemies_defeated": 1, "waves_completed": 1, "estimated_wins": 1, "credited_seconds": 3600}
		offline.set("_state", state)
		quit(0 if bool(offline.call("_save_state")) else 1)
		return
	if mode == "offline_crash":
		rewards.connect("currency_changed", func(_amount): _stop_at("inside"))
		_stop_at("before")
		var result: Dictionary = root.get_node("OfflineProgression").call("claim_pending_report")
		if not bool(result.get("ok", false)):
			quit(1)
			return
		_stop_at("after")
	elif mode == "offline_verify":
		var offline := root.get_node("OfflineProgression")
		var pending := bool(offline.call("has_pending_report"))
		var coins := int(rewards.call("get_currency_balance"))
		var expected := 310 if stage == "after" else 300
		var ok := coins == expected and pending == (stage != "after")
		if pending:
			var result: Dictionary = offline.call("claim_pending_report")
			ok = ok and bool(result.get("ok", false))
		var duplicate: Dictionary = offline.call("claim_pending_report")
		ok = ok and not bool(duplicate.get("ok", true)) and int(rewards.call("get_currency_balance")) == 310
		print("OFFLINE recovery ", stage, " coins=", coins, " pending=", pending, " ok=", ok)
		quit(0 if ok else 1)
		return
	if mode == "forge_seed":
		var ok := bool(rewards.call("grant_item", &"slime_jelly", 5)) and bool(rewards.call("grant_item", &"mushroom_spore", 5))
		quit(0 if ok else 1)
		return
	if mode == "forge_crash":
		rewards.connect("currency_changed", func(_amount): _stop_at("inside"))
		_stop_at("before")
		var result: Dictionary = rewards.call("craft_item", &"craft_training_sword")
		if not bool(result.get("ok", false)):
			quit(1)
			return
		_stop_at("after")
	elif mode == "forge_verify":
		var stats: Dictionary = rewards.call("get_forge_statistics")
		var expected := 1 if stage == "after" else 0
		var crafted := int(stats.get("crafted", 0))
		var goals: Dictionary = root.get_node("PermanentProgressManager").call("get_overview")
		var metrics: Dictionary = goals.get("metrics", {})
		var ok := crafted == expected and int(metrics.get("forge_operations", 0)) == expected
		if expected == 0:
			var result: Dictionary = rewards.call("craft_item", &"craft_training_sword")
			ok = ok and bool(result.get("ok", false))
		print("FORGE recovery ", stage, " crafted=", crafted, " metrics=", metrics, " ok=", ok)
		quit(0 if ok else 1)
		return
	if mode == "talent_seed":
		var roster := root.get_node("HeroRoster")
		var profile = roster.call("get_profile", &"tigran")
		profile.level = 2
		roster.call("_save_roster")
		quit(0)
		return
	if mode == "talent_crash":
		root.get_node("HeroRoster").connect("hero_progress_changed", func(_id): _stop_at("inside"))
		_stop_at("before")
		if not bool(root.get_node("HeroRoster").call("invest_talent", &"tigran", "force")):
			quit(1)
			return
		_stop_at("after")
	elif mode == "talent_verify":
		var profile = root.get_node("HeroRoster").call("get_profile", &"tigran")
		var rank := int(profile.talent_ranks.get("force", 0))
		var expected := 1 if stage == "after" else 0
		var metrics: Dictionary = root.get_node("PermanentProgressManager").call("get_overview").get("metrics", {})
		var ok := rank == expected and int(metrics.get("talents_invested", 0)) == expected
		print("TALENT recovery ", stage, " rank=", rank, " metrics=", metrics, " ok=", ok)
		quit(0 if ok else 1)
		return
	if mode == "bond_crash":
		var bonds := root.get_node("BondManager")
		bonds.connect("bond_changed", func(_key): _stop_at("inside"))
		_stop_at("before")
		if not bool(bonds.call("award_offline_phase", [&"tigran", &"fyra"], 4)):
			quit(1)
			return
		_stop_at("after")
	elif mode == "bond_verify":
		var bonds := root.get_node("BondManager")
		var xp := int(bonds.call("get_xp", "fyra|tigran"))
		var expected := 4 if stage == "after" else 0
		var metrics: Dictionary = root.get_node("PermanentProgressManager").call("get_overview").get("metrics", {})
		var ok := xp == expected and int(metrics.get("bonds_developed", 0)) == (1 if expected else 0)
		print("BOND recovery ", stage, " xp=", xp, " metrics=", metrics, " ok=", ok)
		quit(0 if ok else 1)
		return
	if mode == "reward_crash":
		root.get_node("BestiaryManager").connect("state_changed", func(): _stop_at("inside"))
		_stop_at("before")
		var result := _reward()
		if not bool(result.get("accepted", false)):
			quit(1)
			return
		_stop_at("after")
	elif mode == "reward_verify":
		var count := int(rewards.call("get_processed_enemy_count"))
		var expected := 1 if stage == "after" else 0
		if count != expected:
			print("FAIL reward recovery count=", count, " expected=", expected)
			quit(1)
			return
		var first := _reward()
		var coins := int(rewards.call("get_currency_balance"))
		var second := _reward()
		var ok := bool(first.get("accepted", false)) and bool(second.get("duplicate", false)) and int(rewards.call("get_currency_balance")) == coins and int(rewards.call("get_processed_enemy_count")) == 1
		print("REWARD recovery ", stage, " ok=", ok)
		quit(0 if ok else 1)
		return
	elif mode == "map_crash":
		map.connect("phase_completed", func(_d, _p, _f, _c, _e): _stop_at("inside"))
		_stop_at("before")
		if not bool(map.call("complete_phase", &"1-1", &"normal")):
			quit(1)
			return
		_stop_at("after")
	elif mode == "map_verify":
		var completed := bool(map.call("is_phase_completed", &"normal", &"1-1"))
		var ok := completed == (stage == "after")
		if not completed:
			ok = ok and bool(map.call("complete_phase", &"1-1", &"normal"))
		ok = ok and bool(map.call("is_phase_completed", &"normal", &"1-1"))
		print("MAP recovery ", stage, " ok=", ok)
		quit(0 if ok else 1)
		return
	quit(3)

func quit(code: int) -> void:
	get_tree().quit(code)
