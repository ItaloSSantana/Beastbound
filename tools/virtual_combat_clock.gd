extends RefCounted
# Experimental Balance Lab clock, not used by the normal game.
# Normal dispatch remains one fixed logical tick. Fast mode may batch only
# explicitly proven quiet intervals without expiring any clock.
# Model idle Timer: strict negative boundary, retain periodic overrun, at most
# one timeout per clock per tick; newly activated clocks wait for next tick.
class Clock extends RefCounted:
	var wait_time := 1.0
	var one_shot := true
	var paused := false
	var remaining := 0.0
	var running := false
	var generation := 0
	var callback: Callable
	var time_left: float:
		get:
			return maxf(0.0, remaining) if running else 0.0

	func start(duration: float = -1.0) -> void:
		if duration > 0.0:
			wait_time = duration
		remaining = wait_time
		running = true
		generation += 1

	# Adopt an already-running native countdown without resetting its period.
	func restore_remaining(value: float) -> void:
		remaining = value
		running = true
		generation += 1

	func stop() -> void:
		running = false
		remaining = 0.0
		generation += 1

	func is_stopped() -> bool:
		return not running

var _clocks: Array[Clock] = []
var _eligible: Array[Clock] = []
var _generations: Array[int] = []
var ticks := 0
var dispatched := 0

func create_clock(callback: Callable, one_shot: bool = true) -> Clock:
	var clock := Clock.new()
	clock.callback = callback
	clock.one_shot = one_shot
	_clocks.append(clock)
	return clock

func remove_clock(clock: Clock) -> void:
	clock.stop()
	_clocks.erase(clock)

# Return a conservative horizon of ticks that cannot dispatch callbacks.
# Repeat subtraction rather than multiplying delta, preserving Timer rounding.
func quiet_horizon(limit: int, delta: float) -> int:
	var safe := maxi(0, limit)
	for clock in _clocks:
		if not clock.running or clock.paused:
			continue
		var remaining := clock.remaining
		var count := 0
		while count < safe:
			remaining -= delta
			if remaining < 0.0:
				break
			count += 1
		safe = count
		if safe == 0:
			break
	return safe

# Only valid immediately after quiet_horizon, with no intervening callbacks.
func advance_quiet(count: int, delta: float) -> void:
	for clock in _clocks:
		if clock.running and not clock.paused:
			for step in range(count):
				clock.remaining -= delta
	ticks += count

func begin_tick() -> void:
	_eligible.clear()
	_generations.clear()
	for clock in _clocks:
		if clock.running and not clock.paused:
			_eligible.append(clock)
			_generations.append(clock.generation)
	ticks += 1

func dispatch(delta: float) -> void:
	# Stable registration order corresponds to persistent wave, encounter,
	# victory clocks and then attack clocks in creation order. A callback
	# can stop, restart or replace any later entry safely.
	for index in range(_eligible.size()):
		var clock := _eligible[index]
		if not clock.running or clock.paused or clock.generation != _generations[index]:
			continue
		clock.remaining -= delta
		if clock.remaining < 0.0:
			if clock.one_shot:
				clock.stop()
			else:
				clock.remaining += clock.wait_time
			dispatched += 1
			clock.callback.call()
	_eligible.clear()
	_generations.clear()
