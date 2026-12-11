extends SceneTree
const Balance = preload("res://scripts/combat/combat_balance.gd")
const Passives = preload("res://scripts/combat/hero_passives.gd")
const Attributes = preload("res://scripts/combat/combat_attributes.gd")
func _initialize() -> void:
	var guardian := Attributes.base_values(&"brutus", 1200, 96, 64, 0.72)
	var enemy := Attributes.base_values(&"slime", 500, 80, 30, 1.0)
	var caster := Attributes.base_values(&"luma", 720, 126, 31, 1.05)
	var ok := Passives.retaliation_damage(guardian, enemy) > 0
	ok = ok and is_equal_approx(Passives.healing_amount(caster), 81.9)
	var previous := Balance.scales(1, 10, 1, &"normal")
	var next := Balance.scales(2, 1, 1, &"normal")
	ok = ok and float(next["hp"]) / float(previous["hp"]) < 1.2
	if not ok:
		push_error("Support or chapter transition regression")
	quit(0 if ok else 1)
