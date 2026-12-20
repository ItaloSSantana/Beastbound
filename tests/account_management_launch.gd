extends Node
func _ready() -> void:
	var runner := preload("res://tests/account_management_fixture.gd").new()
	runner.name = "AccountManagementTestRunner"
	get_tree().root.call_deferred("add_child", runner)
