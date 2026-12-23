extends SceneTree
## Focused checks for the illustrated login and registration views.
const LoginScene = preload("res://scenes/auth/login_screen.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _run() -> void:
	var ui := LoginScene.instantiate() as Control
	root.add_child(ui)
	await process_frame
	var canvas := ui.get_node("IllustratedCanvas") as Control
	var fields: Dictionary = ui.get("_fields")
	_check(fields.has("Email") and fields.has("Password"), "Login fields")
	_check(canvas.get_child(-1).name == "CharactersForeground", "Characters overlap the panel")
	_check((canvas.get_node("CharactersForeground") as TextureRect).mouse_filter == Control.MOUSE_FILTER_IGNORE, "Foreground permits input")
	ui.call("_set_mode", "register")
	await process_frame
	fields = ui.get("_fields")
	for key in ["PlayerName", "Email", "Password", "ConfirmPassword"]:
		_check(fields.has(key), "Registration field: " + key)
	_check((fields["Password"] as LineEdit).secret, "Password hidden initially")
	(fields["Email"] as LineEdit).text = "demo@example.invalid"
	ui.call("_set_mode", "login")
	await process_frame
	fields = ui.get("_fields")
	_check((fields["Email"] as LineEdit).text == "demo@example.invalid", "Email retained")
	_check((fields["Password"] as LineEdit).text.is_empty(), "Password cleared")
	ui.call("_set_mode", "register")
	ui.call("_submit_register")
	_check(is_instance_valid(ui.get("_modal")), "Invalid registration shows feedback")
	ui.call("_close_notice")
	fields = ui.get("_fields")
	(fields["PlayerName"] as LineEdit).text = "Aventureiro"
	(fields["Password"] as LineEdit).text = "ficticia123"
	(fields["ConfirmPassword"] as LineEdit).text = "ficticia123"
	ui.call("_submit_register")
	_check(is_instance_valid(ui.get("_modal")), "Preview registration feedback")
	ui.call("_close_notice")
	ui.call("_set_mode", "recovery")
	await process_frame
	_check(ui.get("_fields").has("Email"), "Recovery email field")
	ui.call("_set_mode", "login")
	ui.queue_free()
	await process_frame
	print("Illustrated auth failures: ", failures)
	quit(1 if failures > 0 else 0)

