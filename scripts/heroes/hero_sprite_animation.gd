extends AnimatedSprite2D
## Visual clock only. The global combat manager remains authoritative for damage.
const FRAME_COUNT := 16
const FPS := 12.0
const IMPACT_FRAME := 7 # eighth frame, maximum spear extension
const CELL := Vector2i(352, 160)
const FOOT_ANCHOR := Vector2(100, 148)

var _walk_time := 0.0
var _recovery := -1.0
var _attack_duration := float(FRAME_COUNT) / FPS
var _alive := true

func setup(walk_sheet: Texture2D, attack_sheet: Texture2D, area: Vector2) -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_atlas(frames, &"walk", walk_sheet, true)
	_add_atlas(frames, &"attack", attack_sheet, false)
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", FPS)
	frames.add_frame(&"idle", frames.get_frame_texture(&"walk", 0))
	sprite_frames = frames
	centered = false
	offset = -FOOT_ANCHOR
	position = Vector2(area.x * 0.5, area.y * 0.96)
	scale = Vector2.ONE * (area.y * 0.92 / 136.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	reset_pose()

func _add_atlas(frames: SpriteFrames, key: StringName, sheet: Texture2D, loop: bool) -> void:
	frames.add_animation(key)
	frames.set_animation_loop(key, loop)
	frames.set_animation_speed(key, FPS)
	for index in FRAME_COUNT:
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		tile.region = Rect2(Vector2((index % 4) * CELL.x, floori(float(index) / 4.0) * CELL.y), Vector2(CELL))
		tile.filter_clip = true
		frames.add_frame(key, tile)

func reset_pose() -> void:
	_walk_time = 0.0
	_recovery = -1.0
	_show(&"idle", 0)

func set_alive(alive: bool) -> void:
	_alive = alive
	if not alive:
		reset_pose()

func impact(interval: float) -> void:
	if not _alive:
		return
	_attack_duration = _duration(interval)
	_recovery = 0.0
	_show(&"attack", IMPACT_FRAME)

func advance(delta: float, state: StringName, timing: Vector2) -> void:
	if not _alive:
		return
	if state == &"walking":
		_recovery = -1.0
		_walk_time += delta
		_show(&"walk", int(_walk_time * FPS) % FRAME_COUNT)
		return
	if state == &"defeat" or state == &"encounter":
		reset_pose()
		return
	if _recovery >= 0.0:
		_recovery += delta
		var recovery_frame := IMPACT_FRAME + int(_recovery * FRAME_COUNT / _attack_duration)
		if recovery_frame < FRAME_COUNT:
			_show(&"attack", recovery_frame)
			return
		_recovery = -1.0
	if state == &"combat" and timing.x > 0.0 and timing.y > 0.0:
		var duration := _duration(timing.x)
		var step := duration / FRAME_COUNT
		var windup := IMPACT_FRAME * step
		if timing.y <= windup:
			_show(&"attack", clampi(IMPACT_FRAME - ceili(timing.y / step), 0, IMPACT_FRAME - 1))
			return
	_show(&"idle", 0)

func _duration(interval: float) -> float:
	return minf(float(FRAME_COUNT) / FPS, maxf(0.1, interval))

func _show(key: StringName, index: int) -> void:
	if animation != key:
		animation = key
	frame = index
