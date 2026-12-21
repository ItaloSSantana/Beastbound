extends SceneTree

const LoginScene = preload("res://scenes/auth/login_screen.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS ", description)
	else:
		failures += 1
		print("FAIL ", description)

func _run() -> void:
	await process_frame
	var ui := LoginScene.instantiate() as Control
	root.add_child(ui)
	await process_frame
	var canvas := ui.get_node("DesignCanvas")
	_check(bool(ui.call("verify_art")), "all graphic textures resolve with nonzero dimensions")
	for component in ["primary", "tab", "field", "social", "guest", "secondary", "divider"]:
		var component_texture := ui.call("_texture", component) as Texture2D
		_check(component_texture != null and component_texture.resource_path.begins_with("res://ui/emerald/auth/"), component + " uses the supplied Emerald skin")
	var backdrop := canvas.get_node("Backdrop") as TextureRect
	_check(backdrop.texture != null and backdrop.texture.get_size() == Vector2(928, 1648), "approved background, crest and frame are loaded")
	_check(backdrop.visible and backdrop.size == Vector2(928, 1648), "background is visible and covers design canvas")
	for tab_name in ["LoginTab", "RegisterTab"]:
		var tab := canvas.get_node(tab_name) as Button
		var tab_skin := tab.get_theme_stylebox("normal") as StyleBoxTexture
		_check(tab_skin != null and tab_skin.texture != null, tab_name + " has graphical style")
	var form := canvas.get_node("Form")
	for path in ["LoginTab", "RegisterTab", "Form/EnterButton", "Form/GoogleButton", "Form/FacebookButton", "Form/GuestButton"]:
		var surface := canvas.get_node(path + "/Visual/TopLight") as TextureRect
		var primary: bool = path == "Form/EnterButton"
		var expected: String = "tab_active_chamfer.svg" if path == "LoginTab" else "tab_inactive_chamfer.svg"
		if primary:
			expected = "primary_thin_frame.svg"
		elif path in ["Form/GoogleButton", "Form/FacebookButton"]:
			expected = "social_cut.svg"
		elif path == "Form/GuestButton":
			expected = "guest_field_gold.svg"
		_check(surface.texture != null and surface.texture.resource_path.ends_with(expected), path + " uses the appropriate Royal SVG")
		_check(bool((surface.material as ShaderMaterial).get_shader_parameter("royal_gem")) == primary, path + " preserves the gem only on primary actions")
		_check(bool((surface.material as ShaderMaterial).get_shader_parameter("royal_surface")), path + " preserves SVG proportions")
	var login_tab := canvas.get_node("LoginTab") as Button
	var register_tab := canvas.get_node("RegisterTab") as Button
	_check(login_tab.get_rect().end.x <= register_tab.position.x, "abas nao se sobrepoem")
	_check(form.has_node("Divider0") and form.has_node("Divider1"), "login possui ambos separadores sociais")
	var divider := form.get_node("Divider0") as TextureRect
	_check(divider != null and divider.texture is AtlasTexture, "separador usa a ornamentação fornecida")
	_check((login_tab.get_theme_stylebox("normal") as StyleBoxTexture).texture == (register_tab.get_theme_stylebox("normal") as StyleBoxTexture).texture, "abas compartilham a mesma moldura")
	for button_name in ["EnterButton", "GoogleButton", "FacebookButton", "GuestButton"]:
		var button := form.get_node(button_name) as Button
		var button_skin := button.get_theme_stylebox("normal") as StyleBoxTexture
		_check(button_skin != null and button_skin.texture != null, button_name + " has graphical style")
	for field_path in ["EmailField/Frame", "PasswordField/Frame"]:
		var frame := form.get_node(field_path) as TextureRect
		_check(frame != null and frame.visible and frame.texture == ui.call("_texture", "field"), field_path + " uses the Royal SVG")
		_check(frame.texture.resource_path.ends_with("field_dark.svg") and bool((frame.material as ShaderMaterial).get_shader_parameter("royal_surface")), field_path + " preserves the new frame proportions")
	for image_path in ["EmailField/Icon", "PasswordField/Icon", "PasswordField/ShowPassword/Visual/Eye", "GoogleButton/Visual/ProviderIcon", "FacebookButton/Visual/ProviderIcon"]:
		var graphic := form.get_node(image_path) as TextureRect
		_check(graphic != null and graphic.texture != null and graphic.visible, image_path + " has a visible texture")
	var email := form.get_node("EmailField/Email") as LineEdit
	var password := form.get_node("PasswordField/Password") as LineEdit
	_check(email != null and password != null, "campos nativos de login")
	await _check_interactions(form, email)
	email.text = "demo@example.invalid"
	password.text = "ficticia123"
	_check(password.secret, "senha oculta inicialmente")
	(form.get_node("PasswordField/ShowPassword") as Button).pressed.emit()
	_check(not password.secret, "visibilidade da senha alterna")
	(form.get_node("PasswordField/ShowPassword") as Button).pressed.emit()
	_check(password.secret, "senha volta a ficar oculta")
	(canvas.get_node("RegisterTab") as Button).pressed.emit()
	await create_timer(0.25).timeout
	form = canvas.get_node("Form")
	_check((register_tab.get_node("Visual/TopLight") as TextureRect).texture.resource_path.ends_with("tab_active_chamfer.svg"), "aba de registro ativa usa a face luminosa")
	_check((login_tab.get_node("Visual/TopLight") as TextureRect).texture.resource_path.ends_with("tab_inactive_chamfer.svg"), "aba de login inativa mantém face escura")
	var active_light := register_tab.get_node("Visual/TopLight").material as ShaderMaterial
	var idle_light := login_tab.get_node("Visual/TopLight").material as ShaderMaterial
	_check(float(active_light.get_shader_parameter("strength")) > 0.0 and is_zero_approx(float(idle_light.get_shader_parameter("strength"))), "apenas a aba selecionada recebe brilho em repouso")
	_check(form.has_node("Divider0") and form.has_node("Divider1"), "registro possui ambos separadores sociais")
	_check(form.has_node("PlayerNameField/PlayerName") and form.has_node("ConfirmPasswordField/ConfirmPassword"), "registro possui quatro campos")
	_check((form.get_node("EmailField/Email") as LineEdit).text == "demo@example.invalid", "e-mail mantido durante a troca de aba")
	_check((form.get_node("PasswordField/Password") as LineEdit).text.is_empty(), "senha não transportada entre formulários")
	(form.get_node("CreateAccount") as Button).pressed.emit()
	_check(canvas.has_node("PreviewDialog"), "registro vazio mostra feedback visual")
	ui.call("_close_notice")
	(form.get_node("PlayerNameField/PlayerName") as LineEdit).text = "Aventureiro Teste"
	(form.get_node("PasswordField/Password") as LineEdit).text = "ficticia123"
	(form.get_node("ConfirmPasswordField/ConfirmPassword") as LineEdit).text = "ficticia123"
	(form.get_node("CreateAccount") as Button).pressed.emit()
	_check(canvas.has_node("PreviewDialog"), "registro preenchido mostra confirmação de demonstração")
	ui.call("_close_notice")
	(canvas.get_node("LoginTab") as Button).pressed.emit()
	await create_timer(0.25).timeout
	form = canvas.get_node("Form")
	_check(form.has_node("EnterButton"), "retorno para o login")
	(form.get_node("GoogleButton") as Button).pressed.emit()
	_check(canvas.has_node("PreviewDialog"), "login Google mostra aviso de integração futura")
	ui.call("_close_notice")
	(form.get_node("FacebookButton") as Button).pressed.emit()
	_check(canvas.has_node("PreviewDialog"), "login Facebook mostra aviso de integração futura")
	ui.call("_close_notice")
	(form.get_node("ForgotPassword") as Button).pressed.emit()
	await create_timer(0.25).timeout
	form = canvas.get_node("Form")
	_check(form.has_node("SendRecovery"), "recuperação de senha abre formulário")
	(form.get_node("SendRecovery") as Button).pressed.emit()
	_check(canvas.has_node("PreviewDialog"), "recuperação é somente demonstrativa")
	ui.call("_close_notice")
	(form.get_node("BackToLogin") as Button).pressed.emit()
	await create_timer(0.25).timeout
	_check(canvas.get_node("Form").has_node("GuestButton"), "acesso visitante disponível")
	ui.queue_free()
	await process_frame
	print("Auth UI preview failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check_interactions(form: Node, email: LineEdit) -> void:
	var button := form.get_node("EnterButton") as Button
	var visual := button.get_node("Visual") as Control
	var driver := button.get_node("Interaction")
	var effect := visual.get_node("TopLight").material as ShaderMaterial
	var hit_rect := button.get_rect()
	# Use the native button signals and the pointer's local coordinates to
	# exercise all transitions in headless mode as well as graphical runs.
	button.mouse_entered.emit()
	await create_timer(0.20).timeout
	_check(visual.scale.is_equal_approx(Vector2(1.015, 1.015)), "hover escala apenas a composição visual")
	_check(float(effect.get_shader_parameter("strength")) > 0.0 and float(effect.get_shader_parameter("sweep_progress")) < 1.0, "hover inicia luz superior e reflexo único")
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = button.size * Vector2(0.26, 0.72)
	button.gui_input.emit(down)
	button.button_down.emit()
	await create_timer(0.11).timeout
	_check(visual.scale.is_equal_approx(Vector2(0.97, 0.97)) and button.get_rect() == hit_rect, "pressão reduz a arte e mantém área de interação")
	_check((effect.get_shader_parameter("ripple_origin") as Vector2).is_equal_approx(Vector2(0.26, 0.72)) and float(effect.get_shader_parameter("ripple_progress")) < 1.0, "brilho radial usa posição local do clique")
	button.mouse_exited.emit()
	button.button_up.emit()
	await create_timer(0.40).timeout
	_check(visual.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(float(effect.get_shader_parameter("ripple_progress")), 1.0), "soltar e sair restaura escala e extingue o brilho")
	button.button_down.emit()
	driver.cancel()
	_check(visual.scale.is_equal_approx(Vector2.ONE) and is_zero_approx(float(effect.get_shader_parameter("pressed_amount"))), "cancelamento restaura imediatamente")
	var touch_mouse := InputEventMouseButton.new()
	touch_mouse.device = InputEvent.DEVICE_ID_EMULATION
	touch_mouse.button_index = MOUSE_BUTTON_LEFT
	touch_mouse.pressed = true
	touch_mouse.position = button.size * Vector2(0.7, 0.3)
	button.gui_input.emit(touch_mouse)
	button.button_down.emit()
	await create_timer(0.11).timeout
	_check(visual.scale.is_equal_approx(Vector2(0.97, 0.97)) and (effect.get_shader_parameter("ripple_origin") as Vector2).is_equal_approx(Vector2(0.7, 0.3)), "toque emulado usa a mesma pressão e origem")
	var touch_cancel := InputEventScreenTouch.new()
	touch_cancel.canceled = true
	driver._input(touch_cancel)
	_check(visual.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(float(effect.get_shader_parameter("ripple_progress")), 1.0), "cancelamento de toque encerra pressão e brilho")
	button.pressed.emit()
	_check(not form.get_parent().has_node("PreviewDialog"), "cancelamento impede ativação residual do botão")
	button.disabled = true
	button.mouse_entered.emit()
	button.button_down.emit()
	await create_timer(0.20).timeout
	_check(visual.scale.is_equal_approx(Vector2.ONE) and is_zero_approx(float(effect.get_shader_parameter("strength"))), "desabilitado não anima")
	button.disabled = false
	email.grab_focus()
	await create_timer(0.20).timeout
	var field_effect := email.get_parent().get_node("Frame").material as ShaderMaterial
	_check(float(field_effect.get_shader_parameter("strength")) > 0.0, "campo recebe iluminação no foco")
	email.release_focus()
	await create_timer(0.22).timeout
	_check(is_zero_approx(float(field_effect.get_shader_parameter("strength"))), "campo restaura iluminação ao perder foco")
