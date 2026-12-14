extends SceneTree

const Records = preload("res://scenes/profile/Stage6Records.tscn")
const Bestiary = preload("res://scripts/ui/bestiary_view.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for mode in [&"achievements", &"objectives", &"collections", &"history"]:
		var view := Records.instantiate() as Control
		view.call("setup", mode)
		root.add_child(view)
		await process_frame
		await process_frame
		var content := view.get_node("Stage6Frame/Stage6Scroll/Stage6Content")
		if mode != &"history":
			var found := false
			for child in content.get_children():
				found = found or child is OptionButton
			_check(found, "%s exibe filtro" % mode)
		for child in content.get_children():
			if not child is PanelContainer:
				continue
			var stack: Node = child.get_child(0).get_child(0) if child.get_child_count() > 0 and child.get_child(0).get_child_count() > 0 else null
			_check(stack != null, "%s card organiza conteúdo em coluna" % mode)
			if stack != null:
				var previous_bottom := -1.0
				for item in stack.get_children():
					if item is Control and item.visible:
						_check(item.position.y >= previous_bottom - 0.5, "%s linhas sem sobreposição" % mode)
						previous_bottom = item.position.y + item.size.y
		view.queue_free()
		await process_frame
	var bestiary := Control.new()
	bestiary.set_script(Bestiary)
	root.add_child(bestiary)
	await process_frame
	bestiary.call("_set_category", &"boss")
	await process_frame
	_check(bestiary.find_child("BestiaryEntries", true, false) != null, "Bestiário organiza entradas e filtros")
	bestiary.queue_free()
	print("UI layouts: %d falhas" % failures)
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
