extends Control
## The panorama, ground and foreground vegetation are clipped to the arena.
## The full-screen Adventure backdrop remains independent.

const UI = preload("res://scripts/ui/figma_adventure_ui.gd")
const PANORAMA = preload("res://scenario/emerald_forest/combat_panorama.png")
const GROUND = preload("res://scenario/emerald_forest/terrain.webp")
const EDGE_SHADER = preload("res://scripts/exploration/scenery_edges.gdshader")
const PANORAMA_SPEED := 24.0
const FOLIAGE_SPEED := 48.0
const GROUND_SPEED := 64.0
const CONTACT := 0.22

var _panorama: Array[TextureRect] = []
var _ground: Array[TextureRect] = []
var _foliage: Array[TextureRect] = []
var _panorama_width := 1.0
var _panorama_phase := 0.0
var _ground_width := 1.0
var _foliage_width := 1.0
var _foliage_phase := 0.0
var _ground_phase := 0.0
var _outline: Panel
var _mask: Panel

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	# Clip the artwork to the same rounded rectangle as the Figma frame.
	_mask = Panel.new()
	_mask.name = "ArenaMask"
	_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask_style := StyleBoxFlat.new()
	mask_style.bg_color = Color.WHITE
	mask_style.corner_detail = 16
	_mask.add_theme_stylebox_override("panel", mask_style)
	_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(_mask)
	_panorama = _tiles("Panorama")
	_foliage = _tiles("Foliage")
	_ground = _tiles("Ground")
	_outline = Panel.new()
	_outline.name = "CombatBoundary"
	_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := StyleBoxFlat.new()
	border.bg_color = Color(0.039216, 0.129412, 0.168627, 0.35)
	border.border_color = Color(0.352941, 0.709804, 0.682353, 0.40)
	border.set_border_width_all(2)
	border.corner_detail = 16
	_outline.add_theme_stylebox_override("panel", border)
	add_child(_outline)

func _tiles(prefix: String) -> Array[TextureRect]:
	var result: Array[TextureRect] = []
	for i in range(2):
		var tile := TextureRect.new()
		tile.name = "%s%d" % [prefix, i]
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_SCALE
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tile.flip_h = i == 1
		_mask.add_child(tile)
		result.append(tile)
	return result

# Returns the local combat contact line in viewport coordinates.
func layout(view: Vector2, combat_origin_y: float, safe_top: float, safe_bottom: float) -> float:
	if view.x <= 0 or view.y <= safe_top + safe_bottom or _ground.is_empty():
		return -1.0
	var metrics := UI.metrics(view, safe_top, safe_bottom)
	var sy := metrics.y * UI.VERTICAL_RATIO
	var top := safe_top + UI.ARENA_TOP * sy
	var hero_top := view.y - safe_bottom - (884.5 - UI.ARENA_HERO_Y) * sy
	var bottom := view.y - safe_bottom - (884.5 - UI.ARENA_BOTTOM) * sy
	if bottom <= top or hero_top <= top:
		return -1.0
	position = Vector2(metrics.x + UI.ARENA_X * metrics.y, top - combat_origin_y)
	size = Vector2(UI.ARENA_WIDTH * metrics.y, bottom - top)
	# Figma's frame uses different horizontal and vertical scales in the HUD.
	# Scale the mask and outline together to preserve its corner proportions.
	var mask_scale := metrics.y / sy
	var mask_size := Vector2(size.x / mask_scale, size.y)
	_mask.position = Vector2.ZERO
	_mask.scale = Vector2(mask_scale, 1.0)
	_mask.size = mask_size
	var mask_style := _mask.get_theme_stylebox("panel") as StyleBoxFlat
	mask_style.set_corner_radius_all(roundi(UI.ARENA_RADIUS * sy))
	_outline.position = Vector2.ZERO
	_outline.scale = Vector2(mask_scale, 1.0)
	_outline.size = mask_size
	var outline_style := _outline.get_theme_stylebox("panel") as StyleBoxFlat
	outline_style.set_corner_radius_all(roundi(UI.ARENA_RADIUS * sy))
	outline_style.set_border_width_all(maxi(1, roundi(2.0 * sy)))
	# Fit the illustrated panorama without distorting it. Mirrored pairs
	# continue at the same edge pixels even when the camera travels far.
	_panorama_width = maxf(mask_size.x, size.y * float(PANORAMA.get_width()) / PANORAMA.get_height() / mask_scale)
	_panorama_phase = (_panorama_width - mask_size.x) * 0.5
	for tile in _panorama:
		tile.texture = PANORAMA
		tile.size = Vector2(_panorama_width, size.y)
		tile.position.y = 0
	var contact_y := top + (hero_top - top) * 0.72
	var ground_height := (bottom - contact_y) / (1.0 - CONTACT)
	_ground_width = maxf(mask_size.x, ground_height * float(GROUND.get_width()) / GROUND.get_height() / mask_scale)
	_ground_phase = (_ground_width - mask_size.x) * 0.5
	# A strip of the original painted vegetation softens the transition
	# between the distant forest and the dirt path.
	var foliage_crop := AtlasTexture.new()
	foliage_crop.atlas = GROUND
	foliage_crop.region = Rect2(0, GROUND.get_height() * 0.62, GROUND.get_width(), GROUND.get_height() * 0.38)
	foliage_crop.filter_clip = true
	var foliage_height := ground_height * 0.36
	_foliage_width = maxf(mask_size.x, foliage_height * foliage_crop.get_width() / float(foliage_crop.get_height()) / mask_scale)
	_foliage_phase = (_foliage_width - mask_size.x) * 0.5
	var foliage_material := _edge_material(foliage_height, foliage_height * 0.30, foliage_height * 0.30)
	for tile in _foliage:
		tile.texture = foliage_crop
		tile.size = Vector2(_foliage_width, foliage_height)
		tile.position.y = bottom - ground_height - top - foliage_height * 0.65
		tile.material = foliage_material
	var ground_material := _edge_material(ground_height, ground_height * 0.26, 0.0)
	for tile in _ground:
		tile.texture = GROUND
		tile.size = Vector2(_ground_width, ground_height)
		tile.position.y = bottom - ground_height - top
		tile.material = ground_material
	set_motion(0, 0, 0)
	return contact_y

func _edge_material(height: float, top_fade: float, bottom_fade: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = EDGE_SHADER
	material.set_shader_parameter("height_px", height)
	material.set_shader_parameter("top_fade", top_fade)
	material.set_shader_parameter("bottom_fade", bottom_fade)
	return material

func set_motion(progress: float, camera_travel: float, camera_offset: float) -> void:
	_place(_panorama, _panorama_width, _panorama_phase + progress * PANORAMA_SPEED + (camera_travel + camera_offset) * 0.32)
	_place(_foliage, _foliage_width, _foliage_phase + progress * FOLIAGE_SPEED + (camera_travel + camera_offset) * 0.65)
	_place(_ground, _ground_width, _ground_phase + progress * GROUND_SPEED + camera_travel + camera_offset)

func _place(tiles: Array[TextureRect], width: float, distance: float) -> void:
	if tiles.size() != 2 or width <= 0:
		return
	var offset := fposmod(distance, width * 2.0)
	if offset < width:
		tiles[0].position.x = -offset
		tiles[1].position.x = width - offset
	else:
		tiles[1].position.x = -(offset - width)
		tiles[0].position.x = tiles[1].position.x + width
