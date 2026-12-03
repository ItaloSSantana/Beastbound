extends Node

const PRESS_DURATION := 0.07
const RELEASE_DURATION := 0.13
const DEFAULT_PRESS_SCALE := Vector2(0.96, 0.96)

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
	_capture_transform(target)
	var pointers: Dictionary = _active_pointers.get(target, {})
	pointers[pointer_id] = true
	_active_pointers[target] = pointers
	target.pivot_offset = target.size * 0.5
	var original_scale: Vector2 = _original_transforms[target]["scale"]
	_animate_scale(target, original_scale * scale_factor, PRESS_DURATION)

func release(target: Control, pointer_id: String) -> void:
	if not is_instance_valid(target) or not _original_transforms.has(target):
		return
	var pointers: Dictionary = _active_pointers.get(target, {})
	pointers.erase(pointer_id)
	if not pointers.is_empty():
		_active_pointers[target] = pointers
		return
	_active_pointers.erase(target)
	_animate_scale(target, _original_transforms[target]["scale"], RELEASE_DURATION)

func cancel(target: Control) -> void:
	if not is_instance_valid(target):
		return
	_kill_tween(target)
	_active_pointers.erase(target)
	_restore_transform(target)

func _capture_transform(target: Control) -> void:
	if _original_transforms.has(target):
		return
	_original_transforms[target] = {
		"scale": target.scale,
		"pivot_offset": target.pivot_offset,
	}

func _animate_scale(target: Control, destination: Vector2, duration: float) -> void:
	_kill_tween(target)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	_active_tweens[target] = tween
	tween.tween_property(target, "scale", destination, duration)
	tween.finished.connect(_on_tween_finished.bind(target, tween))

func _kill_tween(target: Control) -> void:
	if not _active_tweens.has(target):
		return
	var tween := _active_tweens[target] as Tween
	if tween != null and tween.is_running():
		tween.kill()
	_active_tweens.erase(target)

func _on_tween_finished(target: Control, tween: Tween) -> void:
	if _active_tweens.get(target) != tween:
		return
	_active_tweens.erase(target)
	if not _active_pointers.has(target) and is_instance_valid(target):
		_restore_transform(target)

func _on_window_focus_exited() -> void:
	_restore_all()

func _restore_all() -> void:
	for target_variant in _original_transforms.keys():
		var target := target_variant as Control
		if is_instance_valid(target):
			_kill_tween(target)
			_restore_transform(target)
	_active_pointers.clear()

func _restore_transform(target: Control) -> void:
	if not _original_transforms.has(target):
		return
	var transform: Dictionary = _original_transforms[target]
	target.scale = transform["scale"]
	target.pivot_offset = transform["pivot_offset"]
	_original_transforms.erase(target)
