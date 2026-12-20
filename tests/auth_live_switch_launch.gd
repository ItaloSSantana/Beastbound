extends Node
func _ready() -> void:
	call_deferred("_launch")
func _launch() -> void:
	var script := load("res://tests/auth_live_switch_fixture.gd") as Script
	if script == null or not script.can_instantiate():
		push_error("Live switch fixture could not compile; aborting.")
		get_tree().quit(1)
		return
	var runner := script.new() as Node
	if runner == null:
		push_error("Live switch fixture could not instantiate; aborting.")
		get_tree().quit(1)
		return
	runner.name = "AuthLiveSwitchRunner"
	get_tree().root.add_child(runner)
