extends SceneTree

var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var progression := root.get_node("MapProgression") as Node
	var manager := root.get_node("GameManager") as Node
	var wave_manager := manager.call("get_wave_manager") as Node
	progression.call("reset_session")

	var chapter_ids: Array[int] = progression.call("get_chapter_ids")
	_check(chapter_ids.size() == 4, "catálogo fornece quatro capítulos")
	_check(progression.call("is_chapter_unlocked", 1), "capítulo 1 começa disponível")
	for chapter_id in chapter_ids:
		var chapter: Variant = progression.call("get_chapter", chapter_id)
		_check(chapter.phases.size() == 10, "capítulo %d tem dez fases" % chapter_id)
		for phase_number in range(1, 11):
			var phase: Variant = chapter.get_phase(phase_number)
			_check(phase.phase_id == StringName("%d-%d" % [chapter_id, phase_number]), "fase usa identificador numérico")
			_check(phase.wave_count >= 10 and phase.wave_count <= 20, "fase %s tem entre dez e vinte ondas" % String(phase.phase_id))
			_check(phase.is_boss == (phase_number == 10), "fase 10 é o marcador de chefe")
	for chapter_id in [2, 3, 4]:
		_check(not progression.call("is_chapter_unlocked", chapter_id), "capítulo %d começa bloqueado" % chapter_id)

	_check(progression.call("get_phase_state", &"1-1") == &"completed", "1-1 começa concluída")
	_check(progression.call("get_phase_state", &"1-2") == &"completed", "1-2 começa concluída")
	_check(progression.call("get_current_phase_id") == &"1-3", "1-3 começa como fase atual")
	_check(progression.call("get_chapter_requirement", 2) == "Conclua a fase 1-10.", "capítulo bloqueado informa o requisito da fase 10 anterior")
	_check(progression.call("can_start_phase", &"1-1"), "fase concluída pode ser revisitada")
	_check(progression.call("can_start_phase", &"1-3"), "fase atual pode ser iniciada")
	_check(not progression.call("can_start_phase", &"1-4"), "fase bloqueada não pode ser iniciada")

	_check(progression.call("is_difficulty_unlocked", &"normal"), "Normal começa disponível")
	_check(progression.call("get_selected_difficulty", &"1-3") == &"normal", "Normal é a dificuldade padrão")
	_check(not progression.call("is_difficulty_unlocked", &"hard"), "Difícil começa bloqueada")
	_check(not progression.call("is_difficulty_unlocked", &"extreme"), "Extremo começa bloqueada")
	_check(not progression.call("select_difficulty", &"1-3", &"hard"), "dificuldade bloqueada não pode ser selecionada")

	wave_manager.call("configure", 9)
	_check(manager.call("get_total_waves") == 10, "total mínimo de ondas é dez")
	wave_manager.call("configure", 22)
	_check(manager.call("get_total_waves") == 20, "total máximo de ondas é vinte")
	wave_manager.call("configure", 15)
	_check(manager.call("get_total_waves") == 15, "onda total da fase segue os dados da fase")

	_check(progression.call("complete_phase", &"1-3"), "conclusão da fase atual é registrada")
	_check(progression.call("get_phase_state", &"1-3") == &"completed", "fase concluída muda de estado")
	_check(progression.call("get_current_phase_id") == &"1-4", "conclusão libera a fase seguinte")
	_check(not progression.call("can_start_phase", &"2-1"), "capítulo bloqueado mantém suas fases inacessíveis")
	_check(progression.call("unlock_chapter", 2), "capítulo pode ser liberado por regra futura")
	_check(progression.call("get_current_phase_id") == &"1-4", "desbloquear capítulo não altera a fase atual")
	progression.call("reset_session")
	for phase_number in range(3, 11):
		var phase_id := StringName("1-%d" % phase_number)
		_check(progression.call("get_current_phase_id") == phase_id, "fase %s passa a ser a atual em sequência" % String(phase_id))
		_check(progression.call("complete_phase", phase_id), "fase %s pode ser concluída" % String(phase_id))
	_check(progression.call("get_chapter_state", 1) == &"completed", "concluir 1-10 marca o capítulo 1 concluído")
	_check(progression.call("is_chapter_unlocked", 2), "concluir fase 10 libera o capítulo seguinte")
	_check(progression.call("get_current_phase_id") == &"2-1", "o capítulo seguinte começa na fase 1")
	_check(progression.call("can_start_phase", &"2-1"), "a primeira fase do capítulo liberado pode ser iniciada")
	_check(not progression.call("is_chapter_unlocked", 3), "liberar um capítulo não pula a sequência")
	progression.call("reset_session")
	_finish()

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo progressão do mapa: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)

