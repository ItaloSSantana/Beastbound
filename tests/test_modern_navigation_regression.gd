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
	await process_frame
	for cycle in range(3):
		for route in [&"heroes", &"equipment", &"adventure"]:
			shell.call("navigate", route)
			await process_frame
			var container := shell.get_node("ScreenContainer")
			_check(container.get_child_count() == 1, "Expected one screen: %s" % route)
			_check(shell.get("active_tab") == route, "Incorrect active route: %s" % route)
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
	shell.queue_free()
	await process_frame
	print("Navigation regression failures: ", failures)
	quit(0 if failures == 0 else 1)
