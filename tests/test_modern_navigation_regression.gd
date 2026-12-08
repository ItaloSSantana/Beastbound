extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _run() -> void:
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	for cycle in range(3):
		for route in [&"heroes", &"equipment", &"adventure", &"map", &"adventure"]:
			shell.call("navigate", route)
			await process_frame
			var container := shell.get_node("ScreenContainer")
			_check(container.get_child_count() == 1, "Expected one screen: %s" % route)
			_check(shell.get("active_tab") == route, "Incorrect active route: %s" % route)
			_check(shell.get_node("GlobalHeader").visible == (route != &"map"), "Incorrect header visibility")
			_check(shell.get_node("GlobalTabBar").visible, "Global navigation hidden")
			if route == &"heroes" and container.get_child_count() == 1:
				var screen := container.get_child(0)
				_check(screen.has_node("Conteudo/HeroScroll/ScrollContent/Atributos/Na_Equipe"), "Heroes layout incomplete")
				var controller: Node
				for child in screen.get_children():
					if child.get_script() != null and child.get_script().resource_path == "res://scripts/ui/heroes_controller.gd":
						controller = child
						break
				_check(is_instance_valid(controller), "Heroes controller missing")
				if is_instance_valid(controller):
					_check(controller.get("_roster") == root.get_node_or_null("HeroRoster"), "Heroes roster not initialized")
					_check(is_instance_valid(controller.get("_action_button")), "Heroes initialization did not finish")
			if route == &"equipment" and container.get_child_count() == 1:
				var feedback := container.get_child(0).get_node_or_null("VisualFeedback")
				_check(is_instance_valid(feedback), "Inventory controller missing")
				if is_instance_valid(feedback):
					_check(feedback.get("_reward_manager") == root.get_node_or_null("RewardManager"), "Inventory manager not initialized")
					_check(is_instance_valid(feedback.get("_management_button")), "Inventory initialization did not finish")
	var header := shell.get_node("GlobalHeader") as Control
	var navigation := shell.get_node("GlobalTabBar") as Control
	var base_header := header.position
	var base_navigation := navigation.position
	for cycle in range(3):
		shell.call("apply_header_safe_inset", 24.0)
		shell.call("apply_navigation_safe_inset", 42.0)
		_check(is_equal_approx(header.position.y, 24.0), "Header inset accumulated")
		_check(is_equal_approx(navigation.position.y, 1720.8 - 42.0), "Navigation inset accumulated")
	shell.call("apply_header_safe_inset", base_header.y)
	shell.call("apply_navigation_safe_inset", 1720.8 - base_navigation.y)
	_check(header.position.is_equal_approx(base_header), "Header inset not restored")
	_check(navigation.position.is_equal_approx(base_navigation), "Navigation inset not restored")
	shell.queue_free()
	await process_frame
	print("Navigation regression failures: ", failures)
	quit(0 if failures == 0 else 1)
