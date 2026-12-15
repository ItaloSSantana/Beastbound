extends RefCounted
## Shared battlefield geometry in the 1080 x 950 logical combat area.
## Coordinates represent feet/ground contact, not the top-left of a sprite.
const HERO_FORMATION := [Vector2(340.0, 744.0), Vector2(155.0, 696.0)]
const MIN_MELEE_HORIZONTAL_GAP := 82.0
const ENEMY_FEET := {&"slime": Vector2(690.0, 720.0), &"mushroom": Vector2(845.0, 720.0), &"emerald_guardian": Vector2(725.0, 720.0)}
const MELEE_RANGE := {&"tigran": 175.0, &"brutus": 125.0, &"niko": 95.0}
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
	if String(enemy_id).ends_with("_3"):
		return Vector2(995.0, 720.0)
	return ENEMY_FEET.get(enemy_id, Vector2(925.0, 720.0))

static func melee_goal(hero_id: StringName, slot: int, target_id: StringName, partner_id: StringName = &"") -> Vector2:
	var target := enemy_feet(target_id)
	var reach := float(MELEE_RANGE.get(hero_id, 140.0))
	# Keep both heroes on the dirt path. Stagger by weapon reach instead of
	# moving one onto the foreground vegetation and the other into the forest.
	if is_melee(partner_id) and partner_id != hero_id:
		var partner_reach := float(MELEE_RANGE[partner_id])
		if reach > partner_reach:
			reach = maxf(reach, partner_reach + MIN_MELEE_HORIZONTAL_GAP)
	if target_id == &"emerald_guardian":
		# Align the melee fighter with the boss on the same ground lane.
		# A second melee fighter retains a small depth stagger for readability.
		var lane_y := target.y
		if is_melee(partner_id) and partner_id != hero_id and reach > float(MELEE_RANGE[partner_id]):
			lane_y += 24.0
		return Vector2(target.x - reach - 250.0, lane_y)
	return Vector2(target.x - reach, formation(slot).y)

static func recovery_duration(hero_id: StringName, attacks_per_second: float) -> float:
	var duration := minf(16.0 / 12.0, maxf(0.1, 1.0 / maxf(0.1, attacks_per_second)))
	return duration * float(16 - int(IMPACT_INDEX.get(hero_id, 7))) / 16.0
