extends SceneTree

const ConfigModal = preload("res://scripts/ui/auto_loot_config_modal.gd")
const RulesScript = preload("res://scripts/rewards/auto_loot_rules.gd")
const RouterScript = preload("res://scripts/rewards/auto_loot_router.gd")
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := "user://auto_loot_ui_test.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var modal := ConfigModal.new()
	modal.persistence_test_path = path
	root.add_child(modal)
	await process_frame
	await process_frame
	_check(modal.find_child("LootRulesScroll", true, false) is ScrollContainer, "rules configuration presents a scrollable panel")
	_check(modal.find_child("AllowAutomaticDisassembly", true, false) is CheckBox, "destructive action has a separate global safety toggle")
	modal.call("_add_rule")
	_check((modal.get("_rows") as Array).size() == 1, "player can add a rule in the UI")
	var row: Dictionary = (modal.get("_rows") as Array)[0]
	var destination: OptionButton = row["destination"]
	_select_option(destination, "disassembly")
	(row["allow_destructive"] as CheckBox).button_pressed = true
	(modal.get("_destructive_toggle") as CheckBox).button_pressed = true
	modal.call("_save")
	await process_frame
	var persisted: RefCounted = RulesScript.new(path)
	var rules: Array = persisted.call("get_rules")
	_check(rules.size() == 1 and rules[0]["destination"] == "disassembly" and rules[0]["allow_destructive"], "user rule and local destructive opt-in persist")
	var router: RefCounted = RouterScript.new(persisted)
	var decision: Dictionary = router.call("evaluate", {"id":"slime_jelly", "category":"materials"}, {"has_inventory_space":true, "has_reserve_space":true, "destruction_enabled":true})
	_check(decision.get("route") == "disassembly", "saved user configuration drives the pure loot router")
	if is_instance_valid(modal):
		modal.queue_free()
	await process_frame
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Auto loot config UI failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)

func _select_option(option: OptionButton, value: String) -> void:
	for index in option.item_count:
		if str(option.get_item_metadata(index)) == value:
			option.select(index)
			return

func _check(ok: bool, description: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", description])
	if not ok:
		_failures += 1
		push_error(description)
