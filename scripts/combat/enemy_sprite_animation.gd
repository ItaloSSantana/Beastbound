extends AnimatedSprite2D
# Presentation-only animation; combat manager still owns damage and timing.
const FPS := 12.0
const DEATH_DURATION := 0.60
const DEATH_FADE_START := 0.32
const CELL := Vector2i(128, 160)
static var _frame_cache: Dictionary = {}
var _elapsed := 0.0
var _alive := true
var _body_size := Vector2.ZERO
var _action: StringName = &""
var _hover_height := 0.0
var _hover_amplitude := 0.0
var _hover_time := 0.0
var _base_offset := Vector2(-64, -147)

func setup(sheet: Texture2D, area: Vector2, hover_height: float = 0.0, hover_amplitude: float = 0.0, visual_scale: float = 1.0, max_cell_width: float = 0.0) -> void:
	_hover_height = maxf(0.0, hover_height)
	_hover_amplitude = maxf(0.0, hover_amplitude)
	var wide_atlas := sheet.get_size() == Vector2(2304, 960)
	_base_offset = Vector2(-96, -179) if wide_atlas else Vector2(-64, -147)
	sprite_frames = _frames_for(sheet)
	centered = false
	offset = _base_offset
	position = Vector2(area.x * 0.5, area.y * 0.96)
	var factor := minf(area.x / 108.0, area.y / 88.0)
	scale = Vector2.ONE * factor * visual_scale * (0.74 if wide_atlas else 1.0)
	# Keep the ground contact and horizontal center stable while enlarging art.
	position.y -= 13.0 * factor * (visual_scale - 1.0)
	_body_size = Vector2(100, 80) * factor * visual_scale
	if max_cell_width > 0.0:
		var cell_width := 192.0 if wide_atlas else 128.0
		var fitted := minf(scale.x, max_cell_width / cell_width)
		scale = Vector2.ONE * fitted
		position.y = area.y * 0.96 - 13.0 * (fitted - factor)
		_body_size = Vector2(176, 166) * fitted
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	reset_pose()

static func _frames_for(sheet: Texture2D) -> SpriteFrames:
	var cache_key := sheet.get_instance_id()
	if _frame_cache.has(cache_key):
		return _frame_cache[cache_key] as SpriteFrames
	var cell := Vector2i(192, 192) if sheet.get_size() == Vector2(2304, 960) else CELL
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var keys := [&"idle", &"walk", &"attack", &"hit", &"die"]
	for row in range(keys.size()):
		var key: StringName = keys[row]
		frames.add_animation(key)
		frames.set_animation_speed(key, FPS)
		frames.set_animation_loop(key, row < 2)
		for column in range(12):
			var tile := AtlasTexture.new()
			tile.atlas = sheet
			tile.region = Rect2(Vector2(column * cell.x, row * cell.y), Vector2(cell))
			tile.filter_clip = true
			frames.add_frame(key, tile)
	_frame_cache[cache_key] = frames
	return frames

func get_idle_body_rect() -> Rect2:
	return Rect2(position - Vector2(_body_size.x * 0.5, _body_size.y), _body_size)

func reset_pose() -> void:
	_hover_time = 0.0
	_update_hover(0.0)
	_elapsed = 0.0
	_action = &""
	modulate.a = 1.0 if _alive else 0.0
	_show(&"idle", 0)

func set_alive(alive: bool) -> void:
	if _alive == alive:
		return
	_alive = alive
	if alive:
		reset_pose()
	else:
		modulate.a = 1.0
		_begin(&"die")

func impact(_interval: float) -> void:
	if _alive:
		_begin(&"attack")

func hit() -> void:
	if _alive and _action != &"attack":
		_begin(&"hit")

func _begin(key: StringName) -> void:
	_action = key
	_elapsed = 0.0
	_show(key, 0)

func advance(delta: float, state: StringName, _timing: Vector2) -> void:
	if not _alive and _action != &"die":
		return
	_update_hover(delta)
	if not _action.is_empty():
		_elapsed += delta
		var duration := DEATH_DURATION if _action == &"die" else 1.0
		var index := mini(11, int(_elapsed * 12.0 / duration))
		_show(_action, index)
		if _action == &"die":
			modulate.a = 1.0 - smoothstep(DEATH_FADE_START, DEATH_DURATION, _elapsed)
			if _elapsed >= duration:
				modulate.a = 0.0
				_action = &""
			return
		if _elapsed >= duration:
			_action = &""
			_elapsed = 0.0
		return
	var key: StringName = &"walk" if state == &"encounter" else &"idle"
	if animation != key:
		_elapsed = 0.0
	_elapsed += delta
	_show(key, int(_elapsed * FPS) % 12)

# Only the rendered texture moves; actor position, shadow and hitbox stay grounded.
func _update_hover(delta: float) -> void:
	if _hover_height <= 0.0 and _hover_amplitude <= 0.0:
		return
	_hover_time = fposmod(_hover_time + delta, 2.0)
	var lift := _hover_height + sin(_hover_time * TAU / 2.0) * _hover_amplitude
	offset = _base_offset - Vector2(0.0, lift / maxf(scale.y, 0.001))

func _show(key: StringName, index: int) -> void:
	if animation != key:
		animation = key
	frame = index
