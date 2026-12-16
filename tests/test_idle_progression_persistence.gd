extends SceneTree

const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")
const OFFLINE_TEST_PATH := "user://stage3_offline_test.cfg"
const ECONOMY_TEST_PATH := "user://stage3_economy_test.cfg"
const ROSTER_TEST_PATH := "user://stage3_roster_test.cfg"
const MAP_TEST_PATH := "user://stage3_map_test.cfg"
const BOND_TEST_PATH := "user://stage3_bond_test.cfg"
const TX_A := "user://stage3_tx_a.cfg"
const TX_B := "user://stage3_tx_b.cfg"

var _failures := 0
var _offline: Node
var _rewards: Node
var _roster: Node
var _map: Node
var _bonds: Node
var _game: Node

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	_offline = root.get_node("OfflineProgression")
	_rewards = root.get_node("RewardManager")
	_roster = root.get_node("HeroRoster")
	_map = root.get_node("MapProgression")
	_bonds = root.get_node("BondManager")
	_game = root.get_node("GameManager")
	_setup_isolated_domains()
	_test_transaction_rollback()
	_test_new_account_and_conservative_estimate()
	await _test_pending_report_and_idempotent_claim()
	_test_blocked_team_change_and_clock()
	_test_recovery_snapshot()
	_finish()

func _setup_isolated_domains() -> void:
	_offline.set("persistence_test_path", OFFLINE_TEST_PATH)
	_rewards.set("persistence_test_path", ECONOMY_TEST_PATH)
	_roster.set("persistence_test_path", ROSTER_TEST_PATH)
	_map.set("persistence_test_path", MAP_TEST_PATH)
	_bonds.set("persistence_test_path", BOND_TEST_PATH)
	_offline.set("_game_manager", _game)
	_offline.set("_hero_roster", _roster)
	_offline.set("_reward_manager", _rewards)
	_offline.set("_map_progression", _map)
	_offline.set("_bond_manager", _bonds)
	_map.call("reset_session")
	_map.call("_save_progress")
	_roster.call("_save_roster")
	_rewards.call("_save_economy")
	_bonds.call("_save_progress")
	_offline.set("_state", _offline.call("_new_state"))
	_offline.call("_save_state")
	_game.call("set_paused", true)

func _test_transaction_rollback() -> void:
	_check(_save_value(TX_A, "value", "before-a"), "journal fixture A writes atomically")
	_check(_save_value(TX_B, "value", "before-b"), "journal fixture B writes atomically")
	var saver := root.get_node("SaveManager")
	saver.set("transaction_journal_path", "user://stage3_test_journal.json")
	var result: Dictionary = saver.call("transaction", "stage3-rollback-test", PackedStringArray([TX_A, TX_B]), func() -> bool:
		_save_value(TX_A, "value", "after-a")
		_save_value(TX_B, "value", "after-b")
		return false
	)
	_check(not bool(result.get("ok", true)), "transação interrompida informa falha")
	_check(_read_value(TX_A, "value") == "before-a" and _read_value(TX_B, "value") == "before-b", "transação revertida restaura todos os arquivos")
	var paths := PackedStringArray([TX_A, TX_B])
	var before_image: Dictionary = saver.call("_capture_files", paths)
	var journal := {"version": 1, "id": "stage3-crash-recovery", "state": "prepared", "files": before_image}
	_check(bool(saver.call("_write_envelope", "user://stage3_test_journal.json", journal)), "journal preparado é persistido antes de mutações")
	_save_value(TX_A, "value", "crash-a")
	_save_value(TX_B, "value", "crash-b")
	saver.call("_recover_transaction")
	_check(_read_value(TX_A, "value") == "before-a" and _read_value(TX_B, "value") == "before-b", "reabertura simula recuperação integral de transação interrompida")

func _test_new_account_and_conservative_estimate() -> void:
	_map.call("reset_session")
	var team: Array[StringName] = _roster.call("get_team_ids")
	var checkpoint: Dictionary = _offline.call("_capture_checkpoint")
	var new_account_report: Dictionary = _offline.call("_calculate_report", 3600, checkpoint, 2_000_000_000, 2_000_003_600)
	_check(new_account_report.is_empty(), "conta sem fase concluída não recebe recompensa offline")
	_check(_map.call("complete_phase", &"1-1", &"normal"), "fixture conclui fase somente para habilitar farm")
	_offline.set("simulation_unix_time", 2_000_000_000)
	_offline.set("simulation_ticks_msec", 70_000)
	_offline.set("_attempt_started_msec", 10_000)
	_offline.call("_on_automatic_restart", &"defeat")
	var failed_checkpoint: Dictionary = _offline.call("_capture_checkpoint")
	_check((_offline.call("_calculate_report", 3600, failed_checkpoint, 2_000_000_000, 2_000_003_600) as Dictionary).is_empty(), "equipe sem vitórias recentes não recebe farm offline")
	_offline.set("_attempt_started_msec", 70_000)
	_offline.set("simulation_ticks_msec", 130_000)
	_offline.call("_record_attempt", true)
	var samples: Array = _offline.get("_state").get("samples", [])
	_check(samples.size() == 2 and bool(samples[0].get("victory", true)) == false and bool(samples[1].get("victory", false)), "histórico inclui vitórias e derrotas reais da equipe")
	_offline.call("_on_automatic_restart", &"advance")
	_check((_offline.get("_state").get("samples", []) as Array).size() == 2, "avanço após vitória não é registrado como derrota")
	var no_samples_for_team := checkpoint.duplicate(true)
	no_samples_for_team["team_signature"] = "different-team-configuration"
	_check((_offline.call("_calculate_report", 3600, no_samples_for_team, 2_000_000_000, 2_000_003_600) as Dictionary).is_empty(), "troca de equipamento/talento/equipe invalida o histórico incompatível")
	if not team.is_empty():
		var original_signature: String = _offline.call("_team_signature", team)
		var profile: Variant = _roster.call("get_profile", team[0])
		var original_talents: Dictionary = profile.talent_ranks.duplicate(true)
		profile.talent_ranks["stage3_signature_probe"] = 1
		_check(str(_offline.call("_team_signature", team)) != original_signature, "alteração de talentos muda a assinatura de desempenho")
		profile.talent_ranks = original_talents
		var original_equipment: Dictionary = _rewards.get("_equipped").duplicate(true)
		var equipment_state: Dictionary = _rewards.get("_equipped")
		equipment_state[team[0]] = {"weapon": "stage3_signature_probe"}
		_check(str(_offline.call("_team_signature", team)) != original_signature, "alteração de equipamento muda a assinatura de desempenho")
		_rewards.set("_equipped", original_equipment)
	_check(not team.is_empty(), "equipe isolada tem participantes para testar progressão")

func _test_pending_report_and_idempotent_claim() -> void:
	const BASE_UTC := 2_000_000_000
	_rewards.set("_energy", 29)
	_rewards.set("_next_energy_at", BASE_UTC + 5)
	_game.call("set_paused", false)
	_offline.set("simulation_unix_time", BASE_UTC)
	_offline.set("simulation_ticks_msec", 100_000)
	_offline.call("handle_background")
	_check(bool(_game.call("is_paused")), "aplicativo em segundo plano pausa combate sem perder intenção anterior")
	_offline.set("simulation_unix_time", BASE_UTC + 3_600)
	_offline.set("simulation_ticks_msec", 3_700_000)
	var one_hour_started := Time.get_ticks_usec()
	_offline.call("handle_foreground")
	var one_hour_ms := float(Time.get_ticks_usec() - one_hour_started) / 1000.0
	print("Offline return compute (1h): %.3f ms" % one_hour_ms)
	var report: Dictionary = _offline.call("get_pending_report")
	_check(not report.is_empty(), "retorno prepara relatório persistente")
	_check(int(report.get("credited_seconds", 0)) == 3_600, "retorno contabiliza o período decorrido")
	_check(int(report.get("total_elapsed_seconds", 0)) == 3_600, "relatório separa ausência total do tempo creditado")
	_check(int(report.get("estimated_wins", 0)) > 0 and int(report.get("estimated_wins", 0)) < int(report.get("estimated_attempts", 0)), "vitórias usam limite inferior conservador de Wilson")
	_check(int(report.get("coins", 0)) > 0 and not (report.get("items", {}) as Dictionary).is_empty(), "retorno offline agrega moedas e itens usando probabilidades reais dos catálogos")
	var report_items: Dictionary = report.get("items", {})
	var valid_offline_items := true
	for raw_id in report_items:
		valid_offline_items = valid_offline_items and ItemCatalogScript.has_item(StringName(raw_id))
	_check(valid_offline_items, "drops do retorno pertencem ao catálogo de itens real")
	_check(int(report.get("energy_recovered", 0)) == int(_rewards.call("get_energy")) - int(report.get("battle_checkpoint", {}).get("energy", 0)), "recuperação de energia usa o calendário real de regeneração")
	var farm_checkpoint: Dictionary = report.get("battle_checkpoint", {}).duplicate(true)
	var offline_state: Dictionary = _offline.get("_state")
	offline_state["pending_report"] = {}
	offline_state["session_id"] = _offline.call("_new_session_id")
	_offline.set("_state", offline_state)
	var eight_hour_started := Time.get_ticks_usec()
	_offline.call("_process_return", BASE_UTC, BASE_UTC + 9 * 3600, farm_checkpoint)
	var eight_hour_ms := float(Time.get_ticks_usec() - eight_hour_started) / 1000.0
	print("Offline return compute (8h capped): %.3f ms" % eight_hour_ms)
	var capped_report: Dictionary = _offline.call("get_pending_report")
	_check(int(capped_report.get("credited_seconds", 0)) == 8 * 3600 and int(capped_report.get("total_elapsed_seconds", 0)) == 9 * 3600, "ausência maior que o limite conserva tempo total e limita o crédito a oito horas")
	_check(eight_hour_ms < 1000.0, "cálculo do limite de oito horas conclui em menos de um segundo")
	report = capped_report
	var offline_script := load("res://scripts/progression/offline_progression_manager.gd") as Script
	var reloaded := offline_script.new() as Node
	reloaded.set("persistence_test_path", OFFLINE_TEST_PATH)
	reloaded.call("_load_state")
	_check(reloaded.call("has_pending_report"), "relatório pendente sobrevive a recarga do save após retorno")
	reloaded.free()
	var completion_state_before := StringName(_map.call("get_current_phase_id_for", &"normal"))
	var currency_before := int(_rewards.call("get_currency_balance"))
	var main_scene := load("res://Main.tscn") as PackedScene
	var shell := main_scene.instantiate()
	root.add_child(shell)
	await process_frame
	await process_frame
	var modal := shell.get_node_or_null("OfflineReturnModal")
	_check(modal != null, "shell abre o modal de retorno quando existe resgate pendente")
	_check(bool(shell.call("navigation_blocked")), "modal pendente bloqueia navegação do shell")
	if modal != null:
		modal.call("_claim")
		await process_frame
		await process_frame
	_check(not bool(_offline.call("has_pending_report")), "resgate confirmado encerra o relatório pendente")
	_check(int(_rewards.call("get_currency_balance")) == currency_before + int(report.get("coins", 0)), "resgate credita moedas offline uma vez")
	var delivered_items: Dictionary = report.get("items", {})
	for raw_id in delivered_items:
		var item_id := StringName(raw_id)
		_check(int(_rewards.call("get_item_quantity", item_id)) + int(_rewards.call("get_reserved_item_quantity", item_id)) >= int(delivered_items[raw_id]), "item offline %s chega a Inventário/Reserva" % item_id)
	_check(not bool(shell.call("navigation_blocked")), "navegação retorna após fechar o modal de resgate")
	_check(StringName(_map.call("get_current_phase_id_for", &"normal")) == completion_state_before, "farm offline não avança nem desbloqueia fases")
	_check(not bool(_game.call("is_paused")), "combate retoma após resgate quando estava ativo antes da ausência")
	var mission_data: Dictionary = _rewards.get("_missions").get("data")
	var daily_counts: Dictionary = mission_data.get("daily", {}).get("counts", {})
	_check(int(daily_counts.get("phases", 0)) > 0, "vitórias estimadas contam apenas para a missão compatível de fases")
	var duplicate: Dictionary = _offline.call("claim_pending_report")
	_check(not bool(duplicate.get("ok", true)), "período resgatado não pode ser aplicado uma segunda vez")
	_game.call("set_paused", true)
	_offline.set("simulation_unix_time", BASE_UTC + 40_000)
	_offline.set("simulation_ticks_msec", 4_000_000)
	_offline.call("handle_background")
	_offline.set("simulation_unix_time", BASE_UTC + 40_010)
	_offline.set("simulation_ticks_msec", 4_010_000)
	_offline.call("handle_foreground")
	_check(bool(_game.call("is_paused")) and not bool(_offline.call("has_pending_report")), "sessão explicitamente pausada continua pausada e retorno curto não gera relatório")
	var reloaded_after_claim := offline_script.new() as Node
	reloaded_after_claim.set("persistence_test_path", OFFLINE_TEST_PATH)
	reloaded_after_claim.call("_load_state")
	_check(not reloaded_after_claim.call("has_pending_report") and (reloaded_after_claim.get("_state").get("processed_periods", []) as Array).size() == 1, "marcador de período resgatado persiste junto do consumo")
	reloaded_after_claim.free()
	shell.queue_free()
	await process_frame

func _test_blocked_team_change_and_clock() -> void:
	var checkpoint: Dictionary = _offline.call("_capture_checkpoint")
	var team: Array = checkpoint.get("team_ids", [])
	if not team.is_empty():
		checkpoint["team_ids"] = ["different_hero"]
		_check((_offline.call("_calculate_report", 3600, checkpoint, 2_000_100_000, 2_000_103_600) as Dictionary).is_empty(), "equipe alterada durante a ausência não recebe o rendimento da formação anterior")
	_offline.set("_state", _offline.call("_new_state"))
	_offline.set("simulation_unix_time", 2_000_200_000)
	_offline.set("simulation_ticks_msec", 5_000_000)
	_offline.call("handle_background")
	_offline.set("simulation_unix_time", 2_000_199_000)
	_offline.set("simulation_ticks_msec", 5_001_000)
	_offline.call("handle_foreground")
	_check(str(_offline.get("last_clock_anomaly")) == "clock_moved_backwards", "relógio retrocedido não concede período negativo")
	_check(not bool(_offline.call("has_pending_report")), "mudança de relógio não cria recompensa fictícia")

func _test_recovery_snapshot() -> void:
	var saver := preload("res://scripts/persistence/save_manager.gd").new()
	var recovery_path := "user://stage3_recovery_economy.cfg"
	saver.test_domain_files = PackedStringArray([recovery_path])
	if FileAccess.file_exists(recovery_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_path))
	saver.set("backup_directory", "user://stage3_backups_%d" % Time.get_ticks_msec())
	var first := ConfigFile.new()
	first.set_value("stage3", "generation", 1)
	_check(bool(saver.call("save_config_atomic", first, recovery_path)), "primeira geração de save é atômica")
	saver.set("_snapshot_dirty", true)
	_check(bool(saver.call("flush_backups")), "primeiro snapshot rotativo é válido")
	var second := ConfigFile.new()
	second.set_value("stage3", "generation", 2)
	_check(bool(saver.call("save_config_atomic", second, recovery_path)), "segunda geração de save é atômica")
	saver.set("_snapshot_dirty", true)
	_check(bool(saver.call("flush_backups")), "segundo snapshot rotativo é válido")
	var newest_slot := int(saver.get("_snapshot_generation")) % int(saver.get("snapshot_limit"))
	var snapshot_path: String = saver.call("_snapshot_path", newest_slot)
	var corrupt_backup := FileAccess.open(snapshot_path, FileAccess.WRITE)
	if corrupt_backup != null:
		corrupt_backup.store_string("corrupted backup")
		corrupt_backup.close()
	var corrupted_save := FileAccess.open(recovery_path, FileAccess.WRITE)
	if corrupted_save != null:
		corrupted_save.store_string("[broken\nthis is not a valid config entry\n")
		corrupted_save.close()
	var validation: Dictionary = saver.call("validate_all_domain_saves")
	_check(not bool(validation.get("ok", true)) and (validation.get("invalid_files", []) as Array).has(recovery_path), "validador identifica o arquivo corrompido")
	saver.call("_recover_from_snapshot_if_needed")
	var recovered := ConfigFile.new()
	var valid := recovered.load(recovery_path) == OK
	_check(valid and int(recovered.get_value("stage3", "generation", 0)) == 1, "save corrompido recupera a última geração íntegra preservando a cópia anterior")
	_check(bool(saver.get("last_recovery").get("recovered", false)), "gerenciador registra recuperação concluída")

	saver.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_path))

func _save_value(path: String, key: String, value: String) -> bool:
	var config := ConfigFile.new()
	config.set_value("test", key, value)
	return bool(root.get_node("SaveManager").call("save_config_atomic", config, path))

func _read_value(path: String, key: String) -> String:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return ""
	return str(config.get_value("test", key, ""))

func _check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		_failures += 1
		push_error(message)

func _finish() -> void:
	print("Idle progression/persistence: %d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
