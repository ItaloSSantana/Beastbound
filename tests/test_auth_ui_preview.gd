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
	_check(bool(ui.call("verify_art")), "all 15 graphic textures resolve with nonzero dimensions")
	var backdrop := canvas.get_node("Backdrop") as TextureRect
	_check(backdrop.texture != null and backdrop.texture.get_size() == Vector2(928, 1648), "approved background, crest and frame are loaded")
	_check(backdrop.visible and backdrop.size == Vector2(928, 1648), "background is visible and covers design canvas")
	for tab_name in ["LoginTab", "RegisterTab"]:
		var tab := canvas.get_node(tab_name) as Button
		var tab_skin := tab.get_theme_stylebox("normal") as StyleBoxTexture
		_check(tab_skin != null and tab_skin.texture != null, tab_name + " has graphical style")
	var form := canvas.get_node("Form")
	var login_tab := canvas.get_node("LoginTab") as Button
	var register_tab := canvas.get_node("RegisterTab") as Button
	_check(login_tab.get_rect().end.x <= register_tab.position.x, "abas nao se sobrepoem")
	_check(form.has_node("Divider0") and form.has_node("Divider1"), "login possui ambos separadores sociais")
	_check((form.get_node("Divider0") as ColorRect).size.y >= 3.0, "separador social legivel")
	for button_name in ["EnterButton", "GoogleButton", "FacebookButton", "GuestButton"]:
		var button := form.get_node(button_name) as Button
		var button_skin := button.get_theme_stylebox("normal") as StyleBoxTexture
		_check(button_skin != null and button_skin.texture != null, button_name + " has graphical style")
	for image_path in ["EmailField/Frame", "EmailField/Icon", "PasswordField/Frame", "PasswordField/Icon", "PasswordField/ShowPassword/Eye", "GoogleButton/ProviderIcon", "FacebookButton/ProviderIcon"]:
		var graphic := form.get_node(image_path) as TextureRect
		_check(graphic != null and graphic.texture != null and graphic.visible, image_path + " has a visible texture")
	var email := form.get_node("EmailField/Email") as LineEdit
	var password := form.get_node("PasswordField/Password") as LineEdit
	_check(email != null and password != null, "campos nativos de login")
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
