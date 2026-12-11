class_name HeroPassives
extends RefCounted

static func attack_multiplier(id: StringName, strike: int, target_hp_ratio: float) -> float:
	match id:
		&"tigran":
			return 1.0 + 0.04 * float((maxi(1, strike) - 1) % 5)
		&"fyra":
			return 1.25 if strike % 4 == 0 else 1.0
		&"niko":
			return 1.20 if target_hp_ratio <= 0.35 else 1.0
	return 1.0

static func retaliation_damage(guardian: Dictionary, target: Dictionary) -> int:
	return maxi(1, roundi(maxf(0.0, float(guardian["armor"]) * 0.45 + float(guardian["physical"]) * 0.20 - float(target["armor"]) * 0.25) * (1.0 - clampf(float(target["reduction"]), 0.0, 0.9))))

static func healing_amount(caster: Dictionary) -> float:
	return maxf(0.0, float(caster["magic"]) * 0.55)
