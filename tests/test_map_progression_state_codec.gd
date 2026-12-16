extends SceneTree

var failures := 0

func _init() -> void:
	var codec := load("res://scripts/map/map_progression_state_codec.gd") as Script
	_check(codec != null, "map state codec loads")
	if codec != null:
		var campaigns := {
			&"normal": {
				"current_phase": &"1-2",
				"completed_phases": {&"1-1": true},
				"unlocked_chapters": {1: true},
				"completed_chapters": {},
				"rewards_claimed": {&"1-1": true},
			},
		}
		var difficulties: Array[StringName] = [&"normal", &"hard"]
		var encoded: Dictionary = codec.encode_campaigns(campaigns, difficulties)
		_check(encoded["normal"]["current"] == "1-2", "current phase encoded")
		_check(encoded["normal"]["completed_phases"] == ["1-1"], "completed phases encoded")
		_check(encoded["normal"]["unlocked_chapters"] == [1], "unlocked chapters encoded")
		_check(encoded["normal"]["rewards_claimed"] == ["1-1"], "claimed rewards encoded")
		_check(encoded["hard"]["current"] == "", "missing campaign uses safe defaults")
	print("Map progression state codec failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
