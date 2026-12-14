extends SceneTree

const Catalog = preload("res://scripts/progression/permanent_goal_catalog.gd")
const Manager = preload("res://scripts/progression/permanent_progress_manager.gd")
const SAVE_PATH := "user://test_permanent_progress.cfg"
var _checks := 0
var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	Catalog.reload()
	var achievements := Catalog.get_definitions("achievement")
	var objectives := Catalog.get_definitions("objective")
	_check(achievements.size() == 15 and objectives.size() == 3, "catálogo carrega conquistas e objetivos separadamente")
	var ids := {}
	for definition in achievements + objectives:
		ids[definition.goal_id] = true
		_check(definition.goal_id != &"" and not definition.milestones.is_empty(), "definição permanente tem ID estável e marcos")
		_check(definition.rewards.is_empty(), "recompensas não aprovadas permanecem vazias")
	_check(ids.size() == achievements.size() + objectives.size(), "IDs do catálogo são únicos")
	var manager := Manager.new()
	manager.persistence_test_path = SAVE_PATH
	root.add_child(manager)
	await process_frame
	var secret_before: Dictionary = manager.call("get_entry", &"secret_status_scholar")
	_check(secret_before.get("title") == "???" and secret_before.get("requirements", {}).is_empty(), "consulta individual também oculta a definição secreta")
	var public_secret: Dictionary = {}
	for entry in manager.call("get_entries", "achievement", &"combat"):
		if entry.get("goal_id") == &"secret_status_scholar":
			public_secret = entry
	_check(public_secret.get("title") == "???" and public_secret.get("requirements", {}).is_empty(), "catálogo público oculta detalhes da conquista secreta")
	var first: Dictionary = manager.call("record_event", "phase:1-1", {"phases_won": 10})
	_check(bool(first.get("ok", false)) and first.get("completed", []).size() == 2, "evento real conclui marcos progressivos atingidos")
	var duplicate: Dictionary = manager.call("record_event", "phase:1-1", {"phases_won": 10})
	_check(bool(duplicate.get("duplicate", false)) and int(manager.call("get_overview").get("metrics", {}).get(&"phases_won", 0)) == 10, "repetição de evento não duplica progresso")
	var campaign: Dictionary = manager.call("get_entry", &"campaign_victories")
	_check(int(campaign.get("milestone", -2)) == 1 and int(campaign.get("progress", {}).get("phases_won", 0)) == 10, "nível e progresso do próximo marco são claros")
	_check(not manager.call("record_event", "", {"phases_won": 1}).get("ok", false), "ID vazio é rejeitado")
	_check(not manager.call("record_event", "bad:negative", {"phases_won": -1}).get("ok", false), "delta negativo é rejeitado")
	manager.call("record_event", "phase:remaining", {"phases_won": 30})
	campaign = manager.call("get_entry", &"campaign_victories")
	_check(bool(campaign.get("complete", false)) and int(campaign.get("milestone", -1)) == 2, "conquista marca conclusão permanente no último nível")
	manager.call("record_event", "effects:1", {"effects_applied": 100})
	public_secret = {}
	for entry in manager.call("get_entries", "achievement", &"combat"):
		if entry.get("goal_id") == &"secret_status_scholar":
			public_secret = entry
	_check(public_secret.get("title") == "???", "conquista secreta continua oculta antes da conclusão")
	manager.call("record_event", "effects:2", {"effects_applied": 400})
	public_secret = {}
	for entry in manager.call("get_entries", "achievement", &"combat"):
		if entry.get("goal_id") == &"secret_status_scholar":
			public_secret = entry
	_check(public_secret.get("title") == "Conhecedor de efeitos" and bool(public_secret.get("complete", false)), "conquista secreta aparece ao completar seus níveis")
	var objective_before: Dictionary = manager.call("get_entry", &"bestiary_collection")
	_check(int(objective_before.get("progress", {}).get("bestiary_entries_discovered", 0)) == 0, "objetivo permanente não herda nem duplica progresso de missões")
	manager.call("record_event", "bestiary:3", {"bestiary_entries_discovered": 3})
	var objective_after: Dictionary = manager.call("get_entry", &"bestiary_collection")
	_check(int(objective_after.get("milestone", -1)) == 0, "objetivo de coleção acompanha evento explicitamente integrado")
	var persisted_metrics: Dictionary = manager.call("get_overview").get("metrics", {})
	var reload_manager := Manager.new()
	reload_manager.persistence_test_path = SAVE_PATH
	root.add_child(reload_manager)
	await process_frame
	var reloaded: Dictionary = reload_manager.call("get_overview")
	_check(reloaded.get("metrics", {}) == persisted_metrics, "métricas e recibos sobrevivem a recarga")
	_check(bool(reload_manager.call("get_entry", &"campaign_victories").get("complete", false)), "marcos concluídos permanecem após recarga")
	_check(int(reload_manager.call("get_entry", &"bestiary_collection").get("milestone", -1)) == 0, "objetivo permanente persiste após recarga")
	manager.queue_free()
	reload_manager.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("Permanent goals: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _check(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: " + label)
