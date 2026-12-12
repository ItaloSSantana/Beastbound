extends SceneTree

var failures := 0
var _roster: Node
var _progression: Node
var _save_path := ""
var _legacy_bond_path := ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	_roster = root.get_node("HeroRoster")
	_progression = root.get_node("MapProgression")
	root.get_node("GameManager").call("set_paused", true)
	var suffix := str(Time.get_ticks_usec())
	var local_test_dir := ProjectSettings.globalize_path("res://.godot")
	_save_path = local_test_dir.path_join("recruitment_test_%s.cfg" % suffix)
	_roster.set("persistence_test_path", _save_path)
	_progression.set("persistence_test_path", local_test_dir.path_join("recruitment_map_test_%s.cfg" % suffix))
	_progression.call("reset_session")

	_check(not bool(_roster.call("is_unlocked", &"luma")), "new account keeps Serenna locked")
	_check(not bool(_roster.call("is_unlocked", &"brutus")), "new account keeps Bramor locked")
	_check(not bool(_roster.call("is_unlocked", &"niko")), "new account keeps Dastan locked")
	_check(bool(_roster.call("is_unlocked", &"tigran")) and bool(_roster.call("is_unlocked", &"fyra")), "Maeron and Nyrelle start available")
	_check(not bool(_roster.call("select_hero", &"luma")), "locked hero cannot be selected for combat")
	_check(not bool(_roster.call("add_to_team", &"luma")), "locked hero cannot join the team")
	_check(not bool(_roster.call("invest_talent", &"luma", "force")), "locked hero cannot receive talent investment")
	_check((_roster.call("award_experience", &"luma", 500) as Dictionary).is_empty(), "locked hero cannot receive battle XP")
	_check(((_roster.call("get_combat_party") as Array).size()) == 2, "combat party contains only starters")

	_test_legacy_migration(suffix)
	_test_phase_recruitment()
	_finish(suffix)

func _test_legacy_migration(suffix: String) -> void:
	_legacy_bond_path = ProjectSettings.globalize_path("res://.godot").path_join("recruitment_bond_legacy_%s.cfg" % suffix)
	var bond_cfg := ConfigFile.new()
	bond_cfg.set_value("beastbond", "version", 1)
	bond_cfg.set_value("beastbond", "xp", {"luma|tigran": 100})
	_check(bond_cfg.save(_legacy_bond_path) == OK, "legacy bond progress fixture is saved")
	var bonds := root.get_node("BondManager")
	bonds.set("persistence_test_path", _legacy_bond_path)
	bonds.set("_xp", {})
	bonds.call("_load_progress")
	var legacy_path := ProjectSettings.globalize_path("res://.godot").path_join("recruitment_legacy_%s.cfg" % suffix)
	var cfg := ConfigFile.new()
	cfg.set_value("roster", "version", 3)
	cfg.set_value("roster", "team", [&"tigran", &"brutus"])
	cfg.set_value("roster", "selected", "tigran")
	cfg.set_value("progress", "tigran", [1, 0])
	cfg.set_value("progress", "fyra", [1, 0])
	cfg.set_value("progress", "luma", [1, 0])
	cfg.set_value("progress", "brutus", [4, 11])
	cfg.set_value("progress", "niko", [1, 0])
	cfg.save(legacy_path)
	_roster.set("persistence_test_path", legacy_path)
	_roster.call("_load_roster")
	_check(bool(_roster.call("is_unlocked", &"brutus")), "legacy team membership preserves Bramor access")
	_check(bool(_roster.call("is_unlocked", &"luma")), "legacy bond investment preserves Serenna access")
	_check(not bool(_roster.call("is_unlocked", &"niko")), "unused legacy temporary unlock is removed")
	var migrated := _roster.call("get_profile", &"brutus") as HeroProfile
	_check(migrated.level == 4 and migrated.experience == 11, "legacy hero level and XP are retained")
	var migrated_cfg := ConfigFile.new()
	_check(migrated_cfg.load(legacy_path) == OK and int(migrated_cfg.get_value("roster", "version", 0)) == 4, "legacy save migrates to roster v4")
	_roster.set("persistence_test_path", _save_path)
	_roster.call("_load_roster")
	_check(bool(_roster.call("is_unlocked", &"brutus")) and bool(_roster.call("is_unlocked", &"luma")), "migrated recruited roster reloads")

func _test_phase_recruitment() -> void:
	_progression.call("reset_session")
	_progression.call("set_active_difficulty", &"normal")
	# Restore a fresh roster fixture so prior legacy characters do not affect
	# event semantics.
	for hero_id in [&"luma", &"brutus", &"niko"]:
		(_roster.call("get_profile", hero_id) as HeroProfile).is_unlocked = false
	_roster.set("_team_ids", [&"tigran", &"fyra"] as Array[StringName])
	_roster.set("_pending_recruits", [] as Array[StringName])
	_roster.call("_save_roster")
	for phase_id in [&"1-1", &"1-2", &"1-3"]:
		_check(bool(_progression.call("complete_phase", phase_id)), "Normal %s completes" % String(phase_id))
	_check(bool(_roster.call("is_unlocked", &"luma")), "Normal 1-3 recruits Serenna")
	_check(_roster.call("get_pending_recruits") == [&"luma"], "new recruitment is queued once")
	var details: Dictionary = _roster.call("get_recruitment_details", &"luma")
	_check(details.get("requirement_text") == "Conclua Normal 1-3" and details.get("unlocked") == true, "UI recruitment details come from the catalog")
	_check(bool(_roster.call("consume_pending_recruit", &"luma")), "presentation consumes pending recruitment")
	_check(not bool(_roster.call("consume_pending_recruit", &"luma")), "consumed presentation does not replay")
	_roster.call("_load_roster")
	_check(bool(_roster.call("is_unlocked", &"luma")) and (_roster.call("get_pending_recruits") as Array).is_empty(), "recruitment and consumed presentation persist")
	for phase_id in [&"1-4", &"1-5"]:
		_progression.call("complete_phase", phase_id)
	_check(bool(_roster.call("is_unlocked", &"brutus")), "Normal 1-5 recruits Bramor")
	_check((_roster.call("get_pending_recruits") as Array) == [&"brutus"], "Bramor presentation is queued once")
	_roster.call("consume_pending_recruit", &"brutus")
	for phase_id in [&"1-6", &"1-7"]:
		_progression.call("complete_phase", phase_id)
	_check(bool(_roster.call("is_unlocked", &"niko")), "Normal 1-7 recruits Dastan")
	_check((_roster.call("get_pending_recruits") as Array) == [&"niko"], "Dastan presentation is queued once")
	_roster.call("consume_pending_recruit", &"niko")

	# Replaying the same phase and completing it outside Normal must not enqueue
	# a new presentation or grant another roster transition.
	_progression.call("set_active_difficulty", &"normal")
	_progression.call("complete_phase", &"1-3")
	_check((_roster.call("get_pending_recruits") as Array).is_empty(), "replay does not enqueue the same recruit")
	_progression.call("unlock_difficulty", &"hard")
	_progression.call("set_active_difficulty", &"hard")
	(_roster.call("get_profile", &"brutus") as HeroProfile).is_unlocked = false
	_roster.call("_save_roster")
	_progression.emit_signal("phase_completed", &"hard", &"1-5", true, false, false)
	_check(not bool(_roster.call("is_unlocked", &"brutus")), "Hard completion does not satisfy Normal recruitment")

	# A phase already recorded before a new roster format is bootstrapped grants
	# the eligibility silently, without replaying a first-clear presentation.
	_progression.call("reset_session")
	for phase_id in [&"1-1", &"1-2", &"1-3"]:
		_progression.call("complete_phase", phase_id)
	(_roster.call("get_profile", &"luma") as HeroProfile).is_unlocked = false
	_roster.set("_pending_recruits", [] as Array[StringName])
	_roster.call("_bootstrap_campaign_recruits")
	_check(bool(_roster.call("is_unlocked", &"luma")), "saved Normal progress bootstraps Serenna unlock")
	_check((_roster.call("get_pending_recruits") as Array).is_empty(), "bootstrap does not replay old recruitment presentation")

func _finish(suffix: String) -> void:
	for path in [_save_path, _legacy_bond_path, ProjectSettings.globalize_path("res://.godot").path_join("recruitment_legacy_%s.cfg" % suffix), ProjectSettings.globalize_path("res://.godot").path_join("recruitment_map_test_%s.cfg" % suffix)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	root.get_node("BondManager").set("persistence_test_path", "")
	print("Hero recruitment failures: %d" % failures)
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	print("%s %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		failures += 1
		push_error(message)
