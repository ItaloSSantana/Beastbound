extends RefCounted
# Heuristics for simulated players, not production gameplay rules.
const Talents = preload("res://scripts/heroes/talent_catalog.gd")
const Items = preload("res://scripts/rewards/item_catalog.gd")
const Skills = preload("res://scripts/combat/skill_catalog.gd")
const NAMES := ["Casual", "Regular", "Dedicated", "Hardcore", "Collector", "Strategic"]
const MINUTES := [20, 60, 180, 480, 60, 120]
const CADENCE := [120.0, 60.0, 30.0, 15.0, 60.0, 30.0]
const ENHANCE_LIMIT := [0, 3, 6, 15, 2, 8]
const RESERVE := [0, 500, 400, 0, 1000, 800]
const DEFENSE := ["vigor", "armor", "skin", "guard", "bastion", "balance", "wall", "last", "bastion-strength", "bastion-duration"]
const SUPPORT := ["step", "breath", "trail", "roots", "wild", "roots-power", "roots-quick", "energy", "rush", "quick"]
const OFFENSE := ["force", "edge", "focus", "frenzy", "blood", "duelist", "king", "brutal", "brutal-force", "double", "bleed", "long-bleed"]

static func priority(hero: StringName, policy: int) -> Array:
	if policy < 2:
		return ["force", "vigor", "edge", "armor", "brutal", "step"] + OFFENSE + DEFENSE + SUPPORT
	if hero == &"brutus":
		return DEFENSE + OFFENSE + SUPPORT
	if hero == &"luma":
		return SUPPORT + DEFENSE + OFFENSE
	# Strategic Auto invests in sustain early; explicit Offense/Defense modes
	# still override this ordering, and other profiles retain their behavior.
	if policy == 5:
		return ["force", "edge", "vigor", "armor", "skin", "guard"] + OFFENSE + SUPPORT + DEFENSE
	return OFFENSE + SUPPORT + DEFENSE

static func next_talent(profile: HeroProfile, policy: int, mode: String = "Auto") -> String:
	var ordered := priority(profile.id, policy)
	match mode:
		"Offense": ordered = OFFENSE + DEFENSE + SUPPORT
		"Defense": ordered = DEFENSE + SUPPORT + OFFENSE
		"Utility": ordered = SUPPORT + DEFENSE + OFFENSE
		"None": return ""
	# Reach branch nodes before repeatedly upgrading the same prerequisite.
	for rank in range(5):
		for raw in ordered + Talents.DEFINITIONS.keys():
			var id := str(raw)
			if int(profile.talent_ranks.get(id, 0)) == rank and Talents.can_invest(profile.talent_ranks, id, profile.talent_budget_level()):
				return id
	return ""

static func loadout(profile: HeroProfile, policy: int) -> Array[StringName]:
	var result: Array[StringName] = []
	var preferred: Array = ["brutal", "quake", "rush"]
	if policy >= 2:
		if profile.id == &"brutus":
			preferred = ["bastion", "roots", "quake", "blood", "brutal", "rush"]
		elif profile.id == &"luma":
			preferred = ["roots", "blood", "bastion", "quake", "brutal", "rush"]
		else:
			preferred = ["blood", "brutal", "roots", "quake", "rush", "bastion"]
	for raw in preferred:
		var id := StringName(raw)
		if Talents.active_unlocked(profile.talent_ranks, id) and not Skills.get_skill(id, profile.id, profile.talent_ranks).is_empty():
			result.append(id)
		if result.size() == 2:
			break
	return result

static func item_score(id: StringName, hero: StringName, policy: int) -> float:
	var item := Items.get_item(id)
	if item == null:
		return 0.0
	var data: Dictionary = Items.instances.get(id, {})
	if policy <= 1 or policy == 4:
		return float(int(data.get("level", 1)) * 10 + int(data.get("rarity", 0))) + Items.enhancement(id) * 0.3
	var magic := hero in [&"fyra", &"luma"]
	var tank := hero == &"brutus"
	var weights := {"physical": 0.15 if magic else 1.0, "magic": 1.0 if magic else 0.15, "hp": 0.06 if tank else 0.035, "armor": 0.9 if tank else 0.45, "magic_defense": 0.65 if tank else 0.35, "block": 100.0 if tank else 45.0, "healing_done": 120.0 if hero == &"luma" else 10.0, "crit": 110.0 if hero == &"niko" else 60.0, "crit_damage": 40.0, "dodge": 70.0, "cooldown": 90.0, "reduction": 120.0, "speed": 45.0, "physical_pen": 70.0 if not magic else 0.0, "magic_pen": 70.0 if magic else 0.0}
	var score := 0.0
	for key in item.modifiers:
		score += float(item.modifiers[key]) * float(weights.get(String(key), 0.2))
	return score
