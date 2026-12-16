extends SceneTree
const VM = preload("res://scripts/auth/login_view_model.gd")
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Service = preload("res://scripts/auth/auth_manager.gd")
var failures := 0
var notices: Array[String] = []
var entries: Array[Dictionary] = []
var states: Array[bool] = []
var modes: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	if not condition:
		failures += 1

func _run() -> void:
	var vm := VM.new()
	vm.notice_requested.connect(func(title: String, _message: String): notices.append(title))
	vm.entry_requested.connect(func(account: Dictionary): entries.append(account))
	vm.busy_changed.connect(func(busy: bool): states.append(busy))
	vm.mode_changed.connect(func(mode: String): modes.append(mode))
	vm.select_mode("register", "test@example.invalid")
	_check(vm.mode == "register" and modes.size() == 1 and vm.email_draft == "test@example.invalid", "mode and email observable")
	vm.submit_registration("Teste", vm.email_draft, "fixture123", "different")
	_check(notices.back() == "Senhas diferentes", "confirmation validation outside view")
	vm.submit_registration("Teste", vm.email_draft, "fixture123", "fixture123")
	_check(entries.is_empty() and notices.back() == "Criar conta", "preview does not authenticate")
	vm.submit_guest()
	_check(entries.size() == 1 and entries[0].is_empty(), "preview entry unchanged")
	var folder := "user://auth_vm_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var provider := Provider.new()
	_check(provider.initialize(folder + "/accounts.cfg"), "isolated provider")
	var service := Service.new()
	service.initialize(provider, folder + "/session.cfg")
	vm.configure(service)
	vm.submit_registration("Teste", vm.email_draft, "fixture123", "fixture123")
	_check(entries.size() == 2 and not entries.back().is_empty(), "service success emits account")
	_check(states == [true, false], "busy lifecycle")
	vm.submit_login(vm.email_draft, "wrong1234")
	_check(entries.size() == 2 and notices.back() == "Não foi possível continuar", "failed login does not navigate")
	_check(states == [true, false, true, false], "busy resets after failure")
	service.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder + "/accounts.cfg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Login view model failures: ", failures)
	quit(1 if failures else 0)
