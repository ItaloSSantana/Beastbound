extends SceneTree

const MainScene: PackedScene = preload("res://Main.tscn")
var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	await process_frame
	var shell := MainScene.instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	await process_frame
	var controller := shell.get_node_or_null("ScreenContainer/Heroes/HeroSelectionController")
	if controller == null:
		controller = shell.get_node_or_null("ScreenContainer/HeroSelectionController")
	_check(controller != null, "tela de heróis abre pela navegação persistente")
	if controller == null:
		_finish()
		return
	var roster := root.get_node("HeroRoster")
	var rewards := root.get_node("RewardManager")
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var battle_phase_before := StringName(manager.call("get_active_phase_id"))
	var battle_wave_before := int(manager.call("get_current_wave"))
	var selected_before: StringName = roster.call("get_selected_hero_id")
	_check(not roster.call("is_unlocked", &"luma"), "nova conta mantém Serenna bloqueada")
	controller.call("_select_hero_if_needed", &"luma")
	_check(controller.get("_viewed_hero_id") == &"luma", "herói bloqueado pode ser consultado localmente")
	_check(roster.call("get_selected_hero_id") == selected_before, "prévia bloqueada não altera herói ativo da conta")
	_check(not controller.get_node("../Conteudo/HeroScroll/ScrollContent/Atributos/Na_Equipe").visible, "ação de equipe fica indisponível para herói bloqueado")
	var profile := roster.call("get_profile", &"luma") as HeroProfile
	var points_before := profile.talent_ranks.duplicate(true)
	_check(rewards.call("grant_item", &"training_accessory", 1), "fixture adiciona equipamento temporário ao inventário isolado")
	_check(not rewards.call("equip_item", &"luma", &"training_accessory"), "herói bloqueado não pode receber equipamento")
	_check(profile.talent_ranks == points_before, "consulta não investe talentos")
	controller.call("_open_skills")
	await process_frame
	var skill_preview := shell.get_node_or_null("SkillTreePreview")
	_check(skill_preview != null, "árvore de habilidades abre para consulta")
	if skill_preview != null:
		_check(bool(skill_preview.get("read_only_preview")), "árvore de herói bloqueado é somente leitura")
		_check(skill_preview.get("preview_hero_id") == &"luma", "progressão apresenta habilidades do herói consultado")
		skill_preview.call("_select", "brutal")
		var detail_actions := skill_preview.get("_actions") as HBoxContainer
		for child in detail_actions.get_children():
			if child is Button:
				_check((child as Button).disabled, "ação de herói bloqueado fica desativada")
		skill_preview.call("_equip", 0)
		skill_preview.call("_invest")
		_check(profile.equipped_skills.is_empty(), "consulta não equipa habilidades")
		_check(profile.talent_ranks == points_before, "consulta de habilidades não altera talentos")
		skill_preview.queue_free()
		await process_frame
	controller.call("_select_hero_if_needed", &"fyra")
	_check(roster.call("get_selected_hero_id") == &"fyra", "seleção de herói disponível continua alterando a conta")
	_check(controller.get("_viewed_hero_id") == &"fyra", "seletor visual acompanha o herói disponível")
	var progression := root.get_node("MapProgression")
	for phase_id in [&"1-1", &"1-2", &"1-3"]:
		_check(progression.call("complete_phase", phase_id), "marco de recrutamento %s conclui" % String(phase_id))
	await process_frame
	await process_frame
	var milestone := shell.get_node("ProgressionEventOverlay")
	_check(milestone.call("is_modal_open"), "recrutamento apresenta modal especial")
	_check((roster.call("get_pending_recruits") as Array).is_empty(), "recrutamento só é consumido depois que o modal foi apresentado")
	_check(manager.call("is_paused") and manager.call("get_active_phase_id") == battle_phase_before and manager.call("get_current_wave") == battle_wave_before, "apresentação do recrutamento preserva o combate")
	_check(shell.call("navigation_blocked"), "modal de recrutamento bloqueia a navegação")
	var navigation := shell.get_node("GlobalNavigation")
	var inventory_tab := shell.get_node("GlobalTabBar/NavTab3") as Control
	var pointer := inventory_tab.get_global_rect().get_center()
	navigation.call("_handle_pointer", "regression", pointer, true)
	navigation.call("_handle_pointer", "regression", pointer, false)
	_check(shell.get("active_tab") == &"heroes", "clique na TabBar não troca tela durante o modal")
	milestone.call("_on_secondary_pressed")
	await process_frame
	_check(not shell.call("navigation_blocked"), "fechar o modal restaura navegação")
	# Complete the rest of Normal in prepared state. This exercises recruitment
	# queue ordering and the choice to continue farming in the current difficulty.
	for chapter_id in progression.call("get_chapter_ids"):
		var chapter: Variant = progression.call("get_chapter", int(chapter_id))
		for phase in chapter.phases:
			if not progression.call("is_phase_completed", &"normal", phase.phase_id):
				_check(progression.call("complete_phase", phase.phase_id, &"normal"), "Normal avança até %s" % String(phase.phase_id))
	await process_frame
	await process_frame
	for _index in range(4):
		if not milestone.call("is_modal_open"):
			break
		var current: Dictionary = milestone.get("_current")
		if current.get("kind") == &"difficulty":
			milestone.call("_on_secondary_pressed")
			break
		milestone.call("_on_primary_pressed")
		await process_frame
		await process_frame
	await process_frame
	_check(progression.call("is_difficulty_unlocked", &"hard"), "Normal conclui e libera Difícil")
	_check(shell.get("active_tab") == &"adventure", "continuar na dificuldade atual retorna à Aventura")
	_check(root.get_node("GameManager").call("get_active_difficulty_id") == &"normal", "escolha de farm preserva a dificuldade Normal")
	_check(root.get_node("GameManager").call("get_active_phase_id") == &"4-10", "escolha de farm reinicia a última fase concluída")
	milestone.call("_on_difficulty_unlocked", &"hard")
	await process_frame
	_check(milestone.call("is_modal_open") and milestone.get("_current").get("kind") == &"difficulty", "desbloqueio de dificuldade apresenta o modal correspondente")
	milestone.call("_on_primary_pressed")
	await process_frame
	_check(root.get_node("GameManager").call("get_active_difficulty_id") == &"hard", "botão principal inicia a nova dificuldade")
	_check(root.get_node("GameManager").call("get_active_phase_id") == &"1-1", "nova dificuldade inicia no próprio 1-1")
	milestone.call("_on_campaign_completed", &"extreme")
	await process_frame
	_check(milestone.call("is_modal_open") and milestone.get("_current").get("kind") == &"campaign", "conclusão Extremo apresenta o encerramento da campanha")
	milestone.call("_on_primary_pressed")
	await process_frame
	_check(shell.get("active_tab") == &"map", "encerramento especial direciona ao Mapa")
	shell.queue_free()
	await process_frame
	_finish()

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error(label)

func _finish() -> void:
	print("Campaign UI integration failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
