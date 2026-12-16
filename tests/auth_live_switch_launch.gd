extends Node
const Runner = preload("res://tests/auth_live_switch_fixture.gd")
func _ready() -> void:
	call_deferred("_launch")
func _launch() -> void:
	var runner := Runner.new()
	runner.name = "AuthLiveSwitchRunner"
	get_tree().root.add_child(runner)
