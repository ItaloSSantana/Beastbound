extends SceneTree
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Manager = preload("res://scripts/auth/auth_manager.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	if not condition:
		failures += 1

func _run() -> void:
	var folder := "user://auth_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var db := folder + "/accounts.cfg"
	var session := folder + "/session.cfg"
	var provider := Provider.new()
	_check(provider.initialize(db), "isolated mock store opens")
	var manager := Manager.new()
	manager.initialize(provider, session)
	_check(not manager.restore_session().get("ok", false), "no initial session")
	_check(not manager.register_account("bad", "short", "").get("ok", false), "invalid registration rejected")
	var registered := manager.register_account("TEST@example.invalid", "fake_pass_123", "Teste")
	_check(registered.get("ok", false), "registration works")
	var id := str(registered.get("account", {}).get("id", ""))
	_check(not id.is_empty() and manager.has_session(), "registration creates session")
	_check(not manager.register_account("test@example.invalid", "other_pass_123", "Outro").get("ok", false), "duplicate normalized email rejected")
	_check(not manager.login("test@example.invalid", "wrong_pass_123").get("ok", false), "wrong password rejected")
	_check(not FileAccess.get_file_as_string(db).contains("fake_pass_123"), "no plaintext password")
	_check(not manager.current_account().has("verifier"), "private verifier not exposed")
	var reopened := Provider.new()
	_check(reopened.initialize(db), "accounts survive restart")
	var restored := Manager.new()
	restored.initialize(reopened, session)
	_check(restored.restore_session().get("ok", false) and restored.current_account().get("id") == id, "session survives restart")
	_check(restored.logout(), "logout succeeds")
	_check(not restored.restore_session().get("ok", false), "logout removes persistent session")
	_check(restored.login("test@example.invalid", "fake_pass_123").get("ok", false), "correct credentials after restart")
	var visitor := restored.guest()
	var guest_id := str(visitor.get("account", {}).get("id", ""))
	_check(visitor.get("ok", false) and guest_id != id, "guest has independent identity")
	_check(not restored.link_guest("test@example.invalid", "fake_pass_123", "Teste").get("ok", false), "guest cannot claim existing account")
	_check(restored.link_guest("guest@example.invalid", "guest_pass_123", "Novo").get("ok", false) and restored.current_account().get("id") == guest_id, "guest linking preserves identity")
	var google := restored.social("google", "fixture-01")
	var facebook := restored.social("facebook", "fixture-01")
	_check(google.get("ok", false) and facebook.get("ok", false) and google.get("account", {}).get("id") != facebook.get("account", {}).get("id"), "mock social providers isolated")
	_check(restored.social("google", "fixture-01").get("account", {}).get("id") == google.get("account", {}).get("id"), "same mock subject restores identity")
	reopened.simulate_unavailable = true
	_check(not restored.guest().get("ok", false), "provider outage handled")
	_check(restored.current_account().get("id") == google.get("account", {}).get("id"), "failed operation does not replace session")
	reopened.simulate_unavailable = false
	_check(restored.logout(), "final logout")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(db))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Auth foundation failures: ", failures)
	quit(1 if failures else 0)
