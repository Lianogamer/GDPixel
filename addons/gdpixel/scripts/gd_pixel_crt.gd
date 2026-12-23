@tool
class_name GDPixelCRT
extends ColorRect

## Easy CRT/VFX filter overlay (screen or area).

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")

@export_group("CRT / VFX")
@export_range(0.0, 2.0, 0.01) var strength: float = 1.0:
	set(v): strength = v; _sync()
@export_range(0.0, 10.0, 0.1) var chromatic: float = 1.5:
	set(v): chromatic = v; _sync()
@export_range(0.0, 2.0, 0.01) var vignette: float = 0.35:
	set(v): vignette = v; _sync()
@export_range(0.0, 1.0, 0.01) var noise: float = 0.05:
	set(v): noise = v; _sync()
@export_range(0.0, 1.0, 0.01) var scanlines: float = 0.0:
	set(v): scanlines = v; _sync()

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
	sm.set_shader_parameter("scanline_strength", scanlines)
	sm.set_shader_parameter("crt_enabled", true)
	sm.set_shader_parameter("crt_strength", strength)
	sm.set_shader_parameter("crt_chromatic", chromatic)
	sm.set_shader_parameter("crt_vignette", vignette)
	sm.set_shader_parameter("crt_noise", noise)
