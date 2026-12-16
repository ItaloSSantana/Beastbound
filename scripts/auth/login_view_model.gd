extends RefCounted
## Presentation state only. No Control, SceneTree, textures or persistence.
## Preview remains the default until account-scoped gameplay is ready.
signal mode_changed(mode: String)
signal notice_requested(title: String, message: String)
signal entry_requested(account: Dictionary)
signal busy_changed(busy: bool)

var mode := "login"
var email_draft := ""
var busy := false
var _service: RefCounted
var _allow_preview := true

func configure(service: RefCounted, allow_preview: bool = false) -> void:
	_service = service
	_allow_preview = allow_preview

func select_mode(next: String, email: String) -> void:
	if busy or next == mode or next not in ["login", "register", "recovery"]:
		return
	email_draft = email
	mode = next
	mode_changed.emit(mode)

func _valid_email(email: String) -> bool:
	var parts := email.strip_edges().split("@")
	return parts.size() == 2 and not parts[0].is_empty() and parts[1].contains(".") and not email.contains(" ")

func _notice(title: String, message: String) -> void:
	notice_requested.emit(title, message)

func submit_registration(name: String, email: String, password: String, confirmation: String) -> void:
	if busy:
		return
	if name.strip_edges().is_empty() or not _valid_email(email):
		_notice("Confira os campos", "Preencha o nome de jogador e um e-mail válido para testar o formulário.")
		return
	if password.length() < 8:
		_notice("Confira a senha", "Para este teste de interface, informe uma senha fictícia com pelo menos 8 caracteres.")
		return
	if password != confirmation:
		_notice("Senhas diferentes", "A confirmação precisa ser igual à senha informada.")
		return
	if _service == null:
		_notice("Criar conta", "A interface de registro está pronta para demonstração. Nenhuma conta ou senha será armazenada nesta versão.")
		return
	_execute("register_account", [email, password, name])

func submit_login(email: String, password: String) -> void:
	if busy:
		return
	if _service == null:
		if not _allow_preview:
			_notice("Acesso indisponível", "Serviço de autenticação indisponível.")
			return
		entry_requested.emit({})
		return
	_execute("login", [email, password])

func submit_guest() -> void:
	if busy:
		return
	if _service == null:
		if not _allow_preview:
			_notice("Acesso indisponível", "Serviço de autenticação indisponível.")
			return
		entry_requested.emit({})
		return
	_execute("guest", [])

func submit_social(provider: String) -> void:
	if busy or provider not in ["google", "facebook"]:
		return
	if _service == null:
		_notice("Login social", "A integração com " + ("Google" if provider == "google" else "Facebook") + " será conectada posteriormente. Nenhuma conta foi autenticada.")
		return
	_execute("social", [provider, "local-development-fixture"])

func submit_recovery(email: String) -> void:
	if busy:
		return
	if not _valid_email(email):
		_notice("Confira o e-mail", "Informe um e-mail válido para testar o formulário.")
		return
	if _service == null:
		_notice("Recuperação de senha", "O fluxo de recuperação é apenas visual nesta versão. Nenhum e-mail foi enviado.")
		return
	busy = true
	busy_changed.emit(true)
	var result: Dictionary = _service.call("request_password_recovery", email)
	busy = false
	busy_changed.emit(false)
	if result.get("ok", false):
		_notice("Recuperação de senha", "Solicitação simulada. Nenhum e-mail foi enviado e nenhuma senha foi alterada.")
	else:
		_notice("Não foi possível continuar", "Não foi possível simular a recuperação. Confira os dados ou tente novamente.")

func _execute(method: String, args: Array) -> void:
	busy = true
	busy_changed.emit(true)
	var result: Dictionary = _service.callv(method, args)
	busy = false
	busy_changed.emit(false)
	if result.get("ok", false):
		entry_requested.emit(result.get("account", {}).duplicate(true))
		return
	var messages := {
		"invalid_credentials": "E-mail ou senha incorretos.",
		"email_exists": "Este e-mail já está cadastrado.",
		"invalid_fields": "Confira os dados informados.",
		"unavailable": "Serviço indisponível. Tente novamente.",
		"storage_error": "Não foi possível salvar a conta.",
		"session_storage_error": "Não foi possível salvar a sessão."
	}
	_notice("Não foi possível continuar", str(messages.get(result.get("code", ""), "Tente novamente.")))
