@tool
class_name GDPixelNewspaper
extends ColorRect

## Easy Newspaper/Halftone filter overlay (screen or area).

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")

@export_group("Newspaper")
@export_range(0.0, 2.0, 0.01) var strength: float = 1.0:
	set(v): strength = v; _sync()
@export_range(1.0, 32.0, 0.5) var dot_scale: float = 7.5:
	set(v): dot_scale = v; _sync()
@export_range(0.1, 4.0, 0.01) var dot_contrast: float = 1.15:
	set(v): dot_contrast = v; _sync()
@export_range(0.0, 1.0, 0.01) var mono: float = 1.0:
	set(v): mono = v; _sync()
@export_range(0.0, 1.0, 0.01) var paper: float = 0.15:
	set(v): paper = v; _sync()
@export_range(0.0, 3.14159, 0.01) var angle: float = 0.52:
	set(v): angle = v; _sync()
@export var color_dots: bool = false:
	set(v): color_dots = v; _sync()
@export var invert: bool = false:
	set(v): invert = v; _sync()
@export_range(0.01, 0.5, 0.01) var dot_softness: float = 0.08:
	set(v): dot_softness = v; _sync()
@export_range(0.0, 2.0, 0.01) var ink_strength: float = 1.0:
	set(v): ink_strength = v; _sync()
@export_range(0.0, 1.0, 0.01) var background: float = 0.0:
	set(v): background = v; _sync()
@export_range(0.0, 1.0, 0.01) var detail: float = 0.6:
	set(v): detail = v; _sync()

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
	sm.set_shader_parameter("newspaper_enabled", true)
	sm.set_shader_parameter("newspaper_strength", strength)
	sm.set_shader_parameter("newspaper_scale", dot_scale)
	sm.set_shader_parameter("newspaper_contrast", dot_contrast)
	sm.set_shader_parameter("newspaper_mono", mono)
	sm.set_shader_parameter("newspaper_paper", paper)
	sm.set_shader_parameter("newspaper_angle", angle)
	sm.set_shader_parameter("newspaper_color", color_dots)
	sm.set_shader_parameter("newspaper_invert", invert)
	sm.set_shader_parameter("newspaper_dot_softness", dot_softness)
	sm.set_shader_parameter("newspaper_ink_strength", ink_strength)
	sm.set_shader_parameter("newspaper_background", background)
	sm.set_shader_parameter("newspaper_detail", detail)
