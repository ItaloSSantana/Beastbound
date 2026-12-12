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
	var multi := Scheduler.new()
	var early := multi.create_clock(func(): events.append("early"))
	var late := multi.create_clock(func(): events.append("late"))
	early.start(0.25)
	late.start(0.5)
	_check(multi.quiet_horizon(10, 0.125) == 2, "Earliest active clock bounds all batched ticks")
	multi.advance_quiet(2, 0.125)
	_check(early.time_left == 0.0 and late.time_left == 0.25, "Batch advances every active clock")
	multi.begin_tick()
	multi.dispatch(0.125)
	_check(events[-1] == "early" and late.time_left == 0.125, "Early expiry leaves later clock synchronized")
	late.paused = true
	_check(multi.quiet_horizon(5, 0.125) == 5, "Paused clock does not constrain horizon")
	multi.advance_quiet(5, 0.125)
	_check(late.time_left == 0.125, "Paused clock remains unchanged during batch")
	_test_quiet_horizon_equivalence()
	print("Virtual combat clock failures: ", failed)
	quit(0 if failed == 0 else 1)

# Compare against the original per-clock horizon algorithm, including
# fractional 30 Hz boundaries, negative periodic overrun and inactive clocks.
func _test_quiet_horizon_equivalence() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3515
	var delta := 1.0 / 30.0
	for trial in range(256):
		var scheduler := Scheduler.new()
		var limits := [0, 1, 4, 17, 30]
		var limit: int = limits[trial % limits.size()]
		var clocks: Array = []
		for index in range(8):
			var timer := scheduler.create_clock(func(): pass)
			var remaining := float(rng.randi_range(0, 60)) * delta
			if index % 3 == 0:
				remaining += float(rng.randi_range(-1, 1)) * 0.0000000000000001
			timer.restore_remaining(remaining)
			timer.paused = rng.randi_range(0, 4) == 0
			if rng.randi_range(0, 4) == 0:
				timer.stop()
			clocks.append(timer)
		var expected := limit
		for timer in clocks:
			if not timer.running or timer.paused:
				continue
			var remaining: float = timer.remaining
			var count := 0
			while count < expected:
				remaining -= delta
				if remaining < 0.0:
					break
				count += 1
			expected = count
		var actual := scheduler.quiet_horizon(limit, delta)
		_check(actual == expected, "Quiet horizon matches reference trial %d" % trial)
		if actual != expected:
			continue
		var expected_remaining: Array[float] = []
		for timer in clocks:
			var remaining: float = timer.remaining
			if timer.running and not timer.paused:
				for step in range(expected):
					remaining -= delta
			expected_remaining.append(remaining)
		scheduler.advance_quiet(actual, delta)
		for index in range(clocks.size()):
			_check(clocks[index].remaining == expected_remaining[index], "Exact batched countdown trial %d clock %d" % [trial, index])
		_check(scheduler.ticks == expected and scheduler.dispatched == 0, "Quiet batch accounting trial %d" % trial)
