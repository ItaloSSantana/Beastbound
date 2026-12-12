extends SceneTree

const ProgressionScript = preload("res://scripts/map/map_progression.gd")

var _failures := 0
var _test_save := ""
var _legacy_save := ""
var _unlock_events: Array[StringName] = []
var _phase_events: Array[Array] = []
var _campaign_events: Array[StringName] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	_test_save = "user://difficulty_progression_%d.cfg" % Time.get_ticks_usec()
	_legacy_save = "user://difficulty_progression_legacy_%d.cfg" % Time.get_ticks_usec()
	var progression := root.get_node("MapProgression") as Node
	progression.set("persistence_test_path", _test_save)
	progression.call("reset_session")
	progression.phase_completed.connect(_on_phase_completed)
	progression.difficulty_unlocked.connect(_on_difficulty_unlocked)
	progression.campaign_completed.connect(_on_campaign_completed)

	_check(progression.call("get_difficulty_ids") == [&"normal", &"hard", &"extreme"], "catálogo lista as três dificuldades em ordem")
	_check(progression.call("get_active_difficulty") == &"normal", "Normal começa selecionado")
	_check(progression.call("get_current_phase_id") == &"1-1", "campanha começa em 1-1")
	_check(progression.call("is_difficulty_unlocked", &"normal"), "Normal começa disponível")
	_check(not progression.call("is_difficulty_unlocked", &"hard"), "Difícil começa bloqueado")
	_check(not progression.call("set_active_difficulty", &"hard"), "não permite selecionar Difícil bloqueado")
	_check(not progression.call("complete_phase", &"1-2"), "não permite pular a fase atual")
	_check(not progression.call("is_phase_completed", &"hard", &"1-1"), "limpeza Normal não conclui fase em Difícil")

	var chapter_ids: Array[int] = progression.call("get_chapter_ids")
	for chapter_id in chapter_ids:
		var chapter: Variant = progression.call("get_chapter", chapter_id)
		for phase in chapter.phases:
			var phase_id: StringName = phase.phase_id
			_check(progression.call("get_current_phase_id") == phase_id, "Normal avança sequencialmente para %s" % String(phase_id))
			var previously_completed: bool = progression.call("is_phase_completed", &"normal", phase_id)
			_check(progression.call("complete_phase", phase_id), "conclusão Normal é aceita para %s" % String(phase_id))
			_check(not previously_completed and progression.call("is_phase_completed", &"normal", phase_id), "conclusão Normal é gravada independentemente")
	_check(progression.call("is_difficulty_unlocked", &"hard"), "concluir Normal libera Difícil")
	_check(not progression.call("is_difficulty_unlocked", &"extreme"), "concluir Normal não libera Extremo")
	_check(progression.call("get_current_phase_id_for", &"normal") == &"", "campanha Normal concluída não tem próxima fase")
	_check(progression.call("get_last_completed_phase_id", &"normal") == &"4-10", "última fase concluída permite repetir a dificuldade encerrada")
	_check(progression.call("get_current_phase_id_for", &"hard") == &"1-1", "campanha Difícil inicia independentemente em 1-1")
	_check(progression.call("get_difficulty_summary", &"normal").get("completed_phases") == progression.call("get_total_phase_count"), "resumo informa a campanha Normal completa")
	_check(progression.call("get_difficulty_summary", &"hard").get("completed_phases") == 0, "resumo mantém Difícil sem progresso herdado")
	_check(_unlock_events.count(&"hard") == 1, "sinal de desbloqueio de Difícil ocorre uma vez")
	_check(progression.call("get_pending_milestones") == [{"kind": &"difficulty", "difficulty_id": &"hard"}], "evento de desbloqueio aguarda apresentação persistente")
	_check(_phase_events.size() == progression.call("get_total_phase_count"), "cada primeira conclusão emite um evento de fase")

	_check(progression.call("set_active_difficulty", &"hard"), "jogador pode escolher Difícil após liberar")
	_check(progression.call("get_current_phase_id") == &"1-1", "selecionar Difícil usa seu progresso independente")
	_check(progression.call("complete_phase", &"1-1"), "primeira fase de Difícil conclui")
	_check(progression.call("is_phase_completed", &"hard", &"1-1"), "fase Difícil fica registrada separadamente")
	_check(progression.call("is_phase_completed", &"normal", &"1-1"), "registro Normal permanece após jogar Difícil")
	_check(progression.call("get_current_phase_id") == &"1-2", "Difícil avança ao próximo nível após limpar a fase atual")
	_check(progression.call("complete_phase", &"1-1"), "fase concluída anteriormente continua repetível")
	_check(progression.call("get_current_phase_id") == &"1-2", "repetir fase não avança nem reinicia o cursor")
	_check(not progression.call("is_first_clear_reward_claimed", &"hard", &"1-1"), "fase nova ainda não resgatou recompensa inédita")
	_check(progression.call("mark_first_clear_reward_claimed", &"hard", &"1-1"), "marca recompensa inédita por dificuldade e fase")
	_check(not progression.call("mark_first_clear_reward_claimed", &"hard", &"1-1"), "recompensa inédita não pode ser marcada duas vezes")
	_check(not progression.call("is_first_clear_reward_claimed", &"normal", &"1-1"), "resgate da fase Difícil não afeta Normal")

	for chapter_id in chapter_ids:
		var chapter: Variant = progression.call("get_chapter", chapter_id)
		for phase in chapter.phases:
			var phase_id: StringName = phase.phase_id
			if not progression.call("is_phase_completed", &"hard", phase_id):
				_check(progression.call("get_current_phase_id") == phase_id, "Difícil avança sequencialmente para %s" % String(phase_id))
				_check(progression.call("complete_phase", phase_id), "conclusão Difícil é aceita para %s" % String(phase_id))
	_check(progression.call("is_difficulty_unlocked", &"extreme"), "concluir Difícil libera Extremo")
	_check(progression.call("set_active_difficulty", &"extreme"), "jogador pode escolher Extremo após liberar")
	_check(progression.call("get_current_phase_id") == &"1-1", "Extremo inicia independentemente em 1-1")
	for chapter_id in chapter_ids:
		var chapter: Variant = progression.call("get_chapter", chapter_id)
		for phase in chapter.phases:
			var phase_id: StringName = phase.phase_id
			_check(progression.call("get_current_phase_id") == phase_id, "Extremo avança sequencialmente para %s" % String(phase_id))
			_check(progression.call("complete_phase", phase_id), "conclusão Extremo é aceita para %s" % String(phase_id))
	_check(progression.call("get_difficulty_summary", &"extreme").get("campaign_completed"), "última fase encerra a campanha Extremo")
	_check(_campaign_events == [&"extreme"], "o evento de campanha concluída ocorre somente após o último nível de dificuldade")
	_check(not progression.call("is_difficulty_unlocked", &"invalid"), "dificuldades fora do catálogo não são desbloqueadas")
	_check(progression.call("is_first_clear_reward_claimed", &"hard", &"1-1"), "resgate da fase Difícil permanece marcado")

	var restored := ProgressionScript.new()
	restored.set("persistence_test_path", _test_save)
	restored.call("reset_session")
	restored.call("_load_progress")
	_check(restored.call("get_active_difficulty") == &"extreme", "dificuldade selecionada persiste no save")
	_check(restored.call("is_phase_completed", &"normal", &"1-1"), "progresso Normal persiste")
	_check(restored.call("is_phase_completed", &"hard", &"1-1"), "progresso Difícil persiste")
	_check(restored.call("is_phase_completed", &"extreme", &"4-10"), "progresso Extremo persiste")
	_check(restored.call("is_first_clear_reward_claimed", &"hard", &"1-1"), "resgate de primeira conclusão persiste")
	_check(restored.call("is_difficulty_unlocked", &"hard") and restored.call("is_difficulty_unlocked", &"extreme"), "desbloqueios persistem")
	var pending: Array = restored.call("get_pending_milestones")
	_check(pending.has({"kind": &"difficulty", "difficulty_id": &"hard"}), "modal de dificuldade pendente sobrevive a reinicialização")
	_check(pending.has({"kind": &"campaign", "difficulty_id": &"extreme"}), "conclusão pendente da campanha sobrevive a reinicialização")
	_check(restored.call("consume_pending_milestone", &"difficulty", &"hard"), "marco apresentado pode ser consumido")
	_check(not restored.call("consume_pending_milestone", &"difficulty", &"hard"), "marco consumido não é apresentado novamente")
	var restored_again := ProgressionScript.new()
	restored_again.set("persistence_test_path", _test_save)
	restored_again.call("reset_session")
	restored_again.call("_load_progress")
	_check(not (restored_again.call("get_pending_milestones") as Array).has({"kind": &"difficulty", "difficulty_id": &"hard"}), "marco consumido permanece ausente após reinicialização")
	_check((restored_again.call("get_pending_milestones") as Array).has({"kind": &"campaign", "difficulty_id": &"extreme"}), "marco da campanha ainda aguarda apresentação")
	restored.free()
	restored_again.free()

	_test_legacy_migration()
	_remove_test_file(_test_save)
	_remove_test_file(_legacy_save)
	progression.set("persistence_test_path", "")
	progression.call("reset_session")
	_finish()

func _test_legacy_migration() -> void:
	var config := ConfigFile.new()
	config.set_value("campaign", "version", 1)
	config.set_value("campaign", "current", "1-2")
	config.set_value("campaign", "completed", ["1-1"])
	config.set_value("campaign", "chapters", [1])
	config.set_value("campaign", "difficulties", [&"normal", &"hard", &"extreme"])
	config.set_value("campaign", "selection", {"1-1": &"extreme"})
	_check(config.save(_legacy_save) == OK, "cria save legado isolado para migração")
	var migrated := ProgressionScript.new()
	migrated.set("persistence_test_path", _legacy_save)
	migrated.call("reset_session")
	migrated.call("_load_progress")
	_check(migrated.call("is_phase_completed", &"normal", &"1-1"), "progresso v1 é migrado para Normal")
	_check(not migrated.call("is_phase_completed", &"hard", &"1-1"), "migração não inventa fase concluída em Difícil")
	_check(not migrated.call("is_phase_completed", &"extreme", &"1-1"), "migração não inventa fase concluída em Extremo")
	_check(not migrated.call("is_difficulty_unlocked", &"hard"), "flags antigas não liberam dificuldade sem campanha concluída")
	_check(migrated.call("get_active_difficulty") == &"normal", "migração seleciona Normal sem alterar o progresso antigo")
	var migrated_config := ConfigFile.new()
	_check(migrated_config.load(_legacy_save) == OK and migrated_config.get_value("campaign", "version", 0) == 3, "migração é gravada no formato v3")
	migrated.free()

func _remove_test_file(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(absolute)

func _on_phase_completed(difficulty_id: StringName, phase_id: StringName, first_clear: bool, chapter_complete: bool, difficulty_complete: bool) -> void:
	_phase_events.append([difficulty_id, phase_id, first_clear, chapter_complete, difficulty_complete])

func _on_difficulty_unlocked(difficulty_id: StringName) -> void:
	_unlock_events.append(difficulty_id)

func _on_campaign_completed(difficulty_id: StringName) -> void:
	_campaign_events.append(difficulty_id)

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo progressão por dificuldade: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
