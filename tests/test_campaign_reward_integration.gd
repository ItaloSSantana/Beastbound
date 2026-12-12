extends SceneTree

var failures := 0
var campaign_events: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	await process_frame
	var manager := root.get_node("GameManager") as Node
	manager.call("set_paused", true)
	var progression := root.get_node("MapProgression") as Node
	var rewards := root.get_node("RewardManager") as Node
	progression.set("persistence_test_path", ProjectSettings.globalize_path("res://.godot/campaign_reward_progression_test.cfg"))
	progression.call("reset_session")
	rewards.set("mission_test_time", 1_900_000_000)
	var callback := func(event: Dictionary) -> void:
		campaign_events.append(event.duplicate(true))
	rewards.connect("campaign_progress_changed", callback)
	var balance_before := int(rewards.call("get_currency_balance"))

	_check(progression.call("complete_phase", &"1-1", &"normal"), "normal clear emits campaign completion")
	_check(campaign_events.size() == 1, "campaign reward integration receives one completion event")
	if campaign_events.size() == 1:
		_check(bool(campaign_events[0].get("first_clear", false)), "new normal phase is reported as a first clear")
		_check(StringName(campaign_events[0].get("difficulty_id", &"")) == &"normal", "completion event retains difficulty identity")
	_check(int(rewards.call("get_currency_balance")) == balance_before, "unapproved campaign reward catalog grants no speculative currency")
	_check(not bool(progression.call("is_first_clear_reward_claimed", &"normal", &"1-1")), "disabled reward remains unclaimed")
	_check(_journey_progress(rewards, "j_first_phase") == 1, "journey unique-phase count includes the normal first clear")

	for chapter_id in progression.call("get_chapter_ids"):
		var chapter: Variant = progression.call("get_chapter", chapter_id)
		for phase_variant in chapter.phases:
			var phase_id := StringName(phase_variant.phase_id)
			if phase_id != &"1-1":
				_check(progression.call("complete_phase", phase_id, &"normal"), "normal campaign advances through %s" % String(phase_id))
	_check(progression.call("is_difficulty_unlocked", &"hard"), "completing the final normal phase unlocks hard")
	_check(progression.call("complete_phase", &"1-1", &"hard"), "same phase completes independently on hard")
	_check(bool(campaign_events.back().get("first_clear", false)), "hard has its own first-clear state")
	_check(_journey_raw_count(rewards, "unique_phases") == 41, "journey unique-phase count aggregates difficulty-specific first clears")
	var events_before_replay := campaign_events.size()
	_check(progression.call("complete_phase", &"1-1", &"normal"), "previously completed phase can be repeated")
	_check(campaign_events.size() == events_before_replay + 1, "a repeated victory is recorded as an event")
	_check(not bool(campaign_events.back().get("first_clear", true)), "repeating a phase is not reported as a first clear")
	_check(_journey_raw_count(rewards, "unique_phases") == 41, "repeating a phase does not increase unique-phase progress")

	var ledger_path := ProjectSettings.globalize_path("res://.godot/campaign_reward_receipt_test.cfg")
	rewards.set("persistence_test_path", ledger_path)
	rewards.set("_campaign_reward_receipts", {"first_clear:normal:1-1": true})
	_check(rewards.call("_save_economy"), "campaign reward receipt saves in the existing economy file")
	var reloaded := load("res://scripts/rewards/reward_manager.gd").new() as Node
	reloaded.set("persistence_test_path", ledger_path)
	root.add_child(reloaded)
	await process_frame
	var receipts: Dictionary = reloaded.get("_campaign_reward_receipts")
	_check(bool(receipts.get("first_clear:normal:1-1", false)), "campaign reward receipt survives economy reload")
	reloaded.queue_free()
	rewards.disconnect("campaign_progress_changed", callback)
	_finish()

func _journey_progress(rewards: Node, mission_id: String) -> int:
	for entry_variant in rewards.call("get_missions", "journey"):
		var entry: Dictionary = entry_variant
		if str(entry.get("id", "")) == mission_id:
			return int(entry.get("progress", 0))
	return -1

func _journey_raw_count(rewards: Node, metric: String) -> int:
	var mission_state: Object = rewards.get("_missions")
	var data: Dictionary = mission_state.get("data")
	var journey: Dictionary = data.get("journey", {})
	var counts: Dictionary = journey.get("counts", {})
	return int(counts.get(metric, 0))

func _check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1
		push_error(label)

func _finish() -> void:
	print("Campaign reward integration: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
