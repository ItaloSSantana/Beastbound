extends SceneTree

const History = preload("res://scripts/combat/battle_history_manager.gd")
const Unit = preload("res://scripts/combat/combatant_data.gd")

var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := History.new()
	manager.persistence_test_path = "user://test_stage6_battle_history.cfg"
	manager.history_limit = 2
	root.add_child(manager)
	await process_frame
	var hero := Unit.new(&"tigran", "Tigran", false, 100, 20, 10, 1.0, 3)
	var enemy := Unit.new(&"slime_green", "Slime verde", true, 100, 10, 4, 0.8, 2)
	manager.call("begin_battle", &"1-1", &"normal", [hero], 2)
	manager.call("set_wave_started", 1, [enemy])
	manager.call("advance_combat_time", 3.0, [hero.id, enemy.id])
	manager.call("record_action", hero.id)
	seed(6106)
	var expected_rng := randf()
	seed(6106)
	manager.call("record_action", hero.id)
	_check(is_equal_approx(randf(), expected_rng), "telemetria não consome números aleatórios do combate")
	manager.call("record_skill", hero.id, &"test_skill")
	manager.call("record_hit", hero.id, enemy.id, {"raw_damage": 20, "calculated_damage": 12, "mitigated_damage": 8, "critical": true, "overkill": 2}, 10, &"direct", true)
	manager.call("record_hit", enemy.id, hero.id, {"raw_damage": 10, "calculated_damage": 10, "blocked": true, "blocked_damage": 4}, 6)
	manager.call("record_hit", enemy.id, hero.id, {"raw_damage": 20, "calculated_damage": 20, "shield_absorbed": 8}, 12)
	manager.call("record_healing", hero.id, hero.id, 20, 10, &"skill")
	manager.call("record_shield", hero.id, hero.id, 14.0)
	manager.call("record_effect", hero.id, hero.id, &"guard", true)
	var report: Dictionary = manager.call("finish_battle", "victory", 1, 1)
	_check(report.get("result") == "victory", "relatório mantém o resultado confirmado")
	var actors: Dictionary = report.get("actors", {})
	var hero_stats: Dictionary = actors.get("tigran", {})
	var enemy_stats: Dictionary = actors.get("slime_green", {})
	_check(int(hero_stats.get("direct_damage", 0)) == 10 and int(hero_stats.get("damage_dealt", 0)) == 10, "dano aplicado e dano direto não contam overkill como HP perdido")
	_check(int(enemy_stats.get("damage_mitigated", 0)) == 8 and int(enemy_stats.get("damage_overkill", 0)) == 2, "mitigação e overkill permanecem categorias distintas")
	_check(int(hero_stats.get("damage_received", 0)) == 18 and int(hero_stats.get("damage_blocked", 0)) == 4 and int(hero_stats.get("damage_absorbed", 0)) == 8, "dano ao HP, bloqueio e escudo são separados")
	_check(is_equal_approx(float(hero_stats.get("block_rate", 0.0)), 0.5), "taxa de bloqueio usa tentativas de defesa recebidas")
	_check(int(hero_stats.get("healing_attempted", 0)) == 20 and int(hero_stats.get("healing_effective", 0)) == 10 and int(hero_stats.get("healing_wasted", 0)) == 10, "cura efetiva e desperdiçada são separadas")
	_check(is_equal_approx(float(hero_stats.get("critical_rate", 0.0)), 1.0) and int(hero_stats.get("skills_used", 0)) == 1, "crítico usa tentativas diretas e habilidade mantém contagem própria")
	_check(int(hero_stats.get("positive_effects", {}).get("guard", 0)) == 1 and int(hero_stats.get("enemies_defeated", 0)) == 1, "efeito confirmado e derrota são atribuídos ao herói")
	_check(is_equal_approx(float(report.get("team_summary", {}).get("dps_combat_time", 0.0)), 10.0 / 3.0), "DPS coletivo divide dano aplicado pelo tempo efetivo")
	var reloaded := History.new()
	reloaded.persistence_test_path = manager.persistence_test_path
	reloaded.history_limit = 2
	root.add_child(reloaded)
	await process_frame
	var persisted_report: Dictionary = reloaded.call("get_report", str(report.get("id", "")))
	_check(not persisted_report.is_empty() and persisted_report.get("result") == "victory", "relatório persiste após criar outra instância")
	_check(int(reloaded.call("get_lifetime_stats").get("victories", 0)) == 1, "contagem vitalícia persiste com o histórico")
	manager.queue_free()
	reloaded.queue_free()
	await process_frame
	var benchmark := History.new()
	benchmark.persistence_test_path = "user://test_stage6_battle_history_benchmark.cfg"
	root.add_child(benchmark)
	var benchmark_party: Array[CombatantData] = []
	var living_ids: Array[StringName] = []
	for index in range(3):
		var actor := Unit.new(StringName("hero_%d" % index), "Herói %d" % index, false, 100, 20, 10, 1.0, 3)
		benchmark_party.append(actor)
		living_ids.append(actor.id)
	for index in range(3):
		var actor := Unit.new(StringName("enemy_%d" % index), "Inimigo %d" % index, true, 100, 10, 4, 0.8, 2)
		living_ids.append(actor.id)
	benchmark.call("begin_battle", &"1-1", &"normal", benchmark_party, 1)
	var benchmark_started_usec := Time.get_ticks_usec()
	for _frame in range(10000):
		benchmark.call("advance_combat_time", 1.0 / 60.0, living_ids)
	var benchmark_elapsed_msec := float(Time.get_ticks_usec() - benchmark_started_usec) / 1000.0
	print("Stage 6 telemetria: 10.000 agregações de 6 combatentes em %.2f ms (%.3f ms por frame simulado)." % [benchmark_elapsed_msec, benchmark_elapsed_msec / 10000.0])
	_check(benchmark_elapsed_msec < 3000.0, "agregação incremental de telemetria permanece dentro do orçamento de 3 s por 10.000 frames")
	var benchmark_report: Dictionary = benchmark.call("get_current_report")
	_check(is_equal_approx(float(benchmark_report.get("combat_seconds", 0.0)), 10000.0 / 60.0), "telemetria incrementa duração sem recalcular o relatório por frame")
	benchmark.queue_free()
	await process_frame
	if FileAccess.file_exists("user://test_stage6_battle_history.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_stage6_battle_history.cfg"))
	if FileAccess.file_exists("user://test_stage6_battle_history_benchmark.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_stage6_battle_history_benchmark.cfg"))
	print("Stage 6 battle history: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS: " + message)
	else:
		_failures += 1
		push_error("FAIL: " + message)
