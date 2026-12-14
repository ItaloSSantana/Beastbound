extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	var rewards := root.get_node("RewardManager")
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var header: Node = shell.get("global_header")
	var counts: Array[int] = []
	var callbacks: Array[int] = []
	var previous: WeakRef
	for cycle in range(6):
		for route in [&"heroes", &"equipment", &"adventure"]:
			var old: Node = shell.get("screen")
			previous = weakref(old)
			var presenter := old.get_node_or_null("CombatRuntime/CombatPresenter")
			shell.call("navigate", route)
			if is_instance_valid(presenter):
				check(not presenter.is_inside_tree(), "apresentador anterior removido imediatamente")
				var connected := false
				for signal_info in manager.get_signal_list():
					for connection in manager.get_signal_connection_list(signal_info["name"]):
						var callback: Callable = connection["callable"]
						if callback.get_object_id() == presenter.get_instance_id():
							connected = true
				check(not connected, "apresentador desconectado antes de queue_free")
				manager.emit_signal("wave_changed", manager.call("get_current_wave"), manager.call("get_total_waves"))
			await process_frame
			await process_frame
			check(previous.get_ref() == null, "tela anterior liberada")
			check(shell.get_node("ScreenContainer").get_child_count() == 1, "uma tela ativa")
			check(shell.get("screen").get_node_or_null("Navegacao_Telas") == null, "controlador local removido")
			check(shell.get("global_header") == header, "cabeçalho persistente")
		counts.append(root.get_tree().get_node_count())
		callbacks.append(rewards.get_signal_connection_list("currency_changed").size())
	check(counts.slice(1).all(func(value: int) -> bool: return value == counts[1]), "nós estáveis após aquecimento %s" % str(counts))
	check(callbacks.slice(1).all(func(value: int) -> bool: return value == callbacks[1]), "conexões estáveis %s" % str(callbacks))
	check(manager.call("is_paused"), "combate global preservado")
	quit(1 if failures else 0)
