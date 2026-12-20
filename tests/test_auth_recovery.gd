extends SceneTree
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Service = preload("res://scripts/auth/auth_manager.gd")
const VM = preload("res://scripts/auth/login_view_model.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(value: bool, description: String) -> void:
	print(("PASS " if value else "FAIL ") + description)
	if not value:
		failures += 1
func _run() -> void:
	var folder := "user://auth_recovery_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var provider := Provider.new()
	_check(provider.initialize(folder + "/accounts.cfg"), "isolated provider")
	var service := Service.new()
	service.initialize(provider, folder + "/session.cfg")
	var registration := service.register_account("fixture@example.invalid", "fixture123", "Fixture")
	_check(registration.get("ok", false), "fixture account")
	var account := service.current_account()
	var existing := service.request_password_recovery("fixture@example.invalid")
	var absent := service.request_password_recovery("unknown@example.invalid")
	_check(existing.get("ok", false) and existing == absent, "no account enumeration")
	_check(service.current_account() == account, "recovery preserves session")
	_check(not service.request_password_recovery("invalid").get("ok", false), "invalid email rejected")
	provider.simulate_unavailable = true
	_check(service.request_password_recovery("fixture@example.invalid").get("code") == "unavailable", "outage reported")
	provider.simulate_unavailable = false
	var vm := VM.new()
	vm.configure(service)
	var events: Array[String] = []
	vm.entry_requested.connect(func(_account: Dictionary): events.append("entry"))
	vm.notice_requested.connect(func(title: String, _message: String): events.append(title))
	vm.submit_recovery("fixture@example.invalid")
	_check(events == ["Recuperação de senha"] and not vm.busy, "recovery does not navigate")
	_check(service.login("fixture@example.invalid", "fixture123").get("ok", false), "password unchanged")
	service.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder + "/accounts.cfg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	quit(1 if failures else 0)
