extends RefCounted
class_name OfflineProgressionStateCodec

## Pure validation and defaults for the persisted offline progression state.
## Time, rewards, managers and ConfigFile I/O remain outside this codec.
const VERSION := 1

static func new_state(session_id: String) -> Dictionary:
	return {
		"version": VERSION,
		"session_id": session_id,
		"awaiting_return": false,
		"checkpoint_utc": 0,
		"checkpoint": {},
		"pending_report": {},
		"samples": [],
		"processed_periods": [],
		"last_clock_anomaly": "",
	}

static func decode(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var state: Dictionary = raw
	if int(state.get("version", 0)) != VERSION:
		return {}
	if not state.get("samples", []) is Array:
		return {}
	if not state.get("processed_periods", []) is Array:
		return {}
	if not state.get("pending_report", {}) is Dictionary:
		return {}
	return state.duplicate(true)
