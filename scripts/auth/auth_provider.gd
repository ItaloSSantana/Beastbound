extends RefCounted
## Provider contract. Results contain ok, code and optionally account.
## Mock identities are never trusted as remote authentication.
func register_account(_email: String, _password: String, _display_name: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func login(_email: String, _password: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func guest() -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func social(_provider: String, _subject: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func restore(_account_id: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func link_guest(_account_id: String, _email: String, _password: String, _display_name: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func request_password_recovery(_email: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func change_password(_account_id: String, _old: String, _new: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}

func delete_account(_account_id: String, _password: String) -> Dictionary:
	return {"ok": false, "code": "not_implemented"}
