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
	var header: Control = shell.get("global_header")
	var rewards := root.get_node("RewardManager")
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var state: Dictionary = manager.call("get_battle_state")
	for route in [&"heroes", &"equipment", &"adventure"]:
		shell.call("navigate", route)
		await process_frame
		check(shell.get("global_header") == header, "mesmo cabeçalho em %s" % route)
		var screen: Node = shell.get("screen")
		check(screen.get_node_or_null("Cabecalho") == null, "sem cabeçalho local em %s" % route)
		rewards.set("_currency_balance", int(rewards.call("get_currency_balance")) + 7)
		rewards.emit_signal("currency_changed", rewards.call("get_currency_balance"))
		check((header.get_node("GoldAmount") as Label).text == rewards.call("format_currency", rewards.call("get_currency_balance")), "saldo atualizado em %s" % route)
	check(manager.call("get_battle_state") == state, "combate pausado preservado")
	shell.call("apply_header_safe_inset", 35.0)
	shell.call("apply_navigation_safe_inset", 42.0)
	check(is_equal_approx(header.position.y, 35.0), "safe area superior")
	var nav := shell.get("tab_bar") as Control
	var m := preload("res://scripts/ui/figma_adventure_ui.gd").metrics((shell as Control).size, 35.0, 42.0)
	check(is_equal_approx(nav.position.y, (shell as Control).size.y - 42.0 - 79.0 * m.y * preload("res://scripts/ui/figma_adventure_ui.gd").VERTICAL_RATIO), "safe area inferior")
	quit(1 if failures else 0)
