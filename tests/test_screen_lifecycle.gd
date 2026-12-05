extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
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
			shell.call("navigate", route)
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
