extends SceneTree

const Bridge = preload("res://scripts/progression/stage6_event_bridge.gd")
const GOAL_PATH := "user://stage6_events_goals_test.cfg"
const COLLECTION_PATH := "user://stage6_events_collections_test.cfg"

var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var goals := root.get_node("PermanentProgressManager")
	goals.set("persistence_test_path", GOAL_PATH)
	goals.call("load_state")
	var collections := root.get_node("CollectionManager")
	collections.set("persistence_test_path", COLLECTION_PATH)
	collections.call("_load_state")
	var bridge := Bridge.new()
	root.add_child(bridge)
	await process_frame
	var reward := {"accepted": true, "reward_key": "stage6-test-slime-001"}
	bridge.call("_on_enemy_rewards", &"slime", reward)
	bridge.call("_on_enemy_rewards", &"slime", reward)
	var metrics: Dictionary = goals.call("get_overview").get("metrics", {})
	_check(int(metrics.get(&"enemies_defeated", 0)) == 1, "reentrega da mesma recompensa não duplica conquista")
	var rewards := root.get_node("RewardManager")
	rewards.set("_run_id", 760013)
	bridge.call("_on_phase_completed", &"normal", &"1-1", false, false, false)
	bridge.call("_on_phase_completed", &"normal", &"1-1", false, false, false)
	metrics = goals.call("get_overview").get("metrics", {})
	_check(int(metrics.get(&"phases_won", 0)) == 1, "mesma conclusão de fase no mesmo run é idempotente")
	bridge.call("_on_status_effect_applied", &"tigran", &"slime", &"guard", true)
	bridge.call("_on_status_effect_applied", &"tigran", &"slime", &"guard", true)
	metrics = goals.call("get_overview").get("metrics", {})
	_check(int(metrics.get(&"effects_applied", 0)) == 2, "aplicações distintas de efeito progridem uma vez cada")
	bridge.call("_on_forge_operation", &"slime_jelly", &"craft", [])
	bridge.call("_on_forge_operation", &"slime_jelly", &"craft", [])
	metrics = goals.call("get_overview").get("metrics", {})
	_check(int(metrics.get(&"forge_operations", 0)) == 2, "duas fabricações do mesmo item contam como operações distintas")
	bridge.queue_free()
	await process_frame
	for path in [GOAL_PATH, COLLECTION_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Stage 6 event integration: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS: " + label)
	else:
		_failures += 1
		push_error("FAIL: " + label)
