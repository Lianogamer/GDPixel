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

@export_group("Post Process (optional)")
## Apply extra canvas post-process on the pixelated output (color steps, scanlines, palette).
@export var post_process: bool = false:
	set(v):
		post_process = v
		_apply_post_process()

@export_range(0, 256, 1) var color_steps: int = 0:
	set(v):
		color_steps = v
		_sync_post_process()

@export_range(0.0, 1.0, 0.01) var dither: float = 0.0:
	set(v):
		dither = v
		_sync_post_process()

@export_range(0.0, 3.0, 0.01) var contrast: float = 1.0:
	set(v):
		contrast = v
		_sync_post_process()

@export_range(-1.0, 1.0, 0.01) var brightness: float = 0.0:
	set(v):
		brightness = v
		_sync_post_process()

@export_range(0.0, 3.0, 0.01) var saturation: float = 1.0:
	set(v):
		saturation = v
		_sync_post_process()

@export_range(0.0, 1.0, 0.01) var scanline_strength: float = 0.0:
	set(v):
		scanline_strength = v
		_sync_post_process()

@export var palette_texture: Texture2D:
	set(v):
		palette_texture = v
		_sync_post_process()

@export_range(2, 256, 1) var palette_size: int = 16:
	set(v):
		palette_size = v
		_sync_post_process()

## 0 = luminance, 1 = nearest RGB.
@export_enum("Luminance", "Nearest RGB") var palette_mode: int = 0:
	set(v):
		palette_mode = v
		_sync_post_process()

@export_group("Drawn Filter")
@export var drawn_enabled: bool = false:
	set(v):
		drawn_enabled = v
		_apply_post_process()

## Sketch / Ink / Comic
@export_enum("Sketch", "Ink", "Comic", "Woodcut", "Chalk", "Mosaic", "Glass", "Pointillism", "Crayon", "Blueprint", "Risograph", "Stained Glass", "Halftone", "VHS", "Thermal", "Night Vision", "Game Boy", "Sepia", "Neon", "Pop Art", "Cross-stitch", "Knit", "Beads", "Quilt", "ASCII", "Jigsaw", "Lego", "Camo", "Tie-Dye", "Holographic", "Marble", "Wood Grain", "Rust", "Photocopy", "Dot Matrix", "Etching", "Clay", "Felt", "Paper Cutout", "Low Poly", "Mondrian", "Sticker", "Spray", "Glitch", "Punch Card", "Cardboard") var drawn_mode: int = 0:
	set(v):
		drawn_mode = v
		_sync_post_process()

@export_range(0.0, 2.0, 0.01) var drawn_strength: float = 1.0:
	set(v):
		drawn_strength = v
		_sync_post_process()

@export_range(0.0, 4.0, 0.01) var drawn_outline: float = 1.2:
	set(v):
		drawn_outline = v
		_sync_post_process()

@export_range(0.0, 2.0, 0.01) var drawn_hatch: float = 0.8:
	set(v):
		drawn_hatch = v
		_sync_post_process()

@export_range(1.0, 64.0, 0.5) var drawn_hatch_scale: float = 16.0:
	set(v):
		drawn_hatch_scale = v
		_sync_post_process()

@export_range(0.0, 1.0, 0.01) var drawn_paper: float = 0.15:
	set(v):
		drawn_paper = v
		_sync_post_process()

@export_range(0.0, 1.0, 0.01) var drawn_ink: float = 0.35:
	set(v):
		drawn_ink = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_edge_threshold: float = 0.15:
	set(v):
		drawn_edge_threshold = v
		_sync_post_process()
@export_range(0.0, 4.0, 0.05) var drawn_wobble: float = 0.6:
	set(v):
		drawn_wobble = v
		_sync_post_process()
@export_range(2, 12, 1) var drawn_comic_bands: int = 4:
	set(v):
		drawn_comic_bands = v
		_sync_post_process()
@export var drawn_mono: bool = false:
	set(v):
		drawn_mono = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_detail: float = 0.35:
	set(v):
		drawn_detail = v
		_sync_post_process()
@export_range(0.0, 3.0, 0.01) var drawn_contrast: float = 1.0:
	set(v):
		drawn_contrast = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_random: float = 0.45:
	set(v):
		drawn_random = v
		_sync_post_process()
@export_range(0.0, 999.0, 1.0) var drawn_seed: float = 0.0:
	set(v):
		drawn_seed = v
		_sync_post_process()

@export_group("Newspaper Filter")
@export var newspaper_enabled: bool = false:
	set(v):
		newspaper_enabled = v
		_apply_post_process()

@export_range(0.0, 2.0, 0.01) var newspaper_strength: float = 1.0:
	set(v):
		newspaper_strength = v
		_sync_post_process()

@export_range(1.0, 32.0, 0.5) var newspaper_scale: float = 7.5:
	set(v):
		newspaper_scale = v
		_sync_post_process()

@export_range(0.1, 4.0, 0.01) var newspaper_contrast: float = 1.15:
	set(v):
		newspaper_contrast = v
		_sync_post_process()

@export_range(0.0, 1.0, 0.01) var newspaper_mono: float = 1.0:
	set(v):
		newspaper_mono = v
		_sync_post_process()

@export_range(0.0, 1.0, 0.01) var newspaper_paper: float = 0.15:
	set(v):
		newspaper_paper = v
		_sync_post_process()
@export_range(0.0, 3.14159, 0.01) var newspaper_angle: float = 0.52:
	set(v):
		newspaper_angle = v
		_sync_post_process()
@export var newspaper_color: bool = false:
	set(v):
		newspaper_color = v
		_sync_post_process()
@export var newspaper_invert: bool = false:
	set(v):
		newspaper_invert = v
		_sync_post_process()
@export_range(0.01, 0.5, 0.01) var newspaper_dot_softness: float = 0.08:
	set(v):
		newspaper_dot_softness = v
		_sync_post_process()
@export_range(0.0, 2.0, 0.01) var newspaper_ink_strength: float = 1.0:
	set(v):
		newspaper_ink_strength = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var newspaper_background: float = 0.0:
	set(v):
		newspaper_background = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var newspaper_detail: float = 0.0:
	set(v):
		newspaper_detail = v
		_sync_post_process()

@export_group("Watercolor Filter")
@export var watercolor_enabled: bool = false:
	set(v):
		watercolor_enabled = v
		_apply_post_process()
@export_range(0.0, 2.0, 0.01) var watercolor_strength: float = 1.0:
	set(v):
		watercolor_strength = v
		_sync_post_process()
@export_range(0.0, 8.0, 0.1) var watercolor_bleed: float = 3.0:
	set(v):
		watercolor_bleed = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var watercolor_paper: float = 0.35:
	set(v):
		watercolor_paper = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var watercolor_grain: float = 0.08:
	set(v):
		watercolor_grain = v
		_sync_post_process()
@export_range(0.0, 2.0, 0.01) var watercolor_edge: float = 0.6:
	set(v):
		watercolor_edge = v
		_sync_post_process()
@export_range(0.0, 3.0, 0.01) var watercolor_saturation: float = 1.22:
	set(v):
		watercolor_saturation = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var watercolor_detail: float = 0.30:
	set(v):
		watercolor_detail = v
		_sync_post_process()
@export_range(-0.5, 0.5, 0.01) var watercolor_lighten: float = 0.04:
	set(v):
		watercolor_lighten = v
		_sync_post_process()

const SHADER_CANVAS: Shader = preload("res://addons/gdpixel/shaders/pixelate_canvas_item.gdshader")

var _viewport: SubViewport
var _own_world: World3D
var _post_material: ShaderMaterial


@export_group("CRT / VFX")
@export var crt_enabled: bool = false:
	set(v):
		crt_enabled = v
		_sync_post_process()
@export_range(0.0, 2.0, 0.01) var crt_strength: float = 1.0:
	set(v):
		crt_strength = v
		_sync_post_process()
@export_range(0.0, 10.0, 0.1) var crt_chromatic: float = 1.5:
	set(v):
		crt_chromatic = v
		_sync_post_process()
@export_range(0.0, 2.0, 0.01) var crt_vignette: float = 0.35:
	set(v):
		crt_vignette = v
		_sync_post_process()
@export_range(0.0, 1.0, 0.01) var crt_noise: float = 0.05:
	set(v):
		crt_noise = v
		_sync_post_process()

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
	_apply_post_process()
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


func _apply_post_process() -> void:
	if not post_process and not drawn_enabled and not newspaper_enabled and not watercolor_enabled and not crt_enabled:
		material = null
		_post_material = null
		return
	if _post_material == null:
		_post_material = ShaderMaterial.new()
		_post_material.shader = SHADER_CANVAS
	material = _post_material
	_sync_post_process()


func _sync_post_process() -> void:
	if _post_material == null:
		return
	_post_material.set_shader_parameter("pixel_size", 1.0) # viewport already pixelated
	_post_material.set_shader_parameter("color_steps", color_steps)
	_post_material.set_shader_parameter("dither", dither)
	_post_material.set_shader_parameter("mix_amount", 1.0)
	_post_material.set_shader_parameter("contrast", contrast)
	_post_material.set_shader_parameter("brightness", brightness)
	_post_material.set_shader_parameter("saturation", saturation)
	_post_material.set_shader_parameter("scanline_strength", scanline_strength)
	_post_material.set_shader_parameter("use_palette", palette_texture != null)
	_post_material.set_shader_parameter("palette_texture", palette_texture)
	_post_material.set_shader_parameter("palette_size", palette_size)
	_post_material.set_shader_parameter("palette_mode", palette_mode)
	_post_material.set_shader_parameter("drawn_enabled", drawn_enabled)
	_post_material.set_shader_parameter("drawn_mode", drawn_mode)
	_post_material.set_shader_parameter("drawn_strength", drawn_strength)
	_post_material.set_shader_parameter("drawn_outline", drawn_outline)
	_post_material.set_shader_parameter("drawn_hatch", drawn_hatch)
	_post_material.set_shader_parameter("drawn_hatch_scale", drawn_hatch_scale)
	_post_material.set_shader_parameter("drawn_paper", drawn_paper)
	_post_material.set_shader_parameter("drawn_ink", drawn_ink)
	_post_material.set_shader_parameter("drawn_edge_threshold", drawn_edge_threshold)
	_post_material.set_shader_parameter("drawn_wobble", drawn_wobble)
	_post_material.set_shader_parameter("drawn_comic_bands", drawn_comic_bands)
	_post_material.set_shader_parameter("drawn_mono", drawn_mono)
	_post_material.set_shader_parameter("drawn_detail", drawn_detail)
	_post_material.set_shader_parameter("drawn_contrast", drawn_contrast)
	_post_material.set_shader_parameter("drawn_random", drawn_random)
	_post_material.set_shader_parameter("drawn_seed", drawn_seed)
	_post_material.set_shader_parameter("newspaper_enabled", newspaper_enabled)
	_post_material.set_shader_parameter("newspaper_strength", newspaper_strength)
	_post_material.set_shader_parameter("newspaper_scale", newspaper_scale)
	_post_material.set_shader_parameter("newspaper_contrast", newspaper_contrast)
	_post_material.set_shader_parameter("newspaper_mono", newspaper_mono)
	_post_material.set_shader_parameter("newspaper_paper", newspaper_paper)
	_post_material.set_shader_parameter("newspaper_angle", newspaper_angle)
	_post_material.set_shader_parameter("newspaper_color", newspaper_color)
	_post_material.set_shader_parameter("newspaper_invert", newspaper_invert)
	_post_material.set_shader_parameter("newspaper_dot_softness", newspaper_dot_softness)
	_post_material.set_shader_parameter("newspaper_ink_strength", newspaper_ink_strength)
	_post_material.set_shader_parameter("newspaper_background", newspaper_background)
	_post_material.set_shader_parameter("newspaper_detail", newspaper_detail)
	_post_material.set_shader_parameter("watercolor_enabled", watercolor_enabled)
	_post_material.set_shader_parameter("watercolor_strength", watercolor_strength)
	_post_material.set_shader_parameter("watercolor_bleed", watercolor_bleed)
	_post_material.set_shader_parameter("watercolor_paper", watercolor_paper)
	_post_material.set_shader_parameter("watercolor_grain", watercolor_grain)
	_post_material.set_shader_parameter("watercolor_edge", watercolor_edge)
	_post_material.set_shader_parameter("watercolor_saturation", watercolor_saturation)
	_post_material.set_shader_parameter("watercolor_detail", watercolor_detail)
	_post_material.set_shader_parameter("watercolor_lighten", watercolor_lighten)
	_post_material.set_shader_parameter("crt_enabled", crt_enabled)
	_post_material.set_shader_parameter("crt_strength", crt_strength)
	_post_material.set_shader_parameter("crt_chromatic", crt_chromatic)
	_post_material.set_shader_parameter("crt_vignette", crt_vignette)
	_post_material.set_shader_parameter("crt_noise", crt_noise)
