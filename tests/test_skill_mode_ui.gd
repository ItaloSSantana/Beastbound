extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	var controller := shell.get("screen").get_node("HeroSelectionController") as Node
	controller.call("_open_skills")
	await process_frame
	await process_frame
	var actions := shell.get_node("SkillTreePreview/Interactions")
	actions.call("select_node", "brutal")
	await process_frame
	await process_frame
	actions.call("toggle_active_skill")
	var button := actions.get("mode_button") as Button
	var profile := root.get_node("HeroRoster").call("get_profile", &"tigran") as HeroProfile
	if button == null or not button.visible:
		_fail("controle de modo ausente")
		return
	button.pressed.emit()
	if bool(profile.skill_modes.get(&"brutal", true)) or button.text != "MANUAL":
		_fail("modo manual")
		return
	button.pressed.emit()
	if not bool(profile.skill_modes.get(&"brutal", false)):
		_fail("modo automático")
		return
	print("PASS: alternância de modo na árvore")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
