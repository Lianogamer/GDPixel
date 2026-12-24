@tool
class_name GDPixelObject3D
extends SubViewportContainer

const SHADER_CANVAS: Shader = preload("res://addons/gdpixel/shaders/pixelate_canvas_item.gdshader")

## Pixelates 3D object(s) by rendering them in an isolated low-res SubViewport.
## Great for single-object Megabonk-style rendering.
##
## Setup:
## 1. Add GDPixelObject3D.
## 2. Add your 3D object(s) as children (they get moved into the internal viewport).
## 3. Optionally add your own Camera3D/Light as children too.
## 4. If no Camera3D is found, a default camera is created.
## 5. Set pixel_size / camera_distance / object_rotation as needed.

@export_group("Pixelation")
@export_range(1, 32, 1) var pixel_size: int = 4:
	set(v):
		pixel_size = maxi(v, 1)
		stretch = true
		stretch_shrink = pixel_size

@export var nearest_filter: bool = true:
	set(v):
		nearest_filter = v
		_apply_filter()

@export_group("Preview Camera")
## Auto-create a camera if none exists inside the pixel viewport.
@export var auto_camera: bool = true:
	set(v):
		auto_camera = v

## Distance of the auto camera from origin.
@export_range(0.1, 100.0, 0.1) var camera_distance: float = 4.0:
	set(v):
		camera_distance = v
		_update_auto_camera()

## Auto camera height offset.
@export_range(-50.0, 50.0, 0.1) var camera_height: float = 1.5:
	set(v):
		camera_height = v
		_update_auto_camera()

## Auto camera look-at point.
@export var camera_look_at: Vector3 = Vector3.ZERO:
	set(v):
		camera_look_at = v
		_update_auto_camera()

## Field of view for auto camera.
@export_range(1.0, 179.0, 0.1) var camera_fov: float = 50.0:
	set(v):
		camera_fov = v
		_update_auto_camera()

@export_group("Object")
## Rotation (degrees) applied to an internal pivot that holds moved objects.
@export var object_rotation_degrees: Vector3 = Vector3.ZERO:
	set(v):
		object_rotation_degrees = v
		_update_pivot()

## Continuous rotation speed (degrees/sec) for preview/object spin.
@export var rotation_speed_degrees: Vector3 = Vector3.ZERO

@export_group("Environment")
@export var transparent_bg: bool = true:
	set(v):
		transparent_bg = v
		_apply_viewport_settings()

## Auto-create a basic directional light if none exists.
@export var auto_light: bool = true:
	set(v):
		auto_light = v

## Disable antialiasing for crisp pixels.
@export var disable_3d_antialiasing: bool = true:
	set(v):
		disable_3d_antialiasing = v
		_apply_viewport_settings()

var _viewport: SubViewport
var _pivot: Node3D
var _auto_camera: Camera3D
var _auto_light: DirectionalLight3D
var _post_material: ShaderMaterial


func _init() -> void:
	stretch = true
	stretch_shrink = pixel_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_ensure_viewport()
	_ensure_pivot()
	_move_runtime_children()
	_ensure_auto_nodes()
	_apply_filter()
	_apply_viewport_settings()
	_update_auto_camera()
	_update_pivot()
	_apply_post_process()


func _process(delta: float) -> void:
	if rotation_speed_degrees != Vector3.ZERO and is_instance_valid(_pivot):
		_pivot.rotation_degrees += rotation_speed_degrees * delta


func _ensure_viewport() -> void:
	_viewport = get_node_or_null("PixelViewport") as SubViewport
	if _viewport == null:
		for child in get_children():
			if child is SubViewport:
				_viewport = child
				break
	if _viewport == null:
		_viewport = SubViewport.new()
		_viewport.name = "PixelViewport"
		add_child(_viewport)
		if Engine.is_editor_hint() and owner != null:
			_viewport.owner = owner


func _ensure_pivot() -> void:
	if _viewport == null:
		return
	_pivot = _viewport.get_node_or_null("PixelPivot") as Node3D
	if _pivot == null:
		_pivot = Node3D.new()
		_pivot.name = "PixelPivot"
		_viewport.add_child(_pivot)
		if Engine.is_editor_hint() and owner != null:
			_pivot.owner = owner


func _move_runtime_children() -> void:
	if Engine.is_editor_hint() or _viewport == null or _pivot == null:
		return
	for child in get_children():
		if child == _viewport or child is SubViewport:
			continue
		# Move into pivot so object rotation applies.
		child.reparent(_pivot)


func _ensure_auto_nodes() -> void:
	if _viewport == null:
		return
	# Avoid editor clutter; create runtime helpers only.
	if Engine.is_editor_hint():
		return
	if auto_camera and not _has_camera(_viewport):
		_auto_camera = Camera3D.new()
		_auto_camera.name = "GDPixelAutoCamera"
		_auto_camera.current = true
		_viewport.add_child(_auto_camera)
	if auto_light and not _has_light(_viewport):
		_auto_light = DirectionalLight3D.new()
		_auto_light.name = "GDPixelAutoLight"
		_auto_light.rotation_degrees = Vector3(-45, -30, 0)
		_auto_light.light_energy = 1.2
		_viewport.add_child(_auto_light)


func _has_camera(node: Node) -> bool:
	if node is Camera3D:
		return true
	for child in node.get_children():
		if _has_camera(child):
			return true
	return false


func _has_light(node: Node) -> bool:
	if node is DirectionalLight3D or node is OmniLight3D or node is SpotLight3D:
		return true
	for child in node.get_children():
		if _has_light(child):
			return true
	return false


func _update_auto_camera() -> void:
	if not is_instance_valid(_auto_camera):
		# Try to find one we created.
		if _viewport != null:
			_auto_camera = _viewport.get_node_or_null("GDPixelAutoCamera") as Camera3D
	if not is_instance_valid(_auto_camera):
		return
	_auto_camera.position = Vector3(0.0, camera_height, camera_distance)
	_auto_camera.look_at(camera_look_at, Vector3.UP)
	_auto_camera.fov = camera_fov
	_auto_camera.current = true


func _update_pivot() -> void:
	if is_instance_valid(_pivot):
		_pivot.rotation_degrees = object_rotation_degrees


func _apply_filter() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if nearest_filter else CanvasItem.TEXTURE_FILTER_LINEAR
	if _viewport != null:
		_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST if nearest_filter else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR


func _apply_viewport_settings() -> void:
	if _viewport == null:
		return
	_viewport.transparent_bg = transparent_bg
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if disable_3d_antialiasing:
		_viewport.msaa_3d = Viewport.MSAA_DISABLED
		_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_viewport.use_taa = false



@export_group("Post Process / Filter (3D output)")
@export var post_process: bool = false:
	set(v):
		post_process = v
		_apply_post_process()
@export_range(0, 256, 1) var color_steps: int = 0:
	set(v): color_steps = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var dither: float = 0.0:
	set(v): dither = v; _sync_post_process()
@export_range(0.0, 3.0, 0.01) var contrast: float = 1.0:
	set(v): contrast = v; _sync_post_process()
@export_range(-1.0, 1.0, 0.01) var brightness: float = 0.0:
	set(v): brightness = v; _sync_post_process()
@export_range(0.0, 3.0, 0.01) var saturation: float = 1.0:
	set(v): saturation = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var scanline_strength: float = 0.0:
	set(v): scanline_strength = v; _sync_post_process()
@export var palette_texture: Texture2D:
	set(v): palette_texture = v; _sync_post_process()
@export_range(2, 256, 1) var palette_size: int = 16:
	set(v): palette_size = v; _sync_post_process()
@export_enum("Luminance", "Nearest RGB") var palette_mode: int = 0:
	set(v): palette_mode = v; _sync_post_process()

@export_group("Drawn Filter")
@export var drawn_enabled: bool = false:
	set(v): drawn_enabled = v; _apply_post_process()
@export_enum("Sketch", "Ink", "Comic", "Woodcut", "Chalk", "Mosaic", "Glass", "Pointillism", "Crayon", "Blueprint", "Risograph", "Stained Glass", "Halftone", "VHS", "Thermal", "Night Vision", "Game Boy", "Sepia", "Neon", "Pop Art", "Cross-stitch", "Knit", "Beads", "Quilt", "ASCII", "Jigsaw", "Lego", "Camo", "Tie-Dye", "Holographic", "Marble", "Wood Grain", "Rust", "Photocopy", "Dot Matrix", "Etching", "Clay", "Felt", "Paper Cutout", "Low Poly", "Mondrian", "Sticker", "Spray", "Glitch", "Punch Card", "Cardboard") var drawn_mode: int = 0:
	set(v): drawn_mode = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var drawn_strength: float = 1.0:
	set(v): drawn_strength = v; _sync_post_process()
@export_range(0.0, 4.0, 0.01) var drawn_outline: float = 1.2:
	set(v): drawn_outline = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var drawn_hatch: float = 0.8:
	set(v): drawn_hatch = v; _sync_post_process()
@export_range(1.0, 64.0, 0.5) var drawn_hatch_scale: float = 16.0:
	set(v): drawn_hatch_scale = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_paper: float = 0.15:
	set(v): drawn_paper = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_ink: float = 0.35:
	set(v): drawn_ink = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_edge_threshold: float = 0.15:
	set(v): drawn_edge_threshold = v; _sync_post_process()
@export_range(0.0, 4.0, 0.05) var drawn_wobble: float = 0.6:
	set(v): drawn_wobble = v; _sync_post_process()
@export_range(2, 12, 1) var drawn_comic_bands: int = 4:
	set(v): drawn_comic_bands = v; _sync_post_process()
@export var drawn_mono: bool = false:
	set(v): drawn_mono = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_detail: float = 0.35:
	set(v): drawn_detail = v; _sync_post_process()
@export_range(0.0, 3.0, 0.01) var drawn_contrast: float = 1.0:
	set(v): drawn_contrast = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var drawn_random: float = 0.45:
	set(v): drawn_random = v; _sync_post_process()
@export_range(0.0, 999.0, 1.0) var drawn_seed: float = 0.0:
	set(v): drawn_seed = v; _sync_post_process()

@export_group("Cardboard Style")
## Cardboard colour palette. "Custom Colors" uses the colour pickers below; presets override them.
@export_enum("Custom Colors", "Kraft Classic", "Dark Kraft", "White / Ivory", "Charcoal", "Fire Red", "Cobalt Blue", "Forest Green", "Sunflower Yellow", "Tangerine Orange", "Grape Purple", "Bubblegum Pink", "Ocean Teal", "Recycled Grey", "Vintage Sepia", "Midnight Navy", "Rainbow Board", "Pastel Rainbow") var cardboard_palette: int = 0:
	set(v): cardboard_palette = v; _sync_post_process()
@export var cardboard_base_color: Color = Color(0.795, 0.625, 0.405):
	set(v): cardboard_base_color = v; _sync_post_process()
@export var cardboard_piece_color: Color = Color(0.90, 0.77, 0.55):
	set(v): cardboard_piece_color = v; _sync_post_process()
@export var cardboard_ink_color: Color = Color(1.0, 1.0, 1.0):
	set(v): cardboard_ink_color = v; _sync_post_process()
@export var cardboard_single_ink_color: Color = Color(0.16, 0.09, 0.055):
	set(v): cardboard_single_ink_color = v; _sync_post_process()
@export var cardboard_tape_color: Color = Color(0.98, 0.94, 0.78):
	set(v): cardboard_tape_color = v; _sync_post_process()
@export var cardboard_stamp_color: Color = Color(0.20, 0.12, 0.08):
	set(v): cardboard_stamp_color = v; _sync_post_process()
@export var cardboard_label_color: Color = Color(0.96, 0.93, 0.84):
	set(v): cardboard_label_color = v; _sync_post_process()
@export_enum("Full Color", "Vivid Print", "Pastel Print", "Single Ink") var cardboard_ink_mode: int = 0:
	set(v): cardboard_ink_mode = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var cardboard_ink_strength: float = 1.0:
	set(v): cardboard_ink_strength = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var cardboard_flutes: float = 1.0:
	set(v): cardboard_flutes = v; _sync_post_process()
@export_range(0.4, 2.5, 0.05) var cardboard_flute_scale: float = 1.0:
	set(v): cardboard_flute_scale = v; _sync_post_process()
@export_enum("Auto (Seed)", "Horizontal", "Vertical", "Diagonal") var cardboard_flute_dir: int = 0:
	set(v): cardboard_flute_dir = v; _sync_post_process()
@export_range(0.0, 1.5, 0.01) var cardboard_creases: float = 1.0:
	set(v): cardboard_creases = v; _sync_post_process()
@export_range(0.0, 1.5, 0.01) var cardboard_tape: float = 1.0:
	set(v): cardboard_tape = v; _sync_post_process()
@export_range(0.4, 2.0, 0.01) var cardboard_tape_width: float = 1.0:
	set(v): cardboard_tape_width = v; _sync_post_process()
@export_range(0.0, 1.5, 0.01) var cardboard_tear: float = 1.0:
	set(v): cardboard_tear = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var cardboard_wear: float = 1.0:
	set(v): cardboard_wear = v; _sync_post_process()
@export_range(0.0, 1.5, 0.01) var cardboard_cutout: float = 1.0:
	set(v): cardboard_cutout = v; _sync_post_process()
@export_range(0.0, 1.5, 0.01) var cardboard_shadow: float = 1.0:
	set(v): cardboard_shadow = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var cardboard_rainbow: float = 0.0:
	set(v): cardboard_rainbow = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var cardboard_label: float = 0.0:
	set(v): cardboard_label = v; _sync_post_process()
@export_enum("None", "This Way Up", "Fragile", "Recycle") var cardboard_stamp: int = 0:
	set(v): cardboard_stamp = v; _sync_post_process()
@export_range(0.5, 2.0, 0.05) var cardboard_stamp_scale: float = 1.0:
	set(v): cardboard_stamp_scale = v; _sync_post_process()

@export_group("Newspaper Filter")
@export var newspaper_enabled: bool = false:
	set(v): newspaper_enabled = v; _apply_post_process()
@export_range(0.0, 2.0, 0.01) var newspaper_strength: float = 1.0:
	set(v): newspaper_strength = v; _sync_post_process()
@export_range(1.0, 32.0, 0.5) var newspaper_scale: float = 7.5:
	set(v): newspaper_scale = v; _sync_post_process()
@export_range(0.1, 4.0, 0.01) var newspaper_contrast: float = 1.15:
	set(v): newspaper_contrast = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var newspaper_mono: float = 1.0:
	set(v): newspaper_mono = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var newspaper_paper: float = 0.15:
	set(v): newspaper_paper = v; _sync_post_process()
@export_range(0.0, 3.14159, 0.01) var newspaper_angle: float = 0.52:
	set(v): newspaper_angle = v; _sync_post_process()
@export var newspaper_color: bool = false:
	set(v): newspaper_color = v; _sync_post_process()
@export var newspaper_invert: bool = false:
	set(v): newspaper_invert = v; _sync_post_process()
@export_range(0.01, 0.5, 0.01) var newspaper_dot_softness: float = 0.08:
	set(v): newspaper_dot_softness = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var newspaper_ink_strength: float = 1.0:
	set(v): newspaper_ink_strength = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var newspaper_background: float = 0.0:
	set(v): newspaper_background = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var newspaper_detail: float = 0.0:
	set(v): newspaper_detail = v; _sync_post_process()

@export_group("Watercolor Filter")
@export var watercolor_enabled: bool = false:
	set(v): watercolor_enabled = v; _apply_post_process()
@export_range(0.0, 2.0, 0.01) var watercolor_strength: float = 1.0:
	set(v): watercolor_strength = v; _sync_post_process()
@export_range(0.0, 8.0, 0.1) var watercolor_bleed: float = 3.0:
	set(v): watercolor_bleed = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var watercolor_paper: float = 0.35:
	set(v): watercolor_paper = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var watercolor_grain: float = 0.08:
	set(v): watercolor_grain = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var watercolor_edge: float = 0.6:
	set(v): watercolor_edge = v; _sync_post_process()
@export_range(0.0, 3.0, 0.01) var watercolor_saturation: float = 1.22:
	set(v): watercolor_saturation = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var watercolor_detail: float = 0.30:
	set(v): watercolor_detail = v; _sync_post_process()
@export_range(-0.5, 0.5, 0.01) var watercolor_lighten: float = 0.04:
	set(v): watercolor_lighten = v; _sync_post_process()

@export_group("CRT / VFX")
@export var crt_enabled: bool = false:
	set(v): crt_enabled = v; _apply_post_process()
@export_range(0.0, 2.0, 0.01) var crt_strength: float = 1.0:
	set(v): crt_strength = v; _sync_post_process()
@export_range(0.0, 10.0, 0.1) var crt_chromatic: float = 1.5:
	set(v): crt_chromatic = v; _sync_post_process()
@export_range(0.0, 2.0, 0.01) var crt_vignette: float = 0.35:
	set(v): crt_vignette = v; _sync_post_process()
@export_range(0.0, 1.0, 0.01) var crt_noise: float = 0.05:
	set(v): crt_noise = v; _sync_post_process()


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
	_post_material.set_shader_parameter("pixel_size", 1.0)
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
	_post_material.set_shader_parameter("cardboard_palette", cardboard_palette)
	_post_material.set_shader_parameter("cardboard_base_color", Vector4(cardboard_base_color.r, cardboard_base_color.g, cardboard_base_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_piece_color", Vector4(cardboard_piece_color.r, cardboard_piece_color.g, cardboard_piece_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_ink_color", Vector4(cardboard_ink_color.r, cardboard_ink_color.g, cardboard_ink_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_single_ink_color", Vector4(cardboard_single_ink_color.r, cardboard_single_ink_color.g, cardboard_single_ink_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_tape_color", Vector4(cardboard_tape_color.r, cardboard_tape_color.g, cardboard_tape_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_stamp_color", Vector4(cardboard_stamp_color.r, cardboard_stamp_color.g, cardboard_stamp_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_label_color", Vector4(cardboard_label_color.r, cardboard_label_color.g, cardboard_label_color.b, 1.0))
	_post_material.set_shader_parameter("cardboard_ink_mode", cardboard_ink_mode)
	_post_material.set_shader_parameter("cardboard_ink_strength", cardboard_ink_strength)
	_post_material.set_shader_parameter("cardboard_flutes", cardboard_flutes)
	_post_material.set_shader_parameter("cardboard_flute_scale", cardboard_flute_scale)
	_post_material.set_shader_parameter("cardboard_flute_dir", cardboard_flute_dir)
	_post_material.set_shader_parameter("cardboard_creases", cardboard_creases)
	_post_material.set_shader_parameter("cardboard_tape", cardboard_tape)
	_post_material.set_shader_parameter("cardboard_tape_width", cardboard_tape_width)
	_post_material.set_shader_parameter("cardboard_tear", cardboard_tear)
	_post_material.set_shader_parameter("cardboard_wear", cardboard_wear)
	_post_material.set_shader_parameter("cardboard_cutout", cardboard_cutout)
	_post_material.set_shader_parameter("cardboard_shadow", cardboard_shadow)
	_post_material.set_shader_parameter("cardboard_rainbow", cardboard_rainbow)
	_post_material.set_shader_parameter("cardboard_label", cardboard_label)
	_post_material.set_shader_parameter("cardboard_stamp", cardboard_stamp)
	_post_material.set_shader_parameter("cardboard_stamp_scale", cardboard_stamp_scale)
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

func get_pixel_viewport() -> SubViewport:
	_ensure_viewport()
	return _viewport


func get_pivot() -> Node3D:
	_ensure_pivot()
	return _pivot
