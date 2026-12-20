extends SceneTree

var failures := 0

func _init() -> void:
	var codec := load("res://scripts/progression/offline_progression_state_codec.gd") as Script
	_check(codec != null, "offline state codec loads")
	if codec != null:
		var state: Dictionary = codec.new_state("session-a")
		_check(int(state.get("version", 0)) == 1, "new state uses current version")
		_check(str(state.get("session_id", "")) == "session-a", "session id preserved")
		var decoded: Dictionary = codec.decode(state)
		_check(decoded == state, "valid state roundtrips")
		_check(codec.decode({"version": 99}).is_empty(), "unknown version rejected")
		_check(codec.decode({"version": 1, "samples": "invalid"}).is_empty(), "invalid samples rejected")
	print("Offline progression state codec failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
