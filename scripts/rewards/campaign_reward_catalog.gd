class_name CampaignRewardCatalog
extends RefCounted

## Additional campaign rewards are disabled until their economy values are approved.
## Existing enemy, wave and chest rewards remain in their current catalogs.
const ADDITIONAL_REWARDS_ENABLED := false
const FIRST_CLEAR_REWARDS: Dictionary = {}
const CHAPTER_CLEAR_REWARDS: Dictionary = {}
const DIFFICULTY_CLEAR_REWARDS: Dictionary = {}

static func first_clear_key(difficulty_id: StringName, phase_id: StringName) -> String:
	return "first_clear:%s:%s" % [String(difficulty_id), String(phase_id)]

static func chapter_clear_key(difficulty_id: StringName, chapter_id: int) -> String:
	return "chapter_clear:%s:%d" % [String(difficulty_id), chapter_id]

static func difficulty_clear_key(difficulty_id: StringName) -> String:
	return "difficulty_clear:%s" % String(difficulty_id)

static func get_reward(kind: StringName, difficulty_id: StringName, phase_id: StringName = &"", chapter_id: int = 0) -> Dictionary:
	if not ADDITIONAL_REWARDS_ENABLED:
		return {}
	var key := ""
	var table: Dictionary = {}
	match kind:
		&"first_clear":
			key = first_clear_key(difficulty_id, phase_id)
			table = FIRST_CLEAR_REWARDS
		&"chapter_clear":
			key = chapter_clear_key(difficulty_id, chapter_id)
			table = CHAPTER_CLEAR_REWARDS
		&"difficulty_clear":
			key = difficulty_clear_key(difficulty_id)
			table = DIFFICULTY_CLEAR_REWARDS
		_:
			return {}
	var value: Variant = table.get(key, {})
	if not value is Dictionary or not bool(value.get("enabled", false)):
		return {}
	return value.duplicate(true)
