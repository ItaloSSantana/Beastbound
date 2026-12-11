class_name ExperienceProgression
extends RefCounted

const BASE_XP_TO_NEXT_LEVEL := 80
const XP_STEP_PER_LEVEL := 20

static func required_xp_for_level(level: int) -> int:
	var offset := maxi(0, level - 1)
	var late := maxi(0, level - 12)
	return BASE_XP_TO_NEXT_LEVEL + offset * XP_STEP_PER_LEVEL + late * late * 8
