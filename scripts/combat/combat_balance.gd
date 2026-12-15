extends RefCounted

const PHASE_WAVE_COUNTS := [10, 10, 10, 12, 12, 12, 15, 15, 15, 1]
# Provisional tuning, not recovered historical values.
const DIFFICULTY := {&"normal": 1.0, &"hard": 1.35, &"extreme": 1.8}
const INTRO_HP := Vector2(0.40, 0.56)
const INTRO_ATTACK := Vector2(0.38, 0.50)
const INTRO_DEFENSE := Vector2(0.65, 0.80)
# R1: preserve 1-1 through 1-7; increase build pressure without hard gear gates.
const LATE_INTRO_HP := [1.08, 1.22, 1.28]
const LATE_INTRO_ATTACK := [1.06, 1.18, 1.22]
const LATE_INTRO_DEFENSE := [1.02, 1.05, 1.08]

static func wave_count(phase: int) -> int:
	return PHASE_WAVE_COUNTS[clampi(phase, 1, 10) - 1]

static func scales(chapter: int, phase: int, wave: int, difficulty: StringName) -> Dictionary:
	var offset := maxi(0, wave - 1)
	var progression := (1.0 + 0.25 * maxi(0, chapter - 1)) * (1.0 + 0.06 * maxi(0, phase - 1))
	var late_chapter := maxi(0, chapter - 2)
	var factor := progression * (1.0 + 0.08 * late_chapter) * float(DIFFICULTY.get(difficulty, 1.0))
	# Introductory curve: gradually remove the early campaign handicap.
	var intro := clampf(float(phase - 1) / 9.0, 0.0, 1.0)
	var transition := clampf(float((chapter - 2) * 10 + phase) / 10.0, 0.0, 1.0)
	var hp_factor := lerpf(INTRO_HP.x, INTRO_HP.y, intro) if chapter == 1 else lerpf(0.56, 1.0, transition)
	var attack_factor := lerpf(INTRO_ATTACK.x, INTRO_ATTACK.y, intro) if chapter == 1 else lerpf(0.50, 1.0, transition)
	var defense_factor := lerpf(INTRO_DEFENSE.x, INTRO_DEFENSE.y, intro) if chapter == 1 else lerpf(0.80, 1.0, transition)
	if chapter == 1 and phase >= 8:
		var index := clampi(phase - 8, 0, 2)
		hp_factor *= float(LATE_INTRO_HP[index])
		attack_factor *= float(LATE_INTRO_ATTACK[index])
		defense_factor *= float(LATE_INTRO_DEFENSE[index])
	elif chapter == 2:
		# Bridge from 1-10 instead of dropping abruptly at 2-1.
		# Match the original chapter-2 endpoint and all later chapters.
		var bridge := clampf(float(phase - 1) / 9.0, 0.0, 1.0)
		hp_factor = lerpf(0.88, 1.0, bridge)
		attack_factor = lerpf(0.75, 1.0, bridge)
		defense_factor = lerpf(1.06, 1.0, bridge)
	return {"hp": factor * hp_factor * (1.0 + minf(0.012 * offset, 0.24)), "attack": factor * attack_factor * (1.0 + minf(0.008 * offset, 0.16)), "defense": factor * defense_factor, "speed": 1.0 + minf(offset * 0.003, 0.12)}

static func composition(chapter: int, phase: int, wave: int) -> Array[StringName]:
	var result: Array[StringName] = []
	if phase == 10:
		if wave != 1:
			return result
		result.append(StringName(["emerald_guardian", "crystal_guardian", "phoenix", "glacial_guardian"][clampi(chapter, 1, 4) - 1]))
		return result
	if phase == 1 and chapter == 1 and wave <= 5:
		result.append(&"slime" if wave <= 3 else &"mushroom")
	elif phase <= 2 and chapter == 1 and wave <= 3:
		result.append(&"slime")
	elif (wave + phase) % 3 == 0:
		result.assign([&"mushroom", &"slime"])
	else:
		result.assign([&"slime", &"mushroom"])
	if (phase >= 4 or chapter >= 2) and wave % 3 == 0:
		result.append(&"slime" if wave % 2 == 0 else &"mushroom")
	# Introduce one spirit in selected existing slime slots, starting in 1-3.
	if chapter == 1 and phase >= 3 and phase <= 9 and wave % 3 == 1:
		var slot := result.find(&"slime")
		if slot >= 0:
			result[slot] = &"forest_spirit"
	# Keep at least some mushrooms in the phase and avoid adding combatants.
	if chapter == 1 and phase >= 5 and phase <= 9 and wave % 3 == 2:
		var root_slot := result.find(&"mushroom")
		if root_slot >= 0:
			result[root_slot] = &"wandering_root"
	# A standalone elite encounter avoids stacking its area attack with other mobs.
	if chapter == 1 and phase >= 8 and phase <= 9 and wave == wave_count(phase):
		result.assign([&"ancient_treant"])
	return result
