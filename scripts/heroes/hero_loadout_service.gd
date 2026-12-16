extends RefCounted
## Validates skill loadouts before mutating an unlocked hero.
const SkillCatalogScript = preload("res://scripts/combat/skill_catalog.gd")
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")

static func validate(profile: HeroProfile, slots: Array) -> Dictionary:
	if profile == null or not profile.is_unlocked or slots.size() > 2:
		return {"ok": false}
	var valid: Array[StringName] = []
	for raw in slots:
		if not (raw is String or raw is StringName):
			return {"ok": false}
		var id := StringName(raw)
		if id == &"":
			continue
		if SkillCatalogScript.get_skill(id).is_empty() or not TalentCatalog.active_unlocked(profile.talent_ranks, id) or valid.has(id):
			return {"ok": false}
		valid.append(id)
	return {"ok": true, "slots": valid}
