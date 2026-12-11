extends SceneTree
const Passives = preload("res://scripts/combat/hero_passives.gd")
const XP = preload("res://scripts/rewards/experience_progression.gd")
func _initialize() -> void:
	var ok := is_equal_approx(Passives.attack_multiplier(&"tigran", 5, 1.0), 1.16)
	ok = ok and is_equal_approx(Passives.attack_multiplier(&"fyra", 4, 1.0), 1.25)
	ok = ok and is_equal_approx(Passives.attack_multiplier(&"niko", 1, 0.3), 1.20)
	ok = ok and XP.required_xp_for_level(1) == 80
	ok = ok and XP.required_xp_for_level(50) > 10000
	quit(0 if ok else 1)
