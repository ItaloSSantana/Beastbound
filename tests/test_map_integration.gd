extends SceneTree

var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager") as Node
	var progression := root.get_node("MapProgression") as Node
	progression.call("reset_session")
	progression.call("complete_phase", &"1-1")
	progression.call("complete_phase", &"1-2")
	manager.call("set_paused", true)
	manager.call("start_phase", &"1-3", &"normal", true)
	manager.call("_start_new_battle", false)
	manager.call("set_paused", false)
	var manager_instance_id := manager.get_instance_id()
	var wave_manager := manager.call("get_wave_manager") as Node
	var wave_manager_instance_id := wave_manager.get_instance_id()
	var wave_at_open := int(manager.call("get_current_wave"))
	var phase_before := StringName(manager.call("get_active_phase_id"))
	var enemies_at_open: Array[StringName] = manager.call("get_enemy_ids")
	var rewards := root.get_node("RewardManager") as Node
	var processed_at_open := int(rewards.call("get_processed_enemy_count"))

	var adventure := await _switch_scene("res://Gameplay_Mobile_1080x1920.tscn")
	_check(adventure != null, "Aventura abre para iniciar o teste de integração")
	var map_button := adventure.get_node_or_null("Regiao/Painel_Regiao/Botao_Mapa") as TextureRect
	_check(map_button != null and map_button.is_visible_in_tree() and map_button.size.x > 0 and map_button.size.y > 0, "botão de Mapa está visível e tem área de interação")
	if map_button == null:
		_finish()
		return
	var micro := adventure.get_node("Microanimacoes_UI") as Node
	var button_point := map_button.get_global_rect().get_center()
	micro.call("_handle_pointer", "map_test", button_point, true)
	micro.call("_handle_pointer", "map_test", button_point, false)
	await process_frame
	await process_frame
	var map_scene := current_scene
	_check(map_scene != null and map_scene.scene_file_path == "res://scenes/map/Map.tscn", "botão da Aventura abre a cena de Mapa")
	if map_scene == null or map_scene.scene_file_path != "res://scenes/map/Map.tscn":
		_finish()
		return
	_check(root.get_node("GameManager").get_instance_id() == manager_instance_id, "navegação mantém uma única instância do GameManager")
	_check(manager.call("get_wave_manager").get_instance_id() == wave_manager_instance_id, "navegação não duplica o temporizador global")
	_check(manager.call("get_current_wave") == wave_at_open, "abrir Mapa preserva a onda")
	_check(manager.call("get_active_phase_id") == phase_before, "abrir Mapa preserva a fase ativa")
	_check(manager.call("get_enemy_ids") == enemies_at_open, "abrir Mapa preserva os inimigos")
	_check(rewards.call("get_processed_enemy_count") == processed_at_open, "abrir Mapa não concede recompensas novamente")
	_check(not manager.call("is_paused"), "abrir Mapa não pausa o combate")
	_check(await _wait_for_wave(wave_manager, wave_at_open + 1, 4.0), "combate continua avançando enquanto o Mapa está aberto")
	manager.call("set_paused", true)
	var wave_before := int(manager.call("get_current_wave"))
	var enemies_before: Array[StringName] = manager.call("get_enemy_ids")
	var processed_before := int(rewards.call("get_processed_enemy_count"))

	var controller := map_scene.get_node("MapController") as Node
	var rail := map_scene.get_node("Conteudo/Capitulos") as Control
	var chapter_cards: Array = controller.get("_chapter_cards")
	_check(chapter_cards.size() == 4, "os quatro capítulos permanecem na barra superior")
	_check(map_scene.find_child("CapitulosRolagem", true, false) == null, "barra superior não cria rolagem horizontal")
	var chapter_cards_fit := true
	for card_variant in chapter_cards:
		var card := card_variant as Control
		if not rail.get_global_rect().encloses(card.get_global_rect()):
			chapter_cards_fit = false
	_check(chapter_cards_fit, "os quatro cartões cabem dentro da barra")
	var current_phase_before := StringName(progression.call("get_current_phase_id"))
	var chapter_two := chapter_cards[1] as Control
	var chapter_two_point := chapter_two.get_global_rect().get_center()
	controller.call("_handle_pointer", "chapter_two_test", chapter_two_point, true)
	controller.call("_handle_pointer", "chapter_two_test", chapter_two_point, false)
	_check(controller.get("_locked_chapter_view"), "capítulo bloqueado abre seu painel de requisito")
	var chapter_requirement_label := map_scene.get_node("Conteudo/Painel_Fase/Progresso_em_andamento") as Label
	_check(chapter_requirement_label.text == "Conclua a fase 1-10.", "painel informa qual fase libera o capítulo")
	_check(progression.call("get_current_phase_id") == current_phase_before, "capítulo bloqueado não altera a progressão")
	_check(manager.call("get_active_phase_id") == phase_before, "capítulo bloqueado não altera o combate")
	var chapter_one := chapter_cards[0] as Control
	var chapter_one_point := chapter_one.get_global_rect().get_center()
	controller.call("_handle_pointer", "chapter_one_test", chapter_one_point, true)
	controller.call("_handle_pointer", "chapter_one_test", chapter_one_point, false)
	controller.call("_select_phase", 4)
	_check(not controller.get("_phase_button_enabled"), "fase bloqueada não habilita iniciar")
	_check(not manager.call("start_phase", &"1-4", &"normal", true), "GameManager rejeita fase bloqueada")

	controller.call("_select_phase", 3)
	var difficulty := map_scene.get_node("Conteudo/Painel_Fase/Dificuldade") as Control
	_check(not difficulty.call("is_menu_open"), "dropdown começa fechado")
	_check(difficulty.call("toggle_menu"), "dropdown abre para a fase disponível")
	_check(difficulty.call("is_menu_open"), "dropdown aberto fica visível")
	var trigger := difficulty.call("get_trigger_control") as Control
	var popup := difficulty.call("get_popup_control") as Control
	var trigger_rect := trigger.get_global_rect()
	var popup_rect: Rect2 = difficulty.call("get_popup_rect")
	var initial_safe: Rect2 = difficulty.call("get_safe_area_rect")
	var opens_up := initial_safe.end.y - trigger_rect.end.y < popup_rect.size.y + 8.0
	_check(bool(difficulty.call("is_opening_upward")) == opens_up, "dropdown escolhe direção conforme espaço disponível")
	_check(popup_rect.end.y <= trigger_rect.position.y if opens_up else popup_rect.position.y >= trigger_rect.end.y, "menu fica do lado disponível do botão")
	_check(absf(popup_rect.end.x - trigger_rect.end.x) < 1.0, "menu mantém a borda direita alinhada ao botão")
	_check(popup.size.x < 0.7 * (map_scene.get_node("Conteudo/Painel_Fase") as Control).size.x, "menu ocupa só a largura necessária às opções")
	_check(popup.get_parent() is CanvasLayer and popup.get_parent().get_parent() == map_scene, "menu flutua em uma camada fora do painel")
	var normal_rect: Rect2 = difficulty.call("get_option_rect", 0)
	var hard_rect: Rect2 = difficulty.call("get_option_rect", 1)
	controller.call("_handle_pointer", "locked_hard_test", hard_rect.get_center(), true)
	controller.call("_handle_pointer", "locked_hard_test", hard_rect.get_center(), false)
	_check(difficulty.call("is_menu_open"), "opção bloqueada mantém o dropdown aberto")
	_check(difficulty.call("get_selected_difficulty") == &"normal", "opção bloqueada preserva a seleção atual")
	var normal_center := normal_rect.get_center()
	controller.call("_handle_pointer", "normal_test", normal_center, true)
	controller.call("_handle_pointer", "normal_test", normal_center, false)
	_check(difficulty.call("get_selected_difficulty") == &"normal", "selecionar NORMAL preserva a dificuldade escolhida")
	_check(not difficulty.call("is_menu_open"), "selecionar uma dificuldade disponível fecha o menu")
	difficulty.call("toggle_menu")
	controller.call("_handle_pointer", "outside_menu_test", Vector2(1070.0, 1000.0), true)
	_check(not difficulty.call("is_menu_open"), "clicar fora do menu o fecha")
	var original_difficulty_position: Vector2 = difficulty.position
	difficulty.position.y += 500.0
	difficulty.call("toggle_menu")
	trigger_rect = trigger.get_global_rect()
	popup_rect = difficulty.call("get_popup_rect")
	var safe_rect: Rect2 = difficulty.call("get_safe_area_rect")
	var panel_rect := (map_scene.get_node("Conteudo/Painel_Fase") as Control).get_global_rect()
	_check(difficulty.call("is_opening_upward"), "dropdown abre para cima quando falta espaço abaixo")
	_check(popup_rect.end.y <= trigger_rect.position.y, "menu para acima do botão ao abrir para cima")
	_check(popup_rect.position.y >= safe_rect.position.y and popup_rect.end.y <= safe_rect.end.y, "menu respeita os limites da Safe Area")
	_check(popup_rect.position.y < panel_rect.end.y and popup_rect.end.y > panel_rect.end.y, "menu ultrapassa os limites do painel sem recorte")
	difficulty.call("close_menu")
	difficulty.position = original_difficulty_position
	# The selector only exposes a real unlock: complete Normal through its final
	# phase instead of directly toggling the difficulty flag in a UI fixture.
	for chapter_id in progression.call("get_chapter_ids"):
		var chapter: Variant = progression.call("get_chapter", int(chapter_id))
		for phase in chapter.phases:
			if not progression.call("is_phase_completed", &"normal", phase.phase_id):
				progression.call("complete_phase", phase.phase_id, &"normal")
	_check(progression.call("is_difficulty_unlocked", &"hard"), "concluir campanha Normal libera Difícil")
	difficulty.call("toggle_menu")
	hard_rect = difficulty.call("get_option_rect", 1)
	controller.call("_handle_pointer", "available_hard_test", hard_rect.get_center(), true)
	controller.call("_handle_pointer", "available_hard_test", hard_rect.get_center(), false)
	_check(difficulty.call("get_selected_difficulty") == &"hard", "selecionar DIFÍCIL disponível atualiza o botão")
	_check(not difficulty.call("is_menu_open"), "selecionar DIFÍCIL fecha o menu")
	_check(progression.call("get_current_phase_id_for", &"hard") == &"1-1", "Difícil libera campanha independente em 1-1")
	# Continue the remaining map/combat regression from a deterministic Normal
	# cursor so this test does not need to alter its subsequent phase assertions.
	progression.call("reset_session")
	progression.call("complete_phase", &"1-1", &"normal")
	progression.call("complete_phase", &"1-2", &"normal")
	difficulty.call("set_phase_id", &"1-3")

	var old_content_y := (map_scene.get_node("Conteudo") as Control).position.y
	map_scene.call("apply_safe_area_insets", 24.0, 20.0)
	_check((map_scene.get_node("Conteudo") as Control).position.y == old_content_y + 24.0, "conteúdo respeita a Safe Area")
	var navigation := map_scene.get_node("Navegacao_Telas") as Node
	navigation.call("activate_tab", &"adventure")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://Gameplay_Mobile_1080x1920.tscn", "navegação inferior retorna à Aventura")
	_check(root.get_node("GameManager").get_instance_id() == manager_instance_id, "retornar não cria outro GameManager")
	_check(manager.call("get_current_wave") == wave_before, "retornar ao combate preserva a onda")
	_check(manager.call("get_active_phase_id") == phase_before, "retornar preserva a fase ativa")
	_check(rewards.call("get_processed_enemy_count") == processed_before, "retornar não duplica recompensas")
	var map_button_again := current_scene.get_node_or_null("Regiao/Painel_Regiao/Botao_Mapa") as TextureRect
	if map_button_again == null:
		_check(false, "botão de Mapa após retorno")
		_finish()
		return
	var micro_again := current_scene.get_node("Microanimacoes_UI") as Node
	var point_again := map_button_again.get_global_rect().get_center()
	micro_again.call("_handle_pointer", "map_test_again", point_again, true)
	micro_again.call("_handle_pointer", "map_test_again", point_again, false)
	await process_frame
	await process_frame
	var replace_map := current_scene
	if replace_map == null or replace_map.scene_file_path != "res://scenes/map/Map.tscn":
		_check(false, "Mapa reabre após retorno")
		_finish()
		return
	var replace_controller := replace_map.get_node("MapController") as Node
	replace_controller.call("_select_phase", 1)
	_check(not manager.call("start_phase", &"1-1", &"normal"), "troca de fase ativa exige confirmação explícita")
	replace_controller.call("_request_start_phase")
	var confirmation := replace_controller.get("_confirmation") as ConfirmationDialog
	_check(confirmation.visible, "substituição abre diálogo de confirmação")
	_check(manager.call("get_active_phase_id") == phase_before, "abrir confirmação preserva a fase atual")
	_check(manager.call("get_current_wave") == wave_before, "abrir confirmação preserva a onda atual")
	replace_controller.call("_confirm_start_phase")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://Gameplay_Mobile_1080x1920.tscn", "confirmar fase retorna à Aventura")
	_check(manager.call("get_active_phase_id") == &"1-1", "confirmar substituição inicia a fase escolhida")
	_check(manager.call("get_current_wave") == 0, "fase substituída começa na onda um")
	_check(manager.call("is_battle_active"), "nova fase mantém um único combate ativo")
	_check(rewards.call("get_processed_enemy_count") == processed_before, "trocar de fase não duplica recompensas")
	manager.call("set_paused", false)
	for phase_number in range(3, 10):
		var phase_id := StringName("1-%d" % phase_number)
		_check(progression.call("complete_phase", phase_id), "progressão avança depois de concluir %s" % String(phase_id))
	_check(progression.call("get_current_phase_id") == &"1-10", "fase 10 passa a ser a fase atual do capítulo")
	manager.call("set_repeat_enabled", false)
	_check(manager.call("start_phase", &"1-10", &"normal", true), "a batalha da fase 10 pode começar")
	_check(await _wait_for_wave(wave_manager, 1, 4.0), "combate da fase 10 inicia a primeira onda")
	var final_wave := int(manager.call("get_total_waves"))
	_check(final_wave == 1, "fase final tem somente uma onda")
	var boss_enemies: Array = manager.call("get_enemies")
	_check(boss_enemies.size() == 1 and boss_enemies[0].species_id == &"emerald_guardian", "primeira onda contém apenas o chefe")
	wave_manager.set("current_wave", final_wave)
	rewards.call("begin_wave", final_wave, manager.call("get_active_team_ids"))
	for enemy in manager.call("get_enemies"):
		enemy.current_hp = 0
	manager.call("_begin_victory_exit")
	var chest_deadline := Time.get_ticks_msec() + 4000
	while not (rewards.call("get_chests") as Dictionary).has("final") and Time.get_ticks_msec() < chest_deadline:
		await process_frame
	_check(manager.call("resolve_final_chest", false), "baú final pode ser ignorado")
	_check(manager.call("is_battle_active"), "vitória na última onda mantém combate ativo")
	_check(manager.call("get_active_phase_id") == &"2-1", "vitória inicia automaticamente o capítulo seguinte")
	_check(progression.call("get_phase_state", &"1-10") == &"completed", "vitória registra a fase 10 como concluída")
	_check(progression.call("is_chapter_unlocked", 2), "vitória na fase 10 libera o capítulo seguinte")
	_check(progression.call("get_current_phase_id") == &"2-1", "vitória na fase 10 seleciona a primeira fase do capítulo seguinte")
	_finish()

func _wait_for_wave(wave_manager: Node, wave_number: int, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if int(wave_manager.get("current_wave")) >= wave_number:
			return true
		await process_frame
	return int(wave_manager.get("current_wave")) >= wave_number
func _tap(target: Control) -> void:
	var point := target.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = point
	Input.parse_input_event(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = point
	Input.parse_input_event(release)

func _switch_scene(path: String) -> Node:
	if current_scene != null and is_instance_valid(current_scene):
		var previous := current_scene
		root.remove_child(previous)
		previous.queue_free()
		current_scene = null
	await process_frame
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var instance := packed.instantiate()
	root.add_child(instance)
	current_scene = instance
	await process_frame
	return instance

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo integração do mapa: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)

