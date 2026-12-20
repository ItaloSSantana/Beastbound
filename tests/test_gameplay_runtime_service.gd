extends SceneTree
const Runtime = preload("res://scripts/auth/gameplay_runtime_service.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1
func _run() -> void:
	var runtime := Runtime.new()
	_check(Runtime.MANAGER_NAMES.size() == 16, "complete manager registry")
	_check(runtime.preflight(root), "existing runtime exposes lifecycle")
	_check(not runtime.owns_runtime(root), "engine autoloads are not disposable")
	_check(not runtime.destroy(root), "engine autoload destruction refused")
	_check(runtime.preflight(root), "engine autoloads remain intact")
	var names := {}
	for manager_name in Runtime.MANAGER_NAMES:
		_check(not names.has(manager_name), "unique manager " + manager_name)
		names[manager_name] = true
	var empty_root := Window.new()
	_check(not runtime.preflight(empty_root), "missing managers rejected")
	_check(not runtime.initialize(empty_root), "partial initialization refused")
	_check(not runtime.flush(empty_root), "missing persistence managers rejected")
	empty_root.free()
	quit(1 if failures else 0)
