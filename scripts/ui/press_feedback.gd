extends Node

const ModernDesign = preload("res://scripts/ui/modern_design.gd")
const PRESS_DURATION := ModernDesign.PRESS_DURATION
const RELEASE_DURATION := ModernDesign.RELEASE_DURATION
const DEFAULT_PRESS_SCALE := ModernDesign.PRESS_SCALE

var _original_transforms: Dictionary = {}
var _active_pointers: Dictionary = {}
var _active_tweens: Dictionary = {}


func _ready() -> void:
	if not get_tree().root.focus_exited.is_connected(_on_window_focus_exited):
		get_tree().root.focus_exited.connect(_on_window_focus_exited)
	tree_exiting.connect(_restore_all)


func press(target: Control, pointer_id: String, scale_factor: Vector2 = DEFAULT_PRESS_SCALE) -> void:
	if not is_instance_valid(target):
		return
	var target_id := target.get_instance_id()
	_capture_transform(target)
	var pointers: Dictionary = _active_pointers.get(target_id, {})
	pointers[pointer_id] = true
	_active_pointers[target_id] = pointers
	target.pivot_offset = target.size * 0.5
	var original_scale: Vector2 = _original_transforms[target_id]["scale"]
	_animate_scale(target, original_scale * scale_factor, PRESS_DURATION)


func release(target: Control, pointer_id: String) -> void:
	if not is_instance_valid(target):
		return
	var target_id := target.get_instance_id()
	if not _original_transforms.has(target_id):
		return
	var pointers: Dictionary = _active_pointers.get(target_id, {})
	pointers.erase(pointer_id)
	if not pointers.is_empty():
		_active_pointers[target_id] = pointers
		return
	_active_pointers.erase(target_id)
	_animate_scale(target, _original_transforms[target_id]["scale"], RELEASE_DURATION)


func cancel(target: Control) -> void:
	if not is_instance_valid(target):
		return
	var target_id := target.get_instance_id()
	_kill_tween(target_id)
	_active_pointers.erase(target_id)
	_restore_transform(target_id)


func _capture_transform(target: Control) -> void:
	var target_id := target.get_instance_id()
	if _original_transforms.has(target_id):
		return
	target.tree_exiting.connect(_on_target_exiting.bind(target_id), CONNECT_ONE_SHOT)
	_original_transforms[target_id] = {
		"reference": weakref(target),
		"scale": target.scale,
		"pivot_offset": target.pivot_offset,
	}


func _animate_scale(target: Control, destination: Vector2, duration: float) -> void:
	var target_id := target.get_instance_id()
	_kill_tween(target_id)
	var tween := ModernDesign.motion(self, target)
	_active_tweens[target_id] = tween
	tween.tween_property(target, "scale", destination, duration)
	tween.finished.connect(_on_tween_finished.bind(target_id, tween))


func _kill_tween(target_id: int) -> void:
	if not _active_tweens.has(target_id):
		return
	var tween := _active_tweens[target_id] as Tween
	if tween != null and tween.is_running():
		tween.kill()
	_active_tweens.erase(target_id)


func _on_tween_finished(target_id: int, tween: Tween) -> void:
	if _active_tweens.get(target_id) != tween:
		return
	_active_tweens.erase(target_id)
	if not _active_pointers.has(target_id):
		_restore_transform(target_id)


func _on_window_focus_exited() -> void:
	_restore_all()


func _restore_all() -> void:
	var target_ids: Array = _original_transforms.keys()
	for target_id_variant in target_ids:
		var target_id := int(target_id_variant)
		_kill_tween(target_id)
		_restore_transform(target_id)
	_active_pointers.clear()
	_active_tweens.clear()


func _restore_transform(target_id: int) -> void:
	if not _original_transforms.has(target_id):
		return
	var transform: Dictionary = _original_transforms[target_id]
	var reference := transform.get("reference") as WeakRef
	var target_variant: Variant = reference.get_ref() if reference != null else null
	if target_variant is Control and is_instance_valid(target_variant):
		var target := target_variant as Control
		var exit_callback := _on_target_exiting.bind(target_id)
		if target.tree_exiting.is_connected(exit_callback):
			target.tree_exiting.disconnect(exit_callback)
		target.scale = transform["scale"]
		target.pivot_offset = transform["pivot_offset"]
	_original_transforms.erase(target_id)
	_active_pointers.erase(target_id)
	_active_tweens.erase(target_id)


func _on_target_exiting(target_id: int) -> void:
	_kill_tween(target_id)
	_original_transforms.erase(target_id)
	_active_pointers.erase(target_id)
