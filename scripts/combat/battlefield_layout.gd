extends RefCounted
## Shared battlefield geometry in the 1080 x 950 logical combat area.
## Coordinates represent feet/ground contact, not the top-left of a sprite.
const HERO_FORMATION := [Vector2(195.0, 800.0), Vector2(365.0, 640.0)]
const ENEMY_FEET := {&"slime": Vector2(730.0, 720.0), &"mushroom": Vector2(925.0, 720.0)}
const MELEE_RANGE := {&"tigran": 175.0, &"brutus": 140.0, &"niko": 115.0}
const MELEE_SPEED := {&"tigran": 640.0, &"brutus": 540.0, &"niko": 760.0}
const IMPACT_INDEX := {&"tigran": 7, &"brutus": 7, &"niko": 5}
const WALK_ADVANCE := 26.0
const MAX_CAMERA_SHIFT := 54.0
const POSITION_EPSILON := 0.5

static func formation(slot: int) -> Vector2:
	return HERO_FORMATION[clampi(slot, 0, HERO_FORMATION.size() - 1)]

static func is_melee(hero_id: StringName) -> bool:
	return MELEE_RANGE.has(hero_id)

static func enemy_feet(enemy_id: StringName) -> Vector2:
	return ENEMY_FEET.get(enemy_id, Vector2(925.0, 720.0))

static func melee_goal(hero_id: StringName, slot: int, target_id: StringName) -> Vector2:
	var target := enemy_feet(target_id)
	# Distinct ground lanes keep two melee heroes from stacking on one another.
	return Vector2(target.x - float(MELEE_RANGE.get(hero_id, 140.0)), formation(slot).y)

static func recovery_duration(hero_id: StringName, attacks_per_second: float) -> float:
	var duration := minf(16.0 / 12.0, maxf(0.1, 1.0 / maxf(0.1, attacks_per_second)))
	return duration * float(16 - int(IMPACT_INDEX.get(hero_id, 7))) / 16.0
