extends SceneTree

const Balance = preload("res://scripts/combat/combat_balance.gd")
const Enemies = preload("res://scripts/combat/enemy_catalog.gd")
const Rewards = preload("res://scripts/rewards/enemy_reward_catalog.gd")
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var bosses := [&"emerald_guardian", &"crystal_guardian", &"phoenix", &"glacial_guardian"]
	var emerald := Enemies.create_enemy(&"emerald_guardian", 1, 1, 10)
	var boss_scale := Balance.scales(1, 10, 1, &"normal")
	check(emerald.max_hp == roundi(8000.0 * float(boss_scale["hp"])), "R3 Emerald HP")
	check(emerald.attack == roundi(155.0 * float(boss_scale["attack"])), "Emerald attack unchanged")
	for chapter in range(1, 5):
		for phase in range(1, 11):
			for wave in range(1, Balance.wave_count(phase) + 1):
				var enemies := Enemies.create_wave(wave, chapter, phase)
				check(enemies.size() >= 1 and enemies.size() <= 3, "Encounter size")
				var ids := {}
				for enemy in enemies:
					check(not ids.has(enemy.id), "Unique instance ID")
					ids[enemy.id] = true
					check(Rewards.has_enemy(enemy.species_id), "Reward catalog")
				if phase == 10 and wave == 1:
					check(enemies.size() == 1 and enemies[0].species_id == bosses[chapter - 1], "Chapter boss")
				else:
					for enemy in enemies:
						check(enemy.species_id not in bosses, "No premature boss")
	for chapter in range(1, 5):
		check(Balance.wave_count(10) == 1, "Boss phase has exactly one wave")
		check(int(Rewards.get_reward_definition(bosses[chapter - 1])["experience"]) == [294, 309, 324, 344][chapter - 1], "Boss victory preserves previous full phase hero XP")
		check(Enemies.create_wave(2, chapter, 10).is_empty(), "No additional boss waves")
		var boss := Enemies.create_enemy(bosses[chapter - 1], 1, chapter, 10)
		var old_wave := Enemies.create_enemy(bosses[chapter - 1], 20, chapter, 10)
		check(boss.max_hp == old_wave.max_hp and boss.attack == old_wave.attack, "Boss tuning independent of wave index")
		check(boss.max_hp > Enemies.create_enemy(&"mushroom", 15, chapter, 9).max_hp * 3, "Boss has dedicated endurance")
	check(Enemies.create_wave(5, 1, 1).size() == 1, "Intro single enemy")
	check(Enemies.create_wave(6, 1, 1).size() == 2, "Intro paired enemies")
	var normal := Enemies.create_enemy(&"slime", 1)
	check(normal.max_hp == 216 and normal.attack == 30, "Intro enemy stats")
	var hard := Enemies.create_enemy(&"slime", 1, 1, 1, &"hard")
	var extreme := Enemies.create_enemy(&"slime", 1, 1, 1, &"extreme")
	check(normal.max_hp < hard.max_hp and hard.max_hp < extreme.max_hp, "Difficulty scaling")
	check(Enemies.create_enemy(&"slime", 1, 2).max_hp > normal.max_hp, "Chapter scaling")
	check(Enemies.create_enemy(&"slime", 1, 1, 2).max_hp > normal.max_hp, "Phase scaling")
	check(Enemies.create_enemy(&"slime", 2).max_hp > normal.max_hp, "Wave scaling")
	var crystal := Enemies.create_enemy(&"crystal_guardian", 1)
	var phoenix := Enemies.create_enemy(&"phoenix", 1)
	check(crystal.defense == roundi(roundi(35.0 * float(Balance.scales(1, 1, 1, &"normal")["defense"])) * 1.5), "Crystal passive defense")
	check(is_equal_approx(phoenix.attack_speed, 1.125), "Phoenix passive speed")
	for phase in range(1, 8):
		var intro := float(phase - 1) / 9.0
		var baseline := 1.0 + 0.06 * float(phase - 1)
		var actual := Balance.scales(1, phase, 1, &"normal")
		check(is_equal_approx(float(actual["hp"]), baseline * lerpf(0.40, 0.56, intro)), "Preserve early HP")
		check(is_equal_approx(float(actual["attack"]), baseline * lerpf(0.38, 0.50, intro)), "Preserve early attack")
		check(is_equal_approx(float(actual["defense"]), baseline * lerpf(0.65, 0.80, intro)), "Preserve early defense")
	for phase in range(8, 11):
		var before := Balance.scales(1, phase - 1, 1, &"normal")
		var after := Balance.scales(1, phase, 1, &"normal")
		check(float(after["hp"]) > float(before["hp"]) and float(after["attack"]) > float(before["attack"]), "Increasing late intro pressure")
	var last_intro := Balance.scales(1, 10, 1, &"normal")
	var chapter_two := Balance.scales(2, 1, 1, &"normal")
	check(absf(float(chapter_two["hp"]) / float(last_intro["hp"]) - 1.0) < 0.03, "Smooth HP transition")
	check(absf(float(chapter_two["attack"]) / float(last_intro["attack"]) - 1.0) < 0.03, "Smooth attack transition")
	print("Core balance failures: %d" % failures)
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
