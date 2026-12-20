extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	var owner := Node.new()
	root.add_child(owner)
	var feedback = load("res://scripts/ui/press_feedback.gd").new()
	owner.add_child(feedback)
	var target := Control.new()
	owner.add_child(target)
	var active: Dictionary = feedback.get("_active_tweens")
	var target_id := target.get_instance_id()
	feedback.call("press", target, "test", Vector2(0.97, 0.97), 0.02)
	var tween := active[target_id] as Tween
	var id := tween.get_instance_id()
	await tween.finished
	tween = null
	await process_frame
	await process_frame
	_check(not is_instance_id_valid(id), "finished tween released")
	_check(not active.has(target_id), "finished tween removed from map")
	feedback.call("release", target, "test", 10.0)
	tween = active[target_id] as Tween
	id = tween.get_instance_id()
	feedback.call("cancel", target)
	tween = null
	await process_frame
	await process_frame
	_check(not is_instance_id_valid(id), "killed tween released")
	_check(not active.has(target_id), "killed tween removed from map")
	owner.queue_free()
	await process_frame
	quit(1 if failures else 0)
