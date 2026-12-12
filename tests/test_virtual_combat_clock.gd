extends SceneTree

const Scheduler = preload("res://tools/virtual_combat_clock.gd")
var failed := 0
var events: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func _run() -> void:
	var clock := Scheduler.new()
	var first := clock.create_clock(func(): events.append("first"), false)
	var second := clock.create_clock(func(): events.append("second"))
	first.start(0.25)
	second.start(0.25)
	clock.begin_tick()
	clock.dispatch(0.25)
	_check(events.is_empty(), "Native Timer boundary is strictly negative")
	clock.begin_tick()
	clock.dispatch(0.125)
	_check(events == ["first", "second"], "Simultaneous events use registration order")
	_check(is_equal_approx(first.time_left, 0.125) and second.is_stopped(), "Periodic overrun retained; one-shot stopped")
	first.paused = true
	clock.begin_tick()
	clock.dispatch(1.0)
	_check(is_equal_approx(first.time_left, 0.125), "Pause preserves time")
	clock.remove_clock(first)
	var cancelled := clock.create_clock(func(): events.append("cancelled"))
	var new_clock := clock.create_clock(func(): events.append("new"))
	# Re-register canceller before the target to test invalidation.
	clock.remove_clock(cancelled)
	var cancel := clock.create_clock(func():
		cancelled.stop()
		new_clock.start(0.01)
		events.append("cancel")
	)
	cancelled = clock.create_clock(func(): events.append("cancelled"))
	# The lambda captures the original cancelled object by value; instead
	# exercise cancellation of a later clock through a shared holder.
	clock.remove_clock(cancel)
	clock.remove_clock(cancelled)
	var holder := {}
	var controller := clock.create_clock(func():
		holder["target"].stop()
		new_clock.start(0.01)
		events.append("cancel")
	)
	holder["target"] = clock.create_clock(func(): events.append("cancelled"))
	controller.start(0.01)
	holder["target"].start(0.01)
	clock.begin_tick()
	clock.dispatch(0.02)
	_check(events[-1] == "cancel" and not events.has("cancelled") and not events.has("new"), "Cancelled and newly started events do not dispatch")
	clock.begin_tick()
	clock.dispatch(0.02)
	_check(events[-1] == "new", "Newly started event fires on next tick")
	print("Virtual combat clock failures: ", failed)
	quit(0 if failed == 0 else 1)
