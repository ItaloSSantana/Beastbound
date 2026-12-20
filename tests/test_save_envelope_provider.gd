extends SceneTree

var failures := 0

func _init() -> void:
	var provider := load("res://scripts/persistence/save_envelope_provider.gd") as Script
	_check(provider != null, "envelope provider loads")
	if provider != null:
		var body := {"version": 1, "files": {"user://economy.cfg": {"exists": true, "data": "abc"}}}
		var encoded: PackedByteArray = provider.encode(body)
		var decoded: Dictionary = provider.decode(encoded.get_string_from_utf8())
		_check(_payload_matches(decoded), "envelope roundtrip preserves payload")
		var corrupted := encoded.get_string_from_utf8().replace("abc", "tampered")
		_check(provider.decode(corrupted).is_empty(), "checksum rejects corrupted payload")
		var legacy_body := {"ok": true}
		var legacy_payload := JSON.stringify({"payload": legacy_body, "sha256": _hash(JSON.stringify(legacy_body))})
		_check(bool(provider.decode(legacy_payload).get("ok", false)), "legacy envelope remains readable")
	print("Save envelope provider failures: ", failures)
	quit(1 if failures > 0 else 0)

func _hash(value: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value.to_utf8_buffer())
	return context.finish().hex_encode()

func _payload_matches(payload: Dictionary) -> bool:
	var files: Dictionary = payload.get("files", {})
	var economy: Dictionary = files.get("user://economy.cfg", {})
	return int(payload.get("version", 0)) == 1 and bool(economy.get("exists", false)) and str(economy.get("data", "")) == "abc"

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
