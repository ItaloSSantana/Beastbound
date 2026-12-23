extends SceneTree
const LoginScene = preload("res://scenes/auth/login_screen.tscn")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _run() -> void:
	var ui := LoginScene.instantiate() as Control
	root.add_child(ui)
	await process_frame
	var canvas := ui.get_node("IllustratedCanvas")
	var form := canvas.get_node("Form")
	_check(form.get_node("CharactersForeground").mouse_filter == Control.MOUSE_FILTER_IGNORE, "Foreground must not block input")
	_check(form.has_node("Figma_19") and form.has_node("Figma_53"), "Login artwork")
	var fields: Dictionary = ui.get("_fields")
	_check(fields.has("Email") and fields.has("Password"), "Login fields")
	var email := fields["Email"] as LineEdit
	var font := email.get_theme_font("font") as FontFile
	_check(font != null and font.multichannel_signed_distance_field, "Scaled text uses MSDF")
	_check(email.get_theme_font_size("font_size") >= 42, "Text is drawn at high density")
	(fields["Email"] as LineEdit).text = "demo@example.invalid"
	ui.call("_set_mode", "register")
	await process_frame
	fields = ui.get("_fields")
	for key in ["PlayerName", "Email", "Password", "ConfirmPassword"]:
		_check(fields.has(key), "Registration field " + key)
	_check((fields["Email"] as LineEdit).text == "demo@example.invalid", "Email retained")
	_check((fields["Password"] as LineEdit).secret, "Password hidden")
	_check(form.has_node("Figma_184"), "Registration action")
	ui.call("_submit_register")
	_check(is_instance_valid(ui.get("_modal")), "Invalid registration feedback")
	ui.call("_close_notice")
	(fields["PlayerName"] as LineEdit).text = "Aventureiro"
	(fields["Password"] as LineEdit).text = "ficticia123"
	(fields["ConfirmPassword"] as LineEdit).text = "ficticia123"
	ui.call("_submit_register")
	_check(is_instance_valid(ui.get("_modal")), "Preview feedback")
	ui.call("_close_notice")
	ui.call("_set_mode", "recovery")
	await process_frame
	_check(ui.get("_fields").has("Email"), "Recovery field")
	ui.call("_set_mode", "login")
	ui.queue_free()
	await process_frame
	print("Illustrated auth failures: ", failures)
	quit(1 if failures else 0)
