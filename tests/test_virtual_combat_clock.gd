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
	var new_clock := clock.create_clock(func(): events.append("new"))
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
	var periodic := clock.create_clock(func(): events.append("periodic"), false)
	periodic.start(0.25)
	clock.begin_tick()
	clock.dispatch(0.125)
	periodic.wait_time = 0.5
	_check(is_equal_approx(periodic.time_left, 0.125), "Changing wait time does not reset current period")
	clock.begin_tick()
	clock.dispatch(0.25)
	_check(events[-1] == "periodic" and is_equal_approx(periodic.time_left, 0.375), "Next period uses updated wait time and retains overrun")
	periodic.stop()
	periodic.start()
	_check(is_equal_approx(periodic.time_left, 0.5), "Restart uses current wait time")
	var migrated := clock.create_clock(func(): events.append("migrated"))
	migrated.wait_time = 1.8
	migrated.restore_remaining(0.125)
	_check(is_equal_approx(migrated.wait_time, 1.8) and is_equal_approx(migrated.time_left, 0.125), "Handoff preserves interval and remaining")
	clock.begin_tick()
	clock.dispatch(0.125)
	_check(not events.has("migrated"), "Migrated clock preserves expiry boundary")
	clock.begin_tick()
	clock.dispatch(0.01)
	_check(migrated.is_stopped() and events.has("migrated"), "Migrated clock dispatches at original deadline")
	var quiet := Scheduler.new()
	var quiet_timer := quiet.create_clock(func(): events.append("quiet_done"))
	quiet_timer.start(0.25)
	_check(quiet.quiet_horizon(10, 0.125) == 2, "Quiet horizon includes exact zero but not negative expiry")
	quiet.advance_quiet(2, 0.125)
	_check(quiet.ticks == 2 and quiet_timer.time_left == 0.0 and quiet_timer.running and not events.has("quiet_done"), "Quiet batch preserves countdown and tick accounting")
	quiet.begin_tick()
	quiet.dispatch(0.125)
	_check(events[-1] == "quiet_done" and quiet.dispatched == 1, "First tick after quiet horizon dispatches exactly once")
	print("Virtual combat clock failures: ", failed)
	quit(0 if failed == 0 else 1)
