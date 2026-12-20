extends SceneTree

var failures := 0

func _init() -> void:
	var registry_script := load("res://scripts/core/application_services.gd") as Script
	_check(registry_script != null, "composition root script loads")
	if registry_script != null:
		var registry := registry_script.new() as Node
		_check(registry != null, "composition root instantiates")
		if registry != null:
			var root := Node.new()
			var reward := Node.new()
			reward.name = "RewardManager"
			root.add_child(reward)
			registry.bind_tree(root)
			_check(registry.get_service(&"RewardManager") == reward, "registered service resolves by contract")
			_check(registry.get_service(&"GameManager") == null, "missing service remains unavailable")
			_check(registry.snapshot().has("RewardManager"), "service snapshot reports composed services")
			root.free()
			registry.free()
	print("Application services failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
