extends RefCounted
## Presentation only. Session lifecycle and persistence stay in AuthBootstrap.
signal changed
signal message_requested(message: String, error: bool)
var _bootstrap: Node
var _profile: Node

func configure(bootstrap: Node, profile: Node = null) -> void:
	_bootstrap = bootstrap
	_profile = profile

func snapshot() -> Dictionary:
	if not is_instance_valid(_bootstrap) or not bool(_bootstrap.call("is_account_prepared")):
		return {}
	return _bootstrap.call("active_account")

func player_name() -> String:
	if is_instance_valid(_profile) and _profile.has_method("get_profile"):
		var profile: Dictionary = _profile.call("get_profile")
		return str(profile.get("display_name", ""))
	return str(snapshot().get("display_name", ""))

func capabilities() -> Dictionary:
	var account := snapshot()
	var kind := str(account.get("kind", ""))
	return {"available": not account.is_empty(), "link": kind == "guest", "password": kind == "registered", "switch": not account.is_empty() and kind != "guest", "delete": not account.is_empty()}

func _report(result: Dictionary, success: String) -> bool:
	if result.get("ok", false):
		message_requested.emit(success, false)
		changed.emit()
		return true
	var messages := {
		"email_exists": "Este e-mail já pertence a outra conta. O progresso não foi transferido.",
		"invalid_credentials": "Senha atual incorreta.",
		"invalid_fields": "Confira os dados e a senha (8 a 256 caracteres).",
		"not_guest": "Esta conta não é de visitante.",
		"not_registered": "Esta conta não possui senha local.",
		"unavailable": "Serviço local indisponível.",
		"session_restore_failed": "A conta foi preservada, mas a sessão não pôde ser restaurada. Entre novamente ao reiniciar.",
		"recovery_required": "A recuperação dos dados locais está pendente. Reinicie o jogo antes de continuar.",
		"save_failed": "Não foi possível salvar o progresso. A operação foi cancelada."
	}
	message_requested.emit(str(messages.get(result.get("code", ""), "Não foi possível concluir a operação. O progresso foi preservado.")), true)
	return false

func link(email: String, password: String, name: String) -> bool:
	if not is_instance_valid(_bootstrap):
		return false
	return _report(_bootstrap.call("link_current_guest", email, password, name), "Conta vinculada. O progresso foi mantido.")

func change_password(old_password: String, new_password: String) -> bool:
	if not is_instance_valid(_bootstrap):
		return false
	return _report(_bootstrap.call("change_current_password", old_password, new_password), "Senha local alterada.")

func leave() -> bool:
	if is_instance_valid(_bootstrap) and bool(_bootstrap.call("request_logout_to_login")):
		return true
	message_requested.emit("Não foi possível salvar e encerrar a sessão. Tente novamente.", true)
	return false

func delete_account(confirmation: String, password: String) -> bool:
	if confirmation != "EXCLUIR":
		message_requested.emit("Digite EXCLUIR para confirmar.", true)
		return false
	if not is_instance_valid(_bootstrap):
		return false
	return _report(_bootstrap.call("request_delete_account", password), "Conta local excluída.")

func recover() -> bool:
	var account := snapshot()
	if account.is_empty() or account.get("kind") != "registered":
		return false
	return _report(_bootstrap.call("request_current_recovery"), "Solicitação simulada. Nenhum e-mail foi enviado e a senha não mudou.")
