@tool
class_name GDPixelWatercolor
extends ColorRect

## Easy Watercolor/Paint filter overlay (screen or area).

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")

@export_group("Watercolor")
@export_range(0.0, 2.0, 0.01) var strength: float = 1.0:
	set(v): strength = v; _sync()
@export_range(0.0, 8.0, 0.1) var bleed: float = 3.0:
	set(v): bleed = v; _sync()
@export_range(0.0, 1.0, 0.01) var paper: float = 0.35:
	set(v): paper = v; _sync()
@export_range(0.0, 1.0, 0.01) var grain: float = 0.08:
	set(v): grain = v; _sync()
@export_range(0.0, 2.0, 0.01) var edge: float = 0.6:
	set(v): edge = v; _sync()
@export_range(0.0, 3.0, 0.01) var paint_saturation: float = 1.22:
	set(v): paint_saturation = v; _sync()
@export_range(0.0, 1.0, 0.01) var detail: float = 0.30:
	set(v): detail = v; _sync()
@export_range(-0.5, 0.5, 0.01) var lighten: float = 0.04:
	set(v): lighten = v; _sync()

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
	sm.set_shader_parameter("watercolor_enabled", true)
	sm.set_shader_parameter("watercolor_strength", strength)
	sm.set_shader_parameter("watercolor_bleed", bleed)
	sm.set_shader_parameter("watercolor_paper", paper)
	sm.set_shader_parameter("watercolor_grain", grain)
	sm.set_shader_parameter("watercolor_edge", edge)
	sm.set_shader_parameter("watercolor_saturation", paint_saturation)
	sm.set_shader_parameter("watercolor_detail", detail)
	sm.set_shader_parameter("watercolor_lighten", lighten)
