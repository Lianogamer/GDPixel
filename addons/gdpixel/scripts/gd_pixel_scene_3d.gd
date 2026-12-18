@tool
class_name GDPixelScene3D
extends SubViewportContainer

## Megabonk-style 3D pixelation container.
## Renders 3D content at low resolution and upscales with nearest-neighbor filtering.
##
## Fast setup:
##   1. Add this node and make it Full Rect (or any size).
##   2. Add your Camera3D, lights, and 3D objects as children.
##      (At runtime they are moved into the internal SubViewport automatically.)
##   3. Set pixel_size (3-6 gives a strong Megabonk look).
##
## Manual setup:
##   - Add a SubViewport child named "PixelViewport" and put content inside it.

## Pixel block size. Higher = chunkier pixels. (Used when fixed_height is 0.)
@export_range(1, 32, 1) var pixel_size: int = 4:
	set(v):
		pixel_size = maxi(v, 1)
		_apply_fixed_size()

## Use nearest-neighbor filtering for crisp pixels.
@export var nearest_filter: bool = true:
	set(v):
		nearest_filter = v
		_apply_filter()

## Disable 3D antialiasing inside the pixel viewport (recommended).
@export var disable_3d_antialiasing: bool = true:
	set(v):
		disable_3d_antialiasing = v
		_apply_viewport_settings()

## Transparent background for the pixel viewport.
@export var transparent_bg: bool = false:
	set(v):
		transparent_bg = v
		_apply_viewport_settings()

## Optional: render at a fixed height (0 = use container size / pixel_size).
@export_range(0, 2160, 1) var fixed_height: int = 0:
	set(v):
		fixed_height = maxi(v, 0)
		_apply_fixed_size()

## Optional: own World3D so this viewport doesn't share with the main scene.
@export var use_own_world_3d: bool = false:
	set(v):
		use_own_world_3d = v
		_apply_viewport_settings()

## Update mode for the internal viewport.
@export_enum("Always", "When Visible", "Never") var update_mode: int = 0:
	set(v):
		update_mode = v
		_apply_viewport_settings()

var _viewport: SubViewport
var _own_world: World3D


func _init() -> void:
	stretch = true
	stretch_shrink = pixel_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_ensure_viewport()
	_move_runtime_children()
	stretch_shrink = pixel_size
	_apply_filter()
	_apply_viewport_settings()
	_apply_fixed_size()
	resized.connect(_apply_fixed_size)


func _ensure_viewport() -> void:
	_viewport = get_node_or_null("PixelViewport") as SubViewport
	if _viewport == null:
		for child in get_children():
			if child is SubViewport:
				_viewport = child as SubViewport
				break
	if _viewport == null:
		_viewport = SubViewport.new()
		_viewport.name = "PixelViewport"
		add_child(_viewport)
		if Engine.is_editor_hint() and owner != null:
			_viewport.owner = owner


func _move_runtime_children() -> void:
	if Engine.is_editor_hint():
		return
	for child in get_children():
		if child == _viewport or child is SubViewport:
			continue
		child.reparent(_viewport)


func _apply_filter() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if nearest_filter else CanvasItem.TEXTURE_FILTER_LINEAR
	if _viewport != null:
		_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST if nearest_filter else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR


func _apply_viewport_settings() -> void:
	if _viewport == null:
		return
	_viewport.transparent_bg = transparent_bg
	_viewport.handle_input_locally = false

	match update_mode:
		0:
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		1:
			_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		2:
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

	if disable_3d_antialiasing:
		_viewport.msaa_3d = Viewport.MSAA_DISABLED
		_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_viewport.use_taa = false
	else:
		# Leave defaults; user can configure manually on the SubViewport.
		pass

	if use_own_world_3d:
		if _own_world == null:
			_own_world = World3D.new()
		_viewport.world_3d = _own_world
	else:
		# Only clear if we were the ones who set it.
		if _viewport.world_3d == _own_world:
			_viewport.world_3d = null


func _apply_fixed_size() -> void:
	if _viewport == null:
		return
	stretch = true
	if fixed_height <= 0:
		# SubViewportContainer manages viewport size from container size / stretch_shrink.
		stretch_shrink = maxi(pixel_size, 1)
		return
	# Fixed-height mode: derive an integer shrink factor from the desired height.
	var base_size := size
	if base_size.y <= 0.0:
		base_size = get_viewport_rect().size
	var shrink := maxi(int(round(base_size.y / float(fixed_height))), 1)
	stretch_shrink = shrink


## Returns the internal SubViewport.
func get_pixel_viewport() -> SubViewport:
	_ensure_viewport()
	return _viewport


## Add a node into the pixelated 3D viewport.
func add_to_pixel_world(node: Node) -> void:
	_ensure_viewport()
	_viewport.add_child(node)
