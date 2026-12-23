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
