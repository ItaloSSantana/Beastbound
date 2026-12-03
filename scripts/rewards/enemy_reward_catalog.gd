class_name EnemyRewardCatalog
extends RefCounted

const COIN_BONUS_EVERY_WAVES := 10
const COIN_BONUS_PER_STEP := 1

const REWARDS := {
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
		],
	},
}

static func get_reward_definition(enemy_id: StringName) -> Dictionary:
	return REWARDS.get(enemy_id, {}).duplicate(true)

static func has_enemy(enemy_id: StringName) -> bool:
	return REWARDS.has(enemy_id)
