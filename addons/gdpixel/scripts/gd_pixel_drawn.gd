@tool
class_name GDPixelDrawn
extends ColorRect

## Easy Drawn/Ink/Comic filter overlay (screen or area).

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")

@export_group("Drawn")
@export_enum("Sketch", "Ink", "Comic", "Woodcut", "Chalk", "Mosaic", "Glass", "Pointillism", "Crayon", "Blueprint", "Risograph", "Stained Glass", "Halftone", "VHS", "Thermal", "Night Vision", "Game Boy", "Sepia", "Neon", "Pop Art", "Cross-stitch", "Knit", "Beads", "Quilt", "ASCII", "Jigsaw", "Lego", "Camo", "Tie-Dye", "Holographic", "Marble", "Wood Grain", "Rust", "Photocopy", "Dot Matrix", "Etching", "Clay", "Felt", "Paper Cutout", "Low Poly", "Mondrian", "Sticker", "Spray", "Glitch", "Punch Card", "Cardboard") var style: int = 0:
	set(v): style = v; _sync()
@export_range(0.0, 2.0, 0.01) var strength: float = 1.0:
	set(v): strength = v; _sync()
@export_range(0.0, 4.0, 0.01) var outline: float = 1.2:
	set(v): outline = v; _sync()
@export_range(0.0, 2.0, 0.01) var hatch: float = 0.8:
	set(v): hatch = v; _sync()
@export_range(1.0, 64.0, 0.5) var hatch_scale: float = 16.0:
	set(v): hatch_scale = v; _sync()
@export_range(0.0, 1.0, 0.01) var paper: float = 0.15:
	set(v): paper = v; _sync()
@export_range(0.0, 1.0, 0.01) var ink: float = 0.35:
	set(v): ink = v; _sync()
@export_range(0.0, 1.0, 0.01) var edge_threshold: float = 0.15:
	set(v): edge_threshold = v; _sync()
@export_range(0.0, 4.0, 0.05) var wobble: float = 0.6:
	set(v): wobble = v; _sync()
@export_range(2, 12, 1) var comic_bands: int = 4:
	set(v): comic_bands = v; _sync()
@export var mono: bool = false:
	set(v): mono = v; _sync()
@export_range(0.0, 1.0, 0.01) var detail: float = 0.35:
	set(v): detail = v; _sync()
@export_range(0.0, 3.0, 0.01) var drawn_contrast: float = 1.0:
	set(v): drawn_contrast = v; _sync()
@export_range(0.0, 1.0, 0.01) var randomness: float = 0.45:
	set(v): randomness = v; _sync()
@export_range(0.0, 999.0, 1.0) var random_seed: float = 0.0:
	set(v): random_seed = v; _sync()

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

@export_group("Optional Pixelation")
@export_range(1.0, 128.0, 1.0) var pixel_size: float = 1.0:
	set(v): pixel_size = v; _sync()
@export_range(0, 256, 1) var color_steps: int = 0:
	set(v): color_steps = v; _sync()

@export_group("Layout")
@export var full_screen: bool = true:
	set(v): full_screen = v; _apply_layout()
@export var ignore_mouse: bool = true:
	set(v): ignore_mouse = v; mouse_filter = Control.MOUSE_FILTER_IGNORE if ignore_mouse else Control.MOUSE_FILTER_STOP
@export var enabled: bool = true:
	set(v): enabled = v; visible = enabled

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
	if not is_inside_tree(): return
	if full_screen:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		set_offsets_preset(Control.PRESET_FULL_RECT)

func _sync() -> void:
	var sm := material as ShaderMaterial
	if sm == null: return
	sm.set_shader_parameter("pixel_size", pixel_size)
	sm.set_shader_parameter("color_steps", color_steps)
	sm.set_shader_parameter("mix_amount", 1.0)
	sm.set_shader_parameter("drawn_enabled", true)
	sm.set_shader_parameter("drawn_mode", style)
	sm.set_shader_parameter("drawn_strength", strength)
	sm.set_shader_parameter("drawn_outline", outline)
	sm.set_shader_parameter("drawn_hatch", hatch)
	sm.set_shader_parameter("drawn_hatch_scale", hatch_scale)
	sm.set_shader_parameter("drawn_paper", paper)
	sm.set_shader_parameter("drawn_ink", ink)
	sm.set_shader_parameter("drawn_edge_threshold", edge_threshold)
	sm.set_shader_parameter("drawn_wobble", wobble)
	sm.set_shader_parameter("drawn_comic_bands", comic_bands)
	sm.set_shader_parameter("drawn_mono", mono)
	sm.set_shader_parameter("drawn_detail", detail)
	sm.set_shader_parameter("drawn_contrast", drawn_contrast)
	sm.set_shader_parameter("drawn_random", randomness)
	sm.set_shader_parameter("drawn_seed", random_seed)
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
