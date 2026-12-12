extends Node

signal wave_started(wave_number: int, total_waves: int, enemies: Array)
signal campaign_completed

const MIN_WAVES := 10
const MAX_PHASE_WAVES := 20
const DEFAULT_WAVES := 15
const FIRST_WAVE_DELAY := 1.8
const NEXT_WAVE_DELAY := 1.1
const EnemyCatalogScript = preload("res://scripts/combat/enemy_catalog.gd")

var _chapter := 1
var _phase := 1
var _difficulty: StringName = &"normal"
var current_wave := 0
var _total_waves := DEFAULT_WAVES
var _stopped := false
var _paused := false
var _transition_pending := false
var _next_wave_timer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_next_wave_timer = Timer.new()
	_next_wave_timer.name = "NextWaveTimer"
	_next_wave_timer.one_shot = true
	_next_wave_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_next_wave_timer.wait_time = NEXT_WAVE_DELAY
	add_child(_next_wave_timer)
	_next_wave_timer.timeout.connect(_start_next_wave)

# Called only by the isolated lab during initial walking, while paused.
# Preserve the original interval separately from the remaining countdown.
func enable_lab_virtual_clock(clock) -> bool:
	if not _paused or _stopped or current_wave != 0 or not _transition_pending or _next_wave_timer.is_stopped():
		return false
	var remaining: float = _next_wave_timer.time_left
	var interval: float = _next_wave_timer.wait_time
	if remaining <= 0.0:
		return false
	_next_wave_timer.stop()
	_next_wave_timer.free()
	_next_wave_timer = clock.create_clock(_start_next_wave)
	_next_wave_timer.wait_time = interval
	_next_wave_timer.restore_remaining(remaining)
	_next_wave_timer.paused = _paused
	return true

func configure(total_waves: int, chapter: int = 1, phase: int = 1, difficulty: StringName = &"normal") -> void:
	_chapter = chapter
	_phase = phase
	_difficulty = difficulty
	_total_waves = 1 if phase == 10 else clampi(total_waves, MIN_WAVES, MAX_PHASE_WAVES)

func get_total_waves() -> int:
	return _total_waves

func begin_run() -> void:
	_next_wave_timer.stop()
	_stopped = false
	_transition_pending = true
	current_wave = 0
	_next_wave_timer.start(FIRST_WAVE_DELAY)
	_next_wave_timer.paused = _paused

func restore_run(wave_number: int, current_enemies: Array, transition_pending: bool, transition_time_left: float) -> void:
	_next_wave_timer.stop()
	_stopped = false
	current_wave = clampi(wave_number, 0, _total_waves)
	_transition_pending = transition_pending
	if _transition_pending:
		_next_wave_timer.start(maxf(0.001, transition_time_left))
		_next_wave_timer.paused = _paused
	elif current_wave > 0:
		wave_started.emit(current_wave, _total_waves, current_enemies)
	else:
		_transition_pending = true
		_next_wave_timer.start(0.001)
		_next_wave_timer.paused = _paused

func set_paused(paused: bool) -> void:
	_paused = paused
	if is_instance_valid(_next_wave_timer):
		_next_wave_timer.paused = paused

func is_transition_pending() -> bool:
	return _transition_pending

func get_transition_time_left() -> float:
	return _next_wave_timer.time_left if is_instance_valid(_next_wave_timer) else 0.0

func complete_current_wave() -> void:
	if _stopped or _transition_pending:
		return
	_transition_pending = true
	if current_wave >= _total_waves:
		_stopped = true
		campaign_completed.emit()
		return
	_next_wave_timer.start()
	_next_wave_timer.paused = _paused

func stop() -> void:
	_stopped = true
	_transition_pending = false
	if is_instance_valid(_next_wave_timer):
		_next_wave_timer.stop()

func _start_next_wave() -> void:
	if _stopped:
		return
	if current_wave >= _total_waves:
		_stopped = true
		campaign_completed.emit()
		return
	current_wave += 1
	_transition_pending = false
	var wave_enemies: Array = EnemyCatalogScript.create_wave(current_wave, _chapter, _phase, _difficulty)
	wave_started.emit(current_wave, _total_waves, wave_enemies)
