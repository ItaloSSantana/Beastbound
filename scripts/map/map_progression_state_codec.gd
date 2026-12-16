extends RefCounted
class_name MapProgressionStateCodec

## Pure encoder for campaign state persisted by MapProgression.
## Validation and migration remain in the manager because they require the
## current MapData catalog and unlock rules.
static func encode_campaigns(campaigns: Dictionary, difficulty_ids: Array[StringName]) -> Dictionary:
	var encoded := {}
	for difficulty_id in difficulty_ids:
		var state: Dictionary = campaigns.get(difficulty_id, {}) as Dictionary
		var completed: Array[String] = []
		for phase_id in state.get("completed_phases", {}):
			completed.append(String(phase_id))
		var unlocked_chapters: Array[int] = []
		for chapter_id in state.get("unlocked_chapters", {}):
			unlocked_chapters.append(int(chapter_id))
		var completed_chapters: Array[int] = []
		for chapter_id in state.get("completed_chapters", {}):
			completed_chapters.append(int(chapter_id))
		var claimed_rewards: Array[String] = []
		for phase_id in state.get("rewards_claimed", {}):
			claimed_rewards.append(String(phase_id))
		encoded[String(difficulty_id)] = {
			"current": String(state.get("current_phase", &"")),
			"completed_phases": completed,
			"unlocked_chapters": unlocked_chapters,
			"completed_chapters": completed_chapters,
			"rewards_claimed": claimed_rewards,
		}
	return encoded
