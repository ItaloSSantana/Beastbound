extends SceneTree

const Catalog = preload("res://scripts/combat/enemy_catalog.gd")
const Balance = preload("res://scripts/combat/combat_balance.gd")
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	await process_frame
	for difficulty in [&"normal", &"hard", &"extreme"]:
		for phase in range(1, 10):
			var colors := {}
			for wave in range(1, Balance.wave_count(phase) + 1):
				var enemies := Catalog.create_wave(wave, 1, phase, difficulty)
				var expected := Balance.composition(1, phase, wave)
				var actual: Array[StringName] = []
				var ids := {}
				var wave_colors := {}
				var mushroom_count := 0
				for enemy in enemies:
					actual.append(enemy.species_id)
					_check(not ids.has(enemy.id), "Duplicate enemy ID")
					ids[enemy.id] = true
					if enemy.species_id != &"mushroom":
						continue
					mushroom_count += 1
					colors[enemy.enemy_visual_key] = true
					wave_colors[enemy.enemy_visual_key] = true
					var original := Catalog.create_enemy(&"mushroom", wave, 1, phase, difficulty)
					var expected_attributes := original.attributes().duplicate(true)
					if enemy.enemy_visual_key == &"mushroom_green":
						expected_attributes["regen"] = float(expected_attributes["regen"]) + float(original.max_hp) * 0.008
						_check(is_equal_approx(float(enemy.attributes()["regen"]), float(expected_attributes["regen"])), "Green mushroom regeneration")
						expected_attributes["regen"] = enemy.attributes()["regen"]
					else:
						_check(enemy.enemy_visual_key == &"mushroom_red" and enemy.enemy_abilities.size() == original.enemy_abilities.size() + 1, "Red mushroom venom ability")
					_check(enemy.attributes() == expected_attributes, "Variant changed unrelated attributes")
					_check(enemy.enemy_reward_id == original.enemy_reward_id, "Variant changed reward")
				_check(actual == expected, "Original composition changed")
				_check(mushroom_count < 2 or wave_colors.size() == 2, "Two mushrooms must have different colors")
			_check(colors.has(&"mushroom_green") and colors.has(&"mushroom_red"), "Both colors must occur in phase %d" % phase)
		var boss := Catalog.create_wave(1, 1, 10, difficulty)
		_check(boss.size() == 1 and boss[0].species_id == &"emerald_guardian", "Boss encounter changed")
	print("Chapter one variants: %d failures" % failures)
	quit(1 if failures > 0 else 0)
