extends SceneTree

const ManagerScript = preload("res://scripts/tutorial/tutorial_manager.gd")
const Catalog = preload("res://scripts/tutorial/tutorial_catalog.gd")
const GuideScript = preload("res://scripts/tutorial/tutorial_guide_overlay.gd")
const HelpPanelScript = preload("res://scripts/tutorial/context_help_panel.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_path := "user://tutorial_stage4_test.cfg"
	var absolute_save_path := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path): DirAccess.remove_absolute(absolute_save_path)
	var manager := ManagerScript.new() as Node
	manager.set("persistence_test_path", save_path)
	root.add_child(manager)
	await process_frame
	_check(not bool(manager.call("start_onboarding", false)), "conta existente não inicia tutorial automaticamente")
	_check(bool(manager.call("start_onboarding", true)), "jogador novo inicia tutorial")
	var presentations: Array = []
	manager.connect("step_presented", func(id: StringName, index: int, step: Dictionary, target: Control) -> void: presentations.append([id, index, step, target]))
	var anchor := Control.new()
	root.add_child(anchor)
	manager.call("notify_screen_ready", &"adventure", {&"screen_title": anchor})
	_check(presentations.size() == 1 and presentations[0][3] == anchor, "âncora semântica resolve um Control real")
	_check(not bool(manager.call("record_event", &"wrong_event")), "evento alheio não avança passo")
	_check(bool(manager.call("continue_current_step")), "passo configurado como tutorial pode avançar")
	_check(int(manager.call("current_step_index")) == 1, "índice é salvo após avanço")
	_check(bool(manager.call("request_help", &"affinity")), "tópico contextual existe")
	_check(not bool(manager.call("request_help", &"unknown")), "tópico inexistente é rejeitado")
	manager.queue_free()
	await process_frame
	var resumed := ManagerScript.new() as Node
	resumed.set("persistence_test_path", save_path)
	root.add_child(resumed)
	await process_frame
	_check(bool(resumed.call("has_active_tutorial")) and int(resumed.call("current_step_index")) == 1, "passo interrompido é retomado após reload")
	var second: Array = []
	resumed.connect("step_presented", func(id: StringName, index: int, step: Dictionary, target: Control) -> void: second.append([id, index, step, target]))
	resumed.call("notify_screen_ready", &"adventure", {&"combat_status": anchor})
	_check(second.size() == 1 and second[0][3] == anchor, "retomada localiza a âncora da tela atual")
	_check(bool(resumed.call("skip_tutorial")), "tutorial pode ser pulado")
	_check(bool(resumed.call("has_seen_onboarding")) and not bool(resumed.call("has_active_tutorial")), "pular é persistido e não gera recompensa")
	_check(not bool(resumed.call("start_onboarding", true)), "tutorial pulado não reinicia")
	var help_panel := HelpPanelScript.new() as Control
	root.add_child(help_panel)
	await process_frame
	_check(bool(help_panel.call("open_topic", &"affinity")) and help_panel.visible, "painel de ajuda abre conteúdo do catálogo")
	help_panel.call("close")
	_check(not help_panel.visible, "painel de ajuda fecha sem alterar estado do tutorial")
	var guide := GuideScript.new() as Control
	guide.call("setup", resumed, &"first_access", {"title": "Teste", "body": "Guia", "completion_event": &"tutorial_continue"}, anchor)
	root.add_child(guide)
	await process_frame
	_check(guide.is_visible_in_tree(), "overlay de tutorial carrega com âncora Control")
	guide.queue_free()
	help_panel.queue_free()
	resumed.queue_free()
	anchor.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path): DirAccess.remove_absolute(absolute_save_path)
	print("Tutorial manager checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition: print("PASS: %s" % description)
	else:
		failures += 1
		push_error("FAIL: %s" % description)
