extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/boot/boot_screen.tscn") as PackedScene
	_check(packed != null, "boot scene loads")
	if packed == null:
		quit(1)
		return
	var boot := packed.instantiate() as Control
	root.add_child(boot)
	for _frame in range(180):
		await process_frame
		if boot.get("_loaded_scene") != null or bool(boot.get("_load_failed")):
			break
	var loaded: Variant = boot.get("_loaded_scene")
	_check(loaded is PackedScene, "main scene finishes threaded load")
	var start_button := boot.get_node_or_null("CenterContainer/PanelContainer/MarginContainer/VBoxContainer/StartButton") as Button
	if start_button == null:
		start_button = _find_button(boot, "CONTINUAR")
	_check(start_button != null and not start_button.disabled, "continue button is available after load")
	_check(not bool(boot.get("_load_failed")), "load does not enter retry state")
	print("Boot screen checks: %d failure(s)" % _failures)
	boot.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)

func _find_button(node: Node, text_value: String) -> Button:
	if node is Button and (node as Button).text == text_value:
		return node as Button
	for child in node.get_children():
		var found := _find_button(child, text_value)
		if found != null:
			return found
	return null

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: %s" % description)
	else:
		_failures += 1
		push_error("FAIL: %s" % description)
