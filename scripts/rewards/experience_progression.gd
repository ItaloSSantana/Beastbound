class_name ExperienceProgression
extends RefCounted

const BASE_XP_TO_NEXT_LEVEL := 80
const XP_STEP_PER_LEVEL := 20

static func required_xp_for_level(level: int) -> int:
	return BASE_XP_TO_NEXT_LEVEL + maxi(0, level - 1) * XP_STEP_PER_LEVEL
