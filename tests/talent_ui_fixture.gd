extends RefCounted
## Test fixture for the live, level-based talent UI. Tests run with isolated saves.

static func open(tree: SceneTree) -> Control:
	preload("res://tests/navigation_fixture.gd").prepare(tree)
	tree.root.get_node("GameManager").call("set_paused", true)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	tree.root.add_child(shell)
	tree.current_scene = shell
	await tree.process_frame
	await tree.process_frame
	shell.call("navigate", &"heroes")
	await tree.process_frame
	await tree.process_frame
	return await reopen(tree)

static func reopen(tree: SceneTree) -> Control:
	var shell := tree.current_scene
	var screen: Node = shell.get("screen")
	var controller := screen.get_node("HeroSelectionController")
	controller.call("_open_skills")
	await tree.process_frame
	await tree.process_frame
	return shell.get_node_or_null("SkillTreePreview") as Control

static func select(preview: Control, id: String) -> bool:
	var rows := preview.get("_rows") as VBoxContainer
	var title := str(preview.call("_name_for", id))
	for node in rows.find_children("*", "Button", true, false):
		var button := node as Button
		if button.tooltip_text == title and not button.disabled:
			button.pressed.emit()
			return str(preview.get("_selected")) == id
	return false

static func press(parent: Node, title: String) -> bool:
	for node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == title and not button.disabled:
			button.pressed.emit()
			return true
	return false
