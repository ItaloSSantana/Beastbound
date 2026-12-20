extends SceneTree
## Child process for run_crash_recovery.ps1. Requires an isolated APPDATA.
var saver: Node
var stage := ""
const A := "user://crash_a.cfg"
const B := "user://crash_b.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _write(path: String, value: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("fixture", "value", value)
	return bool(saver.call("save_config_atomic", cfg, path))

func _read(path: String) -> int:
	var cfg := ConfigFile.new()
	return int(cfg.get_value("fixture", "value", -1)) if cfg.load(path) == OK else -1

func _stop_at(point: String) -> void:
	if stage != point:
		return
	var marker := FileAccess.open(OS.get_environment("BEAST_CRASH_MARKER"), FileAccess.WRITE)
	marker.store_string(point)
	marker.close()
	# The parent terminates this process without a Godot shutdown.
	while true:
		OS.delay_msec(100)

func _run() -> void:
	saver = root.get_node("SaveManager")
	saver.set("transaction_journal_path", "user://crash_journal.json")
	saver.set("backup_directory", "user://crash_backups")
	saver.set("test_domain_files", PackedStringArray([A, B]))
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or OS.get_environment("BEAST_CRASH_MARKER").is_empty():
		quit(2)
		return
	var mode := args[0]
	stage = args[1]
	if mode == "seed":
		quit(0 if _write(A, 0) and _write(B, 0) else 1)
		return
	if mode == "recover":
		saver.call("_recover_transaction")
		var expected := 1 if stage == "committed" else 0
		var ok := _read(A) == expected and _read(B) == expected
		print("RECOVERY ", stage, " a=", _read(A), " b=", _read(B), " expected=", expected)
		quit(0 if ok else 1)
		return
	if mode != "crash":
		quit(2)
		return
	_stop_at("before_journal")
	var result: Dictionary = saver.call("transaction", "crash_fixture", PackedStringArray([A, B]), func() -> bool:
		_stop_at("prepared")
		if not _write(A, 1):
			return false
		_stop_at("first_write")
		if not _write(B, 1):
			return false
		_stop_at("before_commit")
		return true
	)
	if not bool(result.get("ok", false)):
		quit(1)
		return
	_stop_at("committed")
	quit(3)
