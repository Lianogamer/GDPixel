@tool
class_name GDPixelOverlay
extends ColorRect

## Screen/area pixelation overlay.
## - full_screen = true: pixelates the whole screen behind it.
## - full_screen = false: pixelates only this rect's area.
##
## Tip: place under a CanvasLayer for reliable full-screen coverage.

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")

@export_group("Pixelation")
## Pixel block size in screen pixels.
@export_range(1.0, 128.0, 1.0) var pixel_size: float = 4.0:
	set(v):
		pixel_size = v
		_sync()

## Color quantization per channel (0 = off). Example: 16 / 32 for retro.
@export_range(0, 256, 1) var color_steps: int = 0:
	set(v):
		color_steps = v
		_sync()

## Ordered dithering amount (0 = off). Best with color_steps.
@export_range(0.0, 1.0, 0.01) var dither: float = 0.0:
	set(v):
		dither = v
		_sync()

## Blend between original (0) and pixelated (1).
@export_range(0.0, 1.0, 0.01) var mix_amount: float = 1.0:
	set(v):
		mix_amount = v
		_sync()

@export_group("Color / Look")
@export_range(0.0, 3.0, 0.01) var contrast: float = 1.0:
	set(v):
		contrast = v
		_sync()

@export_range(-1.0, 1.0, 0.01) var brightness: float = 0.0:
	set(v):
		brightness = v
		_sync()

@export_range(0.0, 3.0, 0.01) var saturation: float = 1.0:
	set(v):
		saturation = v
		_sync()

@export_range(0.0, 1.0, 0.01) var scanline_strength: float = 0.0:
	set(v):
		scanline_strength = v
		_sync()

## Optional 1D palette texture (luminance-mapped).
@export var palette_texture: Texture2D:
	set(v):
		palette_texture = v
		_sync()

@export_range(2, 256, 1) var palette_size: int = 16:
	set(v):
		palette_size = v
		_sync()

## Palette mapping mode: 0 = luminance, 1 = nearest RGB.
@export_enum("Luminance", "Nearest RGB") var palette_mode: int = 0:
	set(v):
		palette_mode = v
		_sync()

@export_group("Drawn Filter")
@export var drawn_enabled: bool = false:
	set(v):
		drawn_enabled = v
		_sync()

## Sketch / Ink / Comic
@export_enum("Sketch", "Ink", "Comic", "Woodcut", "Chalk", "Mosaic", "Glass", "Pointillism", "Crayon", "Blueprint", "Risograph", "Stained Glass", "Halftone", "VHS", "Thermal", "Night Vision", "Game Boy", "Sepia", "Neon", "Pop Art", "Cross-stitch", "Knit", "Beads", "Quilt", "ASCII", "Jigsaw", "Lego", "Camo", "Tie-Dye", "Holographic", "Marble", "Wood Grain", "Rust", "Photocopy", "Dot Matrix", "Etching", "Clay", "Felt", "Paper Cutout", "Low Poly", "Mondrian", "Sticker", "Spray", "Glitch", "Punch Card", "Cardboard") var drawn_mode: int = 0:
	set(v):
		drawn_mode = v
		_sync()

@export_range(0.0, 2.0, 0.01) var drawn_strength: float = 1.0:
	set(v):
		drawn_strength = v
		_sync()

@export_range(0.0, 4.0, 0.01) var drawn_outline: float = 1.2:
	set(v):
		drawn_outline = v
		_sync()

@export_range(0.0, 2.0, 0.01) var drawn_hatch: float = 0.8:
	set(v):
		drawn_hatch = v
		_sync()

@export_range(1.0, 64.0, 0.5) var drawn_hatch_scale: float = 16.0:
	set(v):
		drawn_hatch_scale = v
		_sync()

@export_range(0.0, 1.0, 0.01) var drawn_paper: float = 0.15:
	set(v):
		drawn_paper = v
		_sync()

@export_range(0.0, 1.0, 0.01) var drawn_ink: float = 0.35:
	set(v):
		drawn_ink = v
		_sync()
@export_range(0.0, 1.0, 0.01) var drawn_edge_threshold: float = 0.15:
	set(v):
		drawn_edge_threshold = v
		_sync()
@export_range(0.0, 4.0, 0.05) var drawn_wobble: float = 0.6:
	set(v):
		drawn_wobble = v
		_sync()
@export_range(2, 12, 1) var drawn_comic_bands: int = 4:
	set(v):
		drawn_comic_bands = v
		_sync()
@export var drawn_mono: bool = false:
	set(v):
		drawn_mono = v
		_sync()
@export_range(0.0, 1.0, 0.01) var drawn_detail: float = 0.35:
	set(v):
		drawn_detail = v
		_sync()
@export_range(0.0, 3.0, 0.01) var drawn_contrast: float = 1.0:
	set(v):
		drawn_contrast = v
		_sync()
@export_range(0.0, 1.0, 0.01) var drawn_random: float = 0.45:
	set(v):
		drawn_random = v
		_sync()
@export_range(0.0, 999.0, 1.0) var drawn_seed: float = 0.0:
	set(v):
		drawn_seed = v
		_sync()

@export_group("Cardboard Style")
## Cardboard colour palette. "Custom Colors" uses the colour pickers below; presets override them.
@export_enum("Custom Colors", "Kraft Classic", "Dark Kraft", "White / Ivory", "Charcoal", "Fire Red", "Cobalt Blue", "Forest Green", "Sunflower Yellow", "Tangerine Orange", "Grape Purple", "Bubblegum Pink", "Ocean Teal", "Recycled Grey", "Vintage Sepia", "Midnight Navy", "Rainbow Board", "Pastel Rainbow") var cardboard_palette: int = 0:
	set(v): cardboard_palette = v; _sync()
@export var cardboard_base_color: Color = Color(0.795, 0.625, 0.405):
	set(v): cardboard_base_color = v; _sync()
@export var cardboard_piece_color: Color = Color(0.90, 0.77, 0.55):
	set(v): cardboard_piece_color = v; _sync()
@export var cardboard_ink_color: Color = Color(1.0, 1.0, 1.0):
	set(v): cardboard_ink_color = v; _sync()
@export var cardboard_single_ink_color: Color = Color(0.16, 0.09, 0.055):
	set(v): cardboard_single_ink_color = v; _sync()
@export var cardboard_tape_color: Color = Color(0.98, 0.94, 0.78):
	set(v): cardboard_tape_color = v; _sync()
@export var cardboard_stamp_color: Color = Color(0.20, 0.12, 0.08):
	set(v): cardboard_stamp_color = v; _sync()
@export var cardboard_label_color: Color = Color(0.96, 0.93, 0.84):
	set(v): cardboard_label_color = v; _sync()
@export_enum("Full Color", "Vivid Print", "Pastel Print", "Single Ink") var cardboard_ink_mode: int = 0:
	set(v): cardboard_ink_mode = v; _sync()
@export_range(0.0, 2.0, 0.01) var cardboard_ink_strength: float = 1.0:
	set(v): cardboard_ink_strength = v; _sync()
@export_range(0.0, 2.0, 0.01) var cardboard_flutes: float = 1.0:
	set(v): cardboard_flutes = v; _sync()
@export_range(0.4, 2.5, 0.05) var cardboard_flute_scale: float = 1.0:
	set(v): cardboard_flute_scale = v; _sync()
@export_enum("Auto (Seed)", "Horizontal", "Vertical", "Diagonal") var cardboard_flute_dir: int = 0:
	set(v): cardboard_flute_dir = v; _sync()
@export_range(0.0, 1.5, 0.01) var cardboard_creases: float = 1.0:
	set(v): cardboard_creases = v; _sync()
@export_range(0.0, 1.5, 0.01) var cardboard_tape: float = 1.0:
	set(v): cardboard_tape = v; _sync()
@export_range(0.4, 2.0, 0.01) var cardboard_tape_width: float = 1.0:
	set(v): cardboard_tape_width = v; _sync()
@export_range(0.0, 1.5, 0.01) var cardboard_tear: float = 1.0:
	set(v): cardboard_tear = v; _sync()
@export_range(0.0, 2.0, 0.01) var cardboard_wear: float = 1.0:
	set(v): cardboard_wear = v; _sync()
@export_range(0.0, 1.5, 0.01) var cardboard_cutout: float = 1.0:
	set(v): cardboard_cutout = v; _sync()
@export_range(0.0, 1.5, 0.01) var cardboard_shadow: float = 1.0:
	set(v): cardboard_shadow = v; _sync()
@export_range(0.0, 1.0, 0.01) var cardboard_rainbow: float = 0.0:
	set(v): cardboard_rainbow = v; _sync()
@export_range(0.0, 1.0, 0.01) var cardboard_label: float = 0.0:
	set(v): cardboard_label = v; _sync()
@export_enum("None", "This Way Up", "Fragile", "Recycle") var cardboard_stamp: int = 0:
	set(v): cardboard_stamp = v; _sync()
@export_range(0.5, 2.0, 0.05) var cardboard_stamp_scale: float = 1.0:
	set(v): cardboard_stamp_scale = v; _sync()

@export_group("Newspaper Filter")
@export var newspaper_enabled: bool = false:
	set(v):
		newspaper_enabled = v
		_sync()
@export_range(0.0, 2.0, 0.01) var newspaper_strength: float = 1.0:
	set(v):
		newspaper_strength = v
		_sync()
@export_range(1.0, 32.0, 0.5) var newspaper_scale: float = 7.5:
	set(v):
		newspaper_scale = v
		_sync()
@export_range(0.1, 4.0, 0.01) var newspaper_contrast: float = 1.15:
	set(v):
		newspaper_contrast = v
		_sync()
@export_range(0.0, 1.0, 0.01) var newspaper_mono: float = 1.0:
	set(v):
		newspaper_mono = v
		_sync()
@export_range(0.0, 1.0, 0.01) var newspaper_paper: float = 0.15:
	set(v):
		newspaper_paper = v
		_sync()
@export_range(0.0, 3.14159, 0.01) var newspaper_angle: float = 0.52:
	set(v):
		newspaper_angle = v
		_sync()
@export var newspaper_color: bool = false:
	set(v):
		newspaper_color = v
		_sync()
@export var newspaper_invert: bool = false:
	set(v):
		newspaper_invert = v
		_sync()
@export_range(0.01, 0.5, 0.01) var newspaper_dot_softness: float = 0.08:
	set(v):
		newspaper_dot_softness = v
		_sync()
@export_range(0.0, 2.0, 0.01) var newspaper_ink_strength: float = 1.0:
	set(v):
		newspaper_ink_strength = v
		_sync()
@export_range(0.0, 1.0, 0.01) var newspaper_background: float = 0.0:
	set(v):
		newspaper_background = v
		_sync()
@export_range(0.0, 1.0, 0.01) var newspaper_detail: float = 0.0:
	set(v):
		newspaper_detail = v
		_sync()

@export_group("Watercolor Filter")
@export var watercolor_enabled: bool = false:
	set(v):
		watercolor_enabled = v
		_sync()
@export_range(0.0, 2.0, 0.01) var watercolor_strength: float = 1.0:
	set(v):
		watercolor_strength = v
		_sync()
@export_range(0.0, 8.0, 0.1) var watercolor_bleed: float = 3.0:
	set(v):
		watercolor_bleed = v
		_sync()
@export_range(0.0, 1.0, 0.01) var watercolor_paper: float = 0.35:
	set(v):
		watercolor_paper = v
		_sync()
@export_range(0.0, 1.0, 0.01) var watercolor_grain: float = 0.08:
	set(v):
		watercolor_grain = v
		_sync()
@export_range(0.0, 2.0, 0.01) var watercolor_edge: float = 0.6:
	set(v):
		watercolor_edge = v
		_sync()
@export_range(0.0, 3.0, 0.01) var watercolor_saturation: float = 1.22:
	set(v):
		watercolor_saturation = v
		_sync()
@export_range(0.0, 1.0, 0.01) var watercolor_detail: float = 0.30:
	set(v):
		watercolor_detail = v
		_sync()
@export_range(-0.5, 0.5, 0.01) var watercolor_lighten: float = 0.04:
	set(v):
		watercolor_lighten = v
		_sync()

@export_group("Layout")
## Fill the full viewport automatically.
@export var full_screen: bool = true:
	set(v):
		full_screen = v
		_apply_layout()

## Ignore mouse input (recommended for overlays).
@export var ignore_mouse: bool = true:
	set(v):
		ignore_mouse = v
		mouse_filter = Control.MOUSE_FILTER_IGNORE if ignore_mouse else Control.MOUSE_FILTER_STOP

@export_group("State")
@export var enabled: bool = true:
	set(v):
		enabled = v
		visible = enabled


@export_group("CRT / VFX")
@export var crt_enabled: bool = false:
	set(v):
		crt_enabled = v
		_sync()
@export_range(0.0, 2.0, 0.01) var crt_strength: float = 1.0:
	set(v):
		crt_strength = v
		_sync()
@export_range(0.0, 10.0, 0.1) var crt_chromatic: float = 1.5:
	set(v):
		crt_chromatic = v
		_sync()
@export_range(0.0, 2.0, 0.01) var crt_vignette: float = 0.35:
	set(v):
		crt_vignette = v
		_sync()
@export_range(0.0, 1.0, 0.01) var crt_noise: float = 0.05:
	set(v):
		crt_noise = v
		_sync()

func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_ensure_material()
	_apply_layout()
	_sync()
	visible = enabled


func _ensure_material() -> void:
	var sm := material as ShaderMaterial
	if sm == null or sm.shader != SHADER_SCREEN:
		sm = ShaderMaterial.new()
		sm.shader = SHADER_SCREEN
		material = sm


func _apply_layout() -> void:
	if not is_inside_tree():
		return
	if full_screen:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		set_offsets_preset(Control.PRESET_FULL_RECT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL


func _sync() -> void:
	var sm := material as ShaderMaterial
	if sm == null:
		return
	sm.set_shader_parameter("pixel_size", pixel_size)
	sm.set_shader_parameter("color_steps", color_steps)
	sm.set_shader_parameter("dither", dither)
	sm.set_shader_parameter("mix_amount", mix_amount)
	sm.set_shader_parameter("contrast", contrast)
	sm.set_shader_parameter("brightness", brightness)
	sm.set_shader_parameter("saturation", saturation)
	sm.set_shader_parameter("scanline_strength", scanline_strength)
	sm.set_shader_parameter("use_palette", palette_texture != null)
	sm.set_shader_parameter("palette_texture", palette_texture)
	sm.set_shader_parameter("palette_size", palette_size)
	sm.set_shader_parameter("palette_mode", palette_mode)
	sm.set_shader_parameter("drawn_enabled", drawn_enabled)
	sm.set_shader_parameter("drawn_mode", drawn_mode)
	sm.set_shader_parameter("drawn_strength", drawn_strength)
	sm.set_shader_parameter("drawn_outline", drawn_outline)
	sm.set_shader_parameter("drawn_hatch", drawn_hatch)
	sm.set_shader_parameter("drawn_hatch_scale", drawn_hatch_scale)
	sm.set_shader_parameter("drawn_paper", drawn_paper)
	sm.set_shader_parameter("drawn_ink", drawn_ink)
	sm.set_shader_parameter("drawn_edge_threshold", drawn_edge_threshold)
	sm.set_shader_parameter("drawn_wobble", drawn_wobble)
	sm.set_shader_parameter("drawn_comic_bands", drawn_comic_bands)
	sm.set_shader_parameter("drawn_mono", drawn_mono)
	sm.set_shader_parameter("drawn_detail", drawn_detail)
	sm.set_shader_parameter("drawn_contrast", drawn_contrast)
	sm.set_shader_parameter("drawn_random", drawn_random)
	sm.set_shader_parameter("drawn_seed", drawn_seed)
	sm.set_shader_parameter("cardboard_palette", cardboard_palette)
	sm.set_shader_parameter("cardboard_base_color", Vector4(cardboard_base_color.r, cardboard_base_color.g, cardboard_base_color.b, 1.0))
	sm.set_shader_parameter("cardboard_piece_color", Vector4(cardboard_piece_color.r, cardboard_piece_color.g, cardboard_piece_color.b, 1.0))
	sm.set_shader_parameter("cardboard_ink_color", Vector4(cardboard_ink_color.r, cardboard_ink_color.g, cardboard_ink_color.b, 1.0))
	sm.set_shader_parameter("cardboard_single_ink_color", Vector4(cardboard_single_ink_color.r, cardboard_single_ink_color.g, cardboard_single_ink_color.b, 1.0))
	sm.set_shader_parameter("cardboard_tape_color", Vector4(cardboard_tape_color.r, cardboard_tape_color.g, cardboard_tape_color.b, 1.0))
	sm.set_shader_parameter("cardboard_stamp_color", Vector4(cardboard_stamp_color.r, cardboard_stamp_color.g, cardboard_stamp_color.b, 1.0))
	sm.set_shader_parameter("cardboard_label_color", Vector4(cardboard_label_color.r, cardboard_label_color.g, cardboard_label_color.b, 1.0))
	sm.set_shader_parameter("cardboard_ink_mode", cardboard_ink_mode)
	sm.set_shader_parameter("cardboard_ink_strength", cardboard_ink_strength)
	sm.set_shader_parameter("cardboard_flutes", cardboard_flutes)
	sm.set_shader_parameter("cardboard_flute_scale", cardboard_flute_scale)
	sm.set_shader_parameter("cardboard_flute_dir", cardboard_flute_dir)
	sm.set_shader_parameter("cardboard_creases", cardboard_creases)
	sm.set_shader_parameter("cardboard_tape", cardboard_tape)
	sm.set_shader_parameter("cardboard_tape_width", cardboard_tape_width)
	sm.set_shader_parameter("cardboard_tear", cardboard_tear)
	sm.set_shader_parameter("cardboard_wear", cardboard_wear)
	sm.set_shader_parameter("cardboard_cutout", cardboard_cutout)
	sm.set_shader_parameter("cardboard_shadow", cardboard_shadow)
	sm.set_shader_parameter("cardboard_rainbow", cardboard_rainbow)
	sm.set_shader_parameter("cardboard_label", cardboard_label)
	sm.set_shader_parameter("cardboard_stamp", cardboard_stamp)
	sm.set_shader_parameter("cardboard_stamp_scale", cardboard_stamp_scale)
	sm.set_shader_parameter("newspaper_enabled", newspaper_enabled)
	sm.set_shader_parameter("newspaper_strength", newspaper_strength)
	sm.set_shader_parameter("newspaper_scale", newspaper_scale)
	sm.set_shader_parameter("newspaper_contrast", newspaper_contrast)
	sm.set_shader_parameter("newspaper_mono", newspaper_mono)
	sm.set_shader_parameter("newspaper_paper", newspaper_paper)
	sm.set_shader_parameter("newspaper_angle", newspaper_angle)
	sm.set_shader_parameter("newspaper_color", newspaper_color)
	sm.set_shader_parameter("newspaper_invert", newspaper_invert)
	sm.set_shader_parameter("newspaper_dot_softness", newspaper_dot_softness)
	sm.set_shader_parameter("newspaper_ink_strength", newspaper_ink_strength)
	sm.set_shader_parameter("newspaper_background", newspaper_background)
	sm.set_shader_parameter("newspaper_detail", newspaper_detail)
	sm.set_shader_parameter("watercolor_enabled", watercolor_enabled)
	sm.set_shader_parameter("watercolor_strength", watercolor_strength)
	sm.set_shader_parameter("watercolor_bleed", watercolor_bleed)
	sm.set_shader_parameter("watercolor_paper", watercolor_paper)
	sm.set_shader_parameter("watercolor_grain", watercolor_grain)
	sm.set_shader_parameter("watercolor_edge", watercolor_edge)
	sm.set_shader_parameter("watercolor_saturation", watercolor_saturation)
	sm.set_shader_parameter("watercolor_detail", watercolor_detail)
	sm.set_shader_parameter("watercolor_lighten", watercolor_lighten)
	sm.set_shader_parameter("crt_enabled", crt_enabled)
	sm.set_shader_parameter("crt_strength", crt_strength)
	sm.set_shader_parameter("crt_chromatic", crt_chromatic)
	sm.set_shader_parameter("crt_vignette", crt_vignette)
	sm.set_shader_parameter("crt_noise", crt_noise)


func set_enabled(v: bool) -> void:
	enabled = v
