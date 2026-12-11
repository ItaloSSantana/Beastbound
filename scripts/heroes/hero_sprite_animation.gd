extends AnimatedSprite2D
## Visual clock only. The global combat manager remains authoritative for damage.
const FRAME_COUNT := 16
const FPS := 12.0
const IMPACT_FRAME := 7 # eighth frame, maximum spear extension
const CELL := Vector2i(352, 160)
const FOOT_ANCHOR := Vector2(100, 148)

var _walk_frame_count := FRAME_COUNT
var _attack_frame_count := FRAME_COUNT
var _impact_frame := IMPACT_FRAME
var _has_attack := true
var _walk_time := 0.0
var _recovery := -1.0
var _attack_duration := float(FRAME_COUNT) / FPS
var _alive := true
var _idle_body_size := Vector2.ZERO

func setup(walk_sheet: Texture2D, attack_sheet: Texture2D, area: Vector2) -> void:
	_walk_frame_count = FRAME_COUNT
	_attack_frame_count = FRAME_COUNT
	_impact_frame = IMPACT_FRAME
	_has_attack = true
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_atlas(frames, &"walk", walk_sheet, true, CELL, FRAME_COUNT)
	_add_atlas(frames, &"attack", attack_sheet, false, CELL, FRAME_COUNT)
	_finish_setup(frames, area, FOOT_ANCHOR, 136.0, 0.92)

func setup_walk_only(walk_sheet: Texture2D, area: Vector2, count: int, anchor: Vector2, visible_height: float, relative_height: float, cell: Vector2i = Vector2i(256, 256)) -> void:
	_walk_frame_count = count
	_has_attack = false
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_atlas(frames, &"walk", walk_sheet, true, cell, count)
	_finish_setup(frames, area, anchor, visible_height, relative_height)

func add_attack_atlas(attack_sheet: Texture2D, cell: Vector2i, count: int, impact_frame: int) -> void:
	if attack_sheet == null or count < 2 or impact_frame < 1 or impact_frame >= count:
		return
	if sprite_frames.has_animation(&"attack"):
		sprite_frames.remove_animation(&"attack")
	_add_atlas(sprite_frames, &"attack", attack_sheet, false, cell, count)
	_attack_frame_count = count
	_impact_frame = impact_frame
	_has_attack = true
	reset_pose()

func _finish_setup(frames: SpriteFrames, area: Vector2, anchor: Vector2, visible_height: float, relative_height: float) -> void:
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", FPS)
	frames.add_frame(&"idle", frames.get_frame_texture(&"walk", 0))
	sprite_frames = frames
	centered = false
	offset = -anchor
	position = Vector2(area.x * 0.5, area.y * 0.96)
	_idle_body_size = Vector2(area.x * 0.86, area.y * relative_height)
	scale = Vector2.ONE * (area.y * relative_height / visible_height)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	reset_pose()

# Stable approximate body bounds in the parent TextureRect coordinates.
# Exclude transparent atlas padding and extended attack weapons.
func enlarge_presentation(factor: float) -> void:
	scale *= factor
	_idle_body_size *= factor

func get_idle_body_rect() -> Rect2:
	return Rect2(position - Vector2(_idle_body_size.x * 0.5, _idle_body_size.y), _idle_body_size)

func _add_atlas(frames: SpriteFrames, key: StringName, sheet: Texture2D, loop: bool, cell: Vector2i, count: int) -> void:
	frames.add_animation(key)
	frames.set_animation_loop(key, loop)
	frames.set_animation_speed(key, FPS)
	for index in count:
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		tile.region = Rect2(Vector2((index % 4) * cell.x, floori(float(index) / 4.0) * cell.y), Vector2(cell))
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
	if not _alive or not _has_attack:
		return
	_attack_duration = _duration(interval)
	_recovery = 0.0
	_show(&"attack", _impact_frame)

func advance(delta: float, state: StringName, timing: Vector2) -> void:
	if not _alive:
		return
	if state == &"walking":
		_recovery = -1.0
		_walk_time += delta
		_show(&"walk", int(_walk_time * FPS) % _walk_frame_count)
		return
	if state == &"defeat" or state == &"encounter":
		reset_pose()
		return
	if not _has_attack:
		_show(&"idle", 0)
		return
	if _recovery >= 0.0:
		_recovery += delta
		var recovery_frame := _impact_frame + int(_recovery * _attack_frame_count / _attack_duration)
		if recovery_frame < _attack_frame_count:
			_show(&"attack", recovery_frame)
			return
		_recovery = -1.0
	if state == &"combat" and timing.x > 0.0 and timing.y > 0.0:
		var duration := _duration(timing.x)
		var step := duration / _attack_frame_count
		var windup := _impact_frame * step
		if timing.y <= windup:
			_show(&"attack", clampi(_impact_frame - ceili(timing.y / step), 0, _impact_frame - 1))
			return
	_show(&"idle", 0)

func _duration(interval: float) -> float:
	return minf(float(_attack_frame_count) / FPS, maxf(0.1, interval))

func _show(key: StringName, index: int) -> void:
	if animation != key:
		animation = key
	frame = index
