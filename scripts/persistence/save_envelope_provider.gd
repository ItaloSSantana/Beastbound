extends RefCounted
class_name SaveEnvelopeProvider

## Pure serialization provider for journal/snapshot envelopes.
## File paths, atomic publication and transaction ordering remain in SaveManager.

static func encode(body: Dictionary) -> PackedByteArray:
	var payload_json := JSON.stringify(body)
	var envelope := {"payload_json": payload_json, "sha256": _hash_text(payload_json)}
	return JSON.stringify(envelope).to_utf8_buffer()

static func decode(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return {}
	var envelope: Dictionary = parser.data
	if envelope.get("payload_json", null) is String:
		var payload_json := str(envelope["payload_json"])
		if str(envelope.get("sha256", "")) != _hash_text(payload_json):
			return {}
		var payload_parser := JSON.new()
		if payload_parser.parse(payload_json) != OK or not payload_parser.data is Dictionary:
			return {}
		return payload_parser.data
	# Compatibility with the early dictionary envelope format.
	if not envelope.get("payload", {}) is Dictionary:
		return {}
	var legacy_body: Dictionary = envelope["payload"]
	return legacy_body if str(envelope.get("sha256", "")) == _hash_text(JSON.stringify(legacy_body)) else {}

static func _hash_text(value: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value.to_utf8_buffer())
	return context.finish().hex_encode()
