class_name EnemyRewardCatalog
extends RefCounted

const COIN_BONUS_EVERY_WAVES := 10
const COIN_BONUS_PER_STEP := 1
# Prior phase 10: 19 paired slime/mushroom waves plus six alternating extras = 264 hero XP.
const REMOVED_BOSS_PHASE_XP := 264
const Content = preload("res://scripts/combat/enemy_content_catalog.gd")

const REWARDS := {
	&"emerald_guardian": {"coins_min": 20, "coins_max": 30, "experience": 30 + REMOVED_BOSS_PHASE_XP, "drops": []},
	&"crystal_guardian": {"coins_min": 30, "coins_max": 45, "experience": 45 + REMOVED_BOSS_PHASE_XP, "drops": []},
	&"phoenix": {"coins_min": 40, "coins_max": 60, "experience": 60 + REMOVED_BOSS_PHASE_XP, "drops": []},
	&"glacial_guardian": {"coins_min": 50, "coins_max": 75, "experience": 80 + REMOVED_BOSS_PHASE_XP, "drops": []},
	&"slime": {
		"coins_min": 2,
		"coins_max": 4,
		"experience": 5,
		"drops": [
			{
				"item_id": &"slime_jelly",
				"quantity_base": 1,
				"drop_chance_percent": 40.0,
				"critical_chance_percent": 10.0,
			},
			{"item_id": &"training_staff", "quantity_base": 1, "drop_chance_percent": 5.0, "critical_chance_percent": 0.0},
		],
	},
	&"mushroom": {
		"coins_min": 3,
		"coins_max": 5,
		"experience": 7,
		"drops": [
			{
				"item_id": &"mushroom_spore",
				"quantity_base": 1,
				"drop_chance_percent": 30.0,
				"critical_chance_percent": 10.0,
			},
			{
				"item_id": &"training_sword",
				"quantity_base": 1,
				"drop_chance_percent": 5.0,
				"critical_chance_percent": 0.0,
			},
			{"item_id": &"training_armor", "quantity_base": 1, "drop_chance_percent": 5.0, "critical_chance_percent": 0.0},
		],
	},
}

static func get_reward_definition(enemy_id: StringName) -> Dictionary:
	var resource := Content.get_reward(enemy_id)
	if resource != null:
		return resource.to_dictionary()
	return REWARDS.get(enemy_id, {}).duplicate(true)

static func has_enemy(enemy_id: StringName) -> bool:
	return REWARDS.has(enemy_id) or Content.get_reward(enemy_id) != null

static func is_boss(enemy_id: StringName) -> bool:
	var definition := Content.get_enemy(enemy_id)
	if definition != null:
		return definition.role == &"boss"
	return enemy_id in [&"emerald_guardian", &"crystal_guardian", &"phoenix", &"glacial_guardian"]
