@tool
class_name GDPixel
extends Node

## Universal pixelation component.
##
## How to use (easy mode):
##   - Add as a child of a MeshInstance3D  -> pixelates that 3D object.
##   - Add as a child of a Sprite2D/CanvasItem -> pixelates that 2D object.
##   - Add anywhere and set mode to SCREEN -> creates a full-screen/area overlay.
##
## You can also set `target` to point at any node.

enum Mode {
	AUTO,        ## Detect from target/parent.
	SCREEN,      ## Full-screen or area post-process overlay.
	CANVAS_ITEM, ## Pixelate a 2D CanvasItem's texture.
	OBJECT_3D,   ## Pixelate a 3D MeshInstance3D (material shader).
}

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")
const SHADER_CANVAS: Shader = preload("res://addons/gdpixel/shaders/pixelate_canvas_item.gdshader")
const SHADER_3D: Shader = preload("res://addons/gdpixel/shaders/pixelate_3d.gdshader")

@export_group("Target")
## What to pixelate. AUTO detects from the parent/target.
@export var mode: Mode = Mode.AUTO:
	set(value):
		mode = value
		if is_inside_tree():
			_rebuild()

## Node to pixelate. Leave empty to use the parent node.
@export var target: NodePath = NodePath(""):
	set(value):
		target = value
		if is_inside_tree():
			_rebuild()

## Also apply to matching children (recursive).
@export var apply_to_children: bool = true:
	set(value):
		apply_to_children = value
		if is_inside_tree():
			_rebuild()

## Include the target node itself (if it matches).
@export var include_self: bool = true:
	set(value):
		include_self = value
		if is_inside_tree():
			_rebuild()

## Optional: pixelate all nodes in this group (scene-wide). When set, this is used in addition to target.
@export var target_group: StringName = &"":
	set(value):
		target_group = value
		if is_inside_tree():
			_rebuild()

@export_group("Pixelation")
## Pixel block size (screen/2D pixels, or texture grid for 3D UV mode).
@export_range(1.0, 128.0, 1.0) var pixel_size: float = 4.0:
	set(value):
		pixel_size = value
		_sync_all()

## Color quantization steps per channel (0 = off). Lower = more retro.
@export_range(0, 256, 1) var color_steps: int = 0:
	set(value):
		color_steps = value
		_sync_all()

## Dithering strength (0 = off). Works best with color_steps.
@export_range(0.0, 1.0, 0.01) var dither: float = 0.0:
	set(value):
		dither = value
		_sync_all()

## Blend between original (0) and pixelated (1).
@export_range(0.0, 1.0, 0.01) var mix_amount: float = 1.0:
	set(value):
		mix_amount = value
		_sync_all()

@export_group("Color / Look")
## Contrast adjustment (1 = unchanged).
@export_range(0.0, 3.0, 0.01) var contrast: float = 1.0:
	set(value):
		contrast = value
		_sync_all()

## Brightness adjustment (0 = unchanged).
@export_range(-1.0, 1.0, 0.01) var brightness: float = 0.0:
	set(value):
		brightness = value
		_sync_all()

## Saturation adjustment (1 = unchanged).
@export_range(0.0, 3.0, 0.01) var saturation: float = 1.0:
	set(value):
		saturation = value
		_sync_all()

## Scanline darkening strength (0 = off).
@export_range(0.0, 1.0, 0.01) var scanline_strength: float = 0.0:
	set(value):
		scanline_strength = value
		_sync_all()

## Optional 1D palette texture (luminance-mapped). Leave empty to disable.
@export var palette_texture: Texture2D:
	set(value):
		palette_texture = value
		_sync_all()

## Number of palette colors to sample from palette_texture.
@export_range(2, 256, 1) var palette_size: int = 16:
	set(value):
		palette_size = value
		_sync_all()

## Palette mapping mode: 0 = luminance, 1 = nearest RGB.
@export_enum("Luminance", "Nearest RGB") var palette_mode: int = 0:
	set(value):
		palette_mode = value
		_sync_all()

@export_group("Drawn Filter")
## Enable hand-drawn/sketch look.
@export var drawn_enabled: bool = false:
	set(value):
		drawn_enabled = value
		_sync_all()

## Drawn style: Sketch / Ink / Comic.
@export_enum("Sketch", "Ink", "Comic", "Woodcut", "Chalk", "Mosaic", "Glass", "Pointillism", "Crayon", "Blueprint", "Risograph", "Stained Glass", "Halftone", "VHS", "Thermal", "Night Vision", "Game Boy", "Sepia", "Neon", "Pop Art", "Cross-stitch", "Knit", "Beads", "Quilt", "ASCII", "Jigsaw", "Lego", "Camo", "Tie-Dye", "Holographic", "Marble", "Wood Grain", "Rust", "Photocopy", "Dot Matrix", "Etching", "Clay", "Felt", "Paper Cutout", "Low Poly", "Mondrian", "Sticker", "Spray", "Glitch", "Punch Card", "Cardboard") var drawn_mode: int = 0:
	set(value):
		drawn_mode = value
		_sync_all()

@export_range(0.0, 2.0, 0.01) var drawn_strength: float = 1.0:
	set(value):
		drawn_strength = value
		_sync_all()

## Outline intensity (screen/canvas).
@export_range(0.0, 4.0, 0.01) var drawn_outline: float = 1.2:
	set(value):
		drawn_outline = value
		_sync_all()

@export_range(0.0, 2.0, 0.01) var drawn_hatch: float = 0.8:
	set(value):
		drawn_hatch = value
		_sync_all()

@export_range(1.0, 64.0, 0.5) var drawn_hatch_scale: float = 16.0:
	set(value):
		drawn_hatch_scale = value
		_sync_all()

@export_range(0.0, 1.0, 0.01) var drawn_paper: float = 0.15:
	set(value):
		drawn_paper = value
		_sync_all()

@export_range(0.0, 1.0, 0.01) var drawn_ink: float = 0.35:
	set(value):
		drawn_ink = value
		_sync_all()

@export_range(0.0, 1.0, 0.01) var drawn_edge_threshold: float = 0.15:
	set(value):
		drawn_edge_threshold = value
		_sync_all()

@export_range(0.0, 4.0, 0.05) var drawn_wobble: float = 0.6:
	set(value):
		drawn_wobble = value
		_sync_all()

@export_range(2, 12, 1) var drawn_comic_bands: int = 4:
	set(value):
		drawn_comic_bands = value
		_sync_all()

@export var drawn_mono: bool = false:
	set(value):
		drawn_mono = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var drawn_detail: float = 0.35:
	set(value):
		drawn_detail = value
		_sync_all()
@export_range(0.0, 3.0, 0.01) var drawn_contrast: float = 1.0:
	set(value):
		drawn_contrast = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var drawn_random: float = 0.45:
	set(value):
		drawn_random = value
		_sync_all()
@export_range(0.0, 999.0, 1.0) var drawn_seed: float = 0.0:
	set(value):
		drawn_seed = value
		_sync_all()

@export_group("Cardboard Style")
## Cardboard colour palette. "Custom Colors" uses the colour pickers below; presets override them.
@export_enum("Custom Colors", "Kraft Classic", "Dark Kraft", "White / Ivory", "Charcoal", "Fire Red", "Cobalt Blue", "Forest Green", "Sunflower Yellow", "Tangerine Orange", "Grape Purple", "Bubblegum Pink", "Ocean Teal", "Recycled Grey", "Vintage Sepia", "Midnight Navy", "Rainbow Board", "Pastel Rainbow") var cardboard_palette: int = 0:
	set(v): cardboard_palette = v; _sync_all()
@export var cardboard_base_color: Color = Color(0.795, 0.625, 0.405):
	set(v): cardboard_base_color = v; _sync_all()
@export var cardboard_piece_color: Color = Color(0.90, 0.77, 0.55):
	set(v): cardboard_piece_color = v; _sync_all()
@export var cardboard_ink_color: Color = Color(1.0, 1.0, 1.0):
	set(v): cardboard_ink_color = v; _sync_all()
@export var cardboard_single_ink_color: Color = Color(0.16, 0.09, 0.055):
	set(v): cardboard_single_ink_color = v; _sync_all()
@export var cardboard_tape_color: Color = Color(0.98, 0.94, 0.78):
	set(v): cardboard_tape_color = v; _sync_all()
@export var cardboard_stamp_color: Color = Color(0.20, 0.12, 0.08):
	set(v): cardboard_stamp_color = v; _sync_all()
@export var cardboard_label_color: Color = Color(0.96, 0.93, 0.84):
	set(v): cardboard_label_color = v; _sync_all()
@export_enum("Full Color", "Vivid Print", "Pastel Print", "Single Ink") var cardboard_ink_mode: int = 0:
	set(v): cardboard_ink_mode = v; _sync_all()
@export_range(0.0, 2.0, 0.01) var cardboard_ink_strength: float = 1.0:
	set(v): cardboard_ink_strength = v; _sync_all()
@export_range(0.0, 2.0, 0.01) var cardboard_flutes: float = 1.0:
	set(v): cardboard_flutes = v; _sync_all()
@export_range(0.4, 2.5, 0.05) var cardboard_flute_scale: float = 1.0:
	set(v): cardboard_flute_scale = v; _sync_all()
@export_enum("Auto (Seed)", "Horizontal", "Vertical", "Diagonal") var cardboard_flute_dir: int = 0:
	set(v): cardboard_flute_dir = v; _sync_all()
@export_range(0.0, 1.5, 0.01) var cardboard_creases: float = 1.0:
	set(v): cardboard_creases = v; _sync_all()
@export_range(0.0, 1.5, 0.01) var cardboard_tape: float = 1.0:
	set(v): cardboard_tape = v; _sync_all()
@export_range(0.4, 2.0, 0.01) var cardboard_tape_width: float = 1.0:
	set(v): cardboard_tape_width = v; _sync_all()
@export_range(0.0, 1.5, 0.01) var cardboard_tear: float = 1.0:
	set(v): cardboard_tear = v; _sync_all()
@export_range(0.0, 2.0, 0.01) var cardboard_wear: float = 1.0:
	set(v): cardboard_wear = v; _sync_all()
@export_range(0.0, 1.5, 0.01) var cardboard_cutout: float = 1.0:
	set(v): cardboard_cutout = v; _sync_all()
@export_range(0.0, 1.5, 0.01) var cardboard_shadow: float = 1.0:
	set(v): cardboard_shadow = v; _sync_all()
@export_range(0.0, 1.0, 0.01) var cardboard_rainbow: float = 0.0:
	set(v): cardboard_rainbow = v; _sync_all()
@export_range(0.0, 1.0, 0.01) var cardboard_label: float = 0.0:
	set(v): cardboard_label = v; _sync_all()
@export_enum("None", "This Way Up", "Fragile", "Recycle") var cardboard_stamp: int = 0:
	set(v): cardboard_stamp = v; _sync_all()
@export_range(0.5, 2.0, 0.05) var cardboard_stamp_scale: float = 1.0:
	set(v): cardboard_stamp_scale = v; _sync_all()

@export_group("Newspaper Filter")
@export var newspaper_enabled: bool = false:
	set(value):
		newspaper_enabled = value
		_sync_all()

@export_range(0.0, 2.0, 0.01) var newspaper_strength: float = 1.0:
	set(value):
		newspaper_strength = value
		_sync_all()

@export_range(1.0, 32.0, 0.5) var newspaper_scale: float = 7.5:
	set(value):
		newspaper_scale = value
		_sync_all()

@export_range(0.1, 4.0, 0.01) var newspaper_contrast: float = 1.15:
	set(value):
		newspaper_contrast = value
		_sync_all()

@export_range(0.0, 1.0, 0.01) var newspaper_mono: float = 1.0:
	set(value):
		newspaper_mono = value
		_sync_all()

@export_range(0.0, 1.0, 0.01) var newspaper_paper: float = 0.15:
	set(value):
		newspaper_paper = value
		_sync_all()

@export_range(0.0, 3.14159, 0.01) var newspaper_angle: float = 0.52:
	set(value):
		newspaper_angle = value
		_sync_all()

@export var newspaper_color: bool = false:
	set(value):
		newspaper_color = value
		_sync_all()

@export var newspaper_invert: bool = false:
	set(value):
		newspaper_invert = value
		_sync_all()
@export_range(0.01, 0.5, 0.01) var newspaper_dot_softness: float = 0.08:
	set(value):
		newspaper_dot_softness = value
		_sync_all()
@export_range(0.0, 2.0, 0.01) var newspaper_ink_strength: float = 1.0:
	set(value):
		newspaper_ink_strength = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var newspaper_background: float = 0.0:
	set(value):
		newspaper_background = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var newspaper_detail: float = 0.0:
	set(value):
		newspaper_detail = value
		_sync_all()

@export_group("Watercolor Filter")
@export var watercolor_enabled: bool = false:
	set(value):
		watercolor_enabled = value
		_sync_all()
@export_range(0.0, 2.0, 0.01) var watercolor_strength: float = 1.0:
	set(value):
		watercolor_strength = value
		_sync_all()
@export_range(0.0, 8.0, 0.1) var watercolor_bleed: float = 3.0:
	set(value):
		watercolor_bleed = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var watercolor_paper: float = 0.35:
	set(value):
		watercolor_paper = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var watercolor_grain: float = 0.08:
	set(value):
		watercolor_grain = value
		_sync_all()
@export_range(0.0, 2.0, 0.01) var watercolor_edge: float = 0.6:
	set(value):
		watercolor_edge = value
		_sync_all()
@export_range(0.0, 3.0, 0.01) var watercolor_saturation: float = 1.22:
	set(value):
		watercolor_saturation = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var watercolor_detail: float = 0.30:
	set(value):
		watercolor_detail = value
		_sync_all()
@export_range(-0.5, 0.5, 0.01) var watercolor_lighten: float = 0.04:
	set(value):
		watercolor_lighten = value
		_sync_all()


@export_group("CRT / VFX")
@export var crt_enabled: bool = false:
	set(value):
		crt_enabled = value
		_sync_all()
@export_range(0.0, 2.0, 0.01) var crt_strength: float = 1.0:
	set(value):
		crt_strength = value
		_sync_all()
@export_range(0.0, 10.0, 0.1) var crt_chromatic: float = 1.5:
	set(value):
		crt_chromatic = value
		_sync_all()
@export_range(0.0, 2.0, 0.01) var crt_vignette: float = 0.35:
	set(value):
		crt_vignette = value
		_sync_all()
@export_range(0.0, 1.0, 0.01) var crt_noise: float = 0.05:
	set(value):
		crt_noise = value
		_sync_all()
@export_group("3D")
## Texture snap resolution for 3D objects. Lower = chunkier. 0 disables UV snapping.
@export_range(0.0, 1024.0, 1.0) var pixel_resolution_3d: float = 128.0:
	set(value):
		pixel_resolution_3d = value
		_sync_all()

## Vertex snap in screen space for chunky PS1/Megabonk silhouette. 0 disables.
@export_range(0.0, 640.0, 1.0) var vertex_snap: float = 0.0:
	set(value):
		vertex_snap = value
		_sync_all()

## Affine texture warp strength for retro PS1 feel (0 = off).
@export_range(0.0, 1.0, 0.01) var affine_strength: float = 0.0:
	set(value):
		affine_strength = value
		_sync_all()

## Alpha scissor threshold for cutout materials (0 = disabled).
@export_range(0.0, 1.0, 0.01) var alpha_scissor: float = 0.0:
	set(value):
		alpha_scissor = value
		_sync_all()

## Preserve original material properties when auto-applying to MeshInstance3D.
@export var preserve_material: bool = true:
	set(value):
		preserve_material = value
		if is_inside_tree():
			_rebuild()

## Use material_override (true) or surface override slot 0 (false) for 3D meshes.
@export var override_all_surfaces: bool = true:
	set(value):
		override_all_surfaces = value
		if is_inside_tree():
			_rebuild()

@export_group("Screen Overlay")
## Make the screen overlay cover the full viewport.
@export var full_screen: bool = true:
	set(value):
		full_screen = value
		_sync_overlay_layout()

## Layer for the screen overlay CanvasLayer.
@export_range(-128, 128, 1) var overlay_layer: int = 100:
	set(value):
		overlay_layer = value
		_sync_overlay_layout()

## When true, overlay blocks no mouse input.
@export var overlay_ignore_mouse: bool = true:
	set(value):
		overlay_ignore_mouse = value
		_sync_overlay_layout()

@export_group("State")
@export var enabled: bool = true:
	set(value):
		enabled = value
		_apply_enabled()

var _overlay_layer_node: CanvasLayer
var _overlay_rect: ColorRect
var _overlay_material: ShaderMaterial

# Track materials we applied so we can restore/refresh cleanly.
var _applied_meshes: Array[Dictionary] = []
var _applied_canvas_items: Array[Dictionary] = []


func _ready() -> void:
	_rebuild()


func _exit_tree() -> void:
	# Best effort cleanup for runtime-created overlay.
	_cleanup_overlay()
	# Do not forcibly restore mesh materials on exit during normal scene teardown;
	# rebuilding/ready handles state.


func _resolve_target() -> Node:
	if target.is_empty():
		return get_parent()
	return get_node_or_null(target)


func _resolve_mode() -> Mode:
	if mode != Mode.AUTO:
		return mode
	var t := _resolve_target()
	if t == null:
		return Mode.SCREEN
	if t is GeometryInstance3D:
		return Mode.OBJECT_3D
	if t is CanvasItem:
		# For normal CanvasItems, pixelate the item.
		return Mode.CANVAS_ITEM
	if t is Node3D:
		return Mode.OBJECT_3D
	return Mode.SCREEN


func _rebuild() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return
	_clear_applied_materials()
	_cleanup_overlay()

	if not enabled:
		return

	# Group mode: apply to all matching nodes in group (can be combined with target).
	if target_group != &"":
		_apply_to_group(target_group)

	var resolved := _resolve_mode()
	match resolved:
		Mode.SCREEN:
			# If a group was used, don't also force a screen overlay unless explicitly requested.
			if target_group == &"" or mode == Mode.SCREEN:
				_build_overlay()
		Mode.CANVAS_ITEM:
			_apply_to_canvas_target()
		Mode.OBJECT_3D:
			_apply_to_3d_target()
		_:
			if target_group == &"":
				_build_overlay()


func _apply_enabled() -> void:
	if not is_inside_tree():
		return
	# Rebuild is simplest and guarantees clean state.
	_rebuild()


# -------------------------
# Screen overlay
# -------------------------

func _build_overlay() -> void:
	_overlay_material = ShaderMaterial.new()
	_overlay_material.shader = SHADER_SCREEN

	_overlay_rect = ColorRect.new()
	_overlay_rect.name = "GDPixelOverlayRect"
	_overlay_rect.material = _overlay_material
	_overlay_rect.color = Color.WHITE
	_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE if overlay_ignore_mouse else Control.MOUSE_FILTER_PASS

	var t := _resolve_target()
	if full_screen:
		_overlay_layer_node = CanvasLayer.new()
		_overlay_layer_node.name = "GDPixelOverlayLayer"
		_overlay_layer_node.layer = overlay_layer
		add_child(_overlay_layer_node)
		_overlay_layer_node.add_child(_overlay_rect)
		_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_overlay_rect.set_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		# Area mode: attach rect to target control if possible, else to self as CanvasLayer.
		if t is Control:
			(t as Control).add_child(_overlay_rect)
			_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			_overlay_rect.set_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			_overlay_layer_node = CanvasLayer.new()
			_overlay_layer_node.name = "GDPixelOverlayLayer"
			_overlay_layer_node.layer = overlay_layer
			add_child(_overlay_layer_node)
			_overlay_layer_node.add_child(_overlay_rect)
			_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)

	_sync_overlay_layout()
	_sync_all()


func _cleanup_overlay() -> void:
	if is_instance_valid(_overlay_rect):
		_overlay_rect.queue_free()
	_overlay_rect = null
	if is_instance_valid(_overlay_layer_node):
		_overlay_layer_node.queue_free()
	_overlay_layer_node = null
	_overlay_material = null


func _sync_overlay_layout() -> void:
	if is_instance_valid(_overlay_layer_node):
		_overlay_layer_node.layer = overlay_layer
	if is_instance_valid(_overlay_rect):
		_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE if overlay_ignore_mouse else Control.MOUSE_FILTER_PASS
		if full_screen:
			_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			_overlay_rect.set_offsets_preset(Control.PRESET_FULL_RECT)


func _apply_to_group(group_name: StringName) -> void:
	var nodes := get_tree().get_nodes_in_group(group_name)
	for n in nodes:
		if n is GeometryInstance3D:
			_apply_3d_material(n as GeometryInstance3D)
		elif n is CanvasItem and not (n is Control and mode == Mode.SCREEN):
			# Avoid pixelating our own overlay.
			if n == _overlay_rect:
				continue
			# For Controls in screen workflows, skip unless explicitly canvas mode.
			if n is Control and mode == Mode.AUTO:
				# Heuristic: pixelate visible controls/canvasitems that are not containers only? just pixelate.
				pass
			_apply_canvas_material(n as CanvasItem)
	_sync_all()


# -------------------------
# 2D canvas item pixelation
# -------------------------

func _apply_to_canvas_target() -> void:
	var t := _resolve_target()
	if t == null:
		return
	if t is CanvasItem:
		_apply_canvas_material(t as CanvasItem)
	# Also apply to CanvasItem children when requested.
	if apply_to_children:
		for child in _collect_children_recursive(t):
			if child is CanvasItem and child != t:
				# Avoid applying to our own overlay rect.
				if child == _overlay_rect:
					continue
				_apply_canvas_material(child as CanvasItem)
	_sync_all()


func _apply_canvas_material(item: CanvasItem) -> void:
	# Skip controls that are likely containers for overlay internals.
	if item == _overlay_rect:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_CANVAS
	var prev := item.material
	item.material = mat
	_applied_canvas_items.append({
		"node": item,
		"material": mat,
		"previous": prev,
	})


# -------------------------
# 3D object pixelation
# -------------------------

func _apply_to_3d_target() -> void:
	var t := _resolve_target()
	if t == null:
		return

	var nodes: Array[GeometryInstance3D] = []
	if include_self and t is GeometryInstance3D:
		nodes.append(t as GeometryInstance3D)
	if apply_to_children:
		for child in _collect_children_recursive(t):
			if child is GeometryInstance3D:
				var g := child as GeometryInstance3D
				if not nodes.has(g):
					nodes.append(g)

	for g in nodes:
		_apply_3d_material(g)

	_sync_all()


func _apply_3d_material(node: GeometryInstance3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_3D

	var prev_override: Material = node.material_override
	var prev_surface0: Material = null
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			prev_surface0 = mi.get_surface_override_material(0)

	if preserve_material:
		_copy_3d_source_properties(node, mat, prev_surface0)

	if override_all_surfaces:
		node.material_override = mat
	else:
		# Best effort for mesh instances; other GeometryInstance3D types may ignore surface index.
		if node is MeshInstance3D:
			(node as MeshInstance3D).set_surface_override_material(0, mat)
		else:
			node.material_override = mat

	_applied_meshes.append({
		"node": node,
		"material": mat,
		"previous_override": prev_override,
		"previous_surface0": prev_surface0,
		"override_all": override_all_surfaces,
	})


func _copy_3d_source_properties(node: GeometryInstance3D, dst: ShaderMaterial, prev_surface0: Material) -> void:
	var src: Material = prev_surface0
	if src == null and node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			src = mi.mesh.surface_get_material(0)
	if src == null:
		src = node.material_override

	if src is StandardMaterial3D:
		var sm := src as StandardMaterial3D
		if sm.albedo_texture != null:
			dst.set_shader_parameter("albedo_texture", sm.albedo_texture)
		dst.set_shader_parameter("albedo_color", sm.albedo_color)
		dst.set_shader_parameter("roughness", sm.roughness)
		dst.set_shader_parameter("metallic", sm.metallic)
		if sm.emission_enabled:
			dst.set_shader_parameter("emission_color", sm.emission)
			dst.set_shader_parameter("emission_energy", sm.emission_energy_multiplier)
	elif src is ShaderMaterial:
		var s := src as ShaderMaterial
		# Best-effort copy of common parameter names.
		for p in ["albedo_texture", "albedo_color", "roughness", "metallic", "emission_color", "emission_energy"]:
			var v = s.get_shader_parameter(p)
			if v != null:
				dst.set_shader_parameter(p, v)


func _clear_applied_materials() -> void:
	# Restore canvas items.
	for entry in _applied_canvas_items:
		var node: Variant = entry.get("node")
		if is_instance_valid(node) and node is CanvasItem:
			var prev: Variant = entry.get("previous")
			(node as CanvasItem).material = prev if prev is Material else null
	_applied_canvas_items.clear()

	# Restore meshes / geometry instances.
	for entry in _applied_meshes:
		var node_v: Variant = entry.get("node")
		if is_instance_valid(node_v) and node_v is GeometryInstance3D:
			var g := node_v as GeometryInstance3D
			var override_all: bool = bool(entry.get("override_all", true))
			var prev_override: Variant = entry.get("previous_override")
			var prev_surface0: Variant = entry.get("previous_surface0")
			if override_all:
				g.material_override = prev_override if prev_override is Material else null
			else:
				if g is MeshInstance3D:
					(g as MeshInstance3D).set_surface_override_material(0, prev_surface0 if prev_surface0 is Material else null)
				else:
					g.material_override = prev_override if prev_override is Material else null
	_applied_meshes.clear()


# -------------------------
# Sync
# -------------------------

func _sync_all() -> void:
	_sync_overlay_material()
	_sync_canvas_materials()
	_sync_3d_materials()


func _sync_overlay_material() -> void:
	if _overlay_material == null:
		return
	_overlay_material.set_shader_parameter("pixel_size", pixel_size)
	_overlay_material.set_shader_parameter("color_steps", color_steps)
	_overlay_material.set_shader_parameter("dither", dither)
	_overlay_material.set_shader_parameter("mix_amount", mix_amount)
	_overlay_material.set_shader_parameter("contrast", contrast)
	_overlay_material.set_shader_parameter("brightness", brightness)
	_overlay_material.set_shader_parameter("saturation", saturation)
	_overlay_material.set_shader_parameter("scanline_strength", scanline_strength)
	_overlay_material.set_shader_parameter("use_palette", palette_texture != null)
	_overlay_material.set_shader_parameter("palette_texture", palette_texture)
	_overlay_material.set_shader_parameter("palette_size", palette_size)
	_overlay_material.set_shader_parameter("palette_mode", palette_mode)
	_overlay_material.set_shader_parameter("drawn_enabled", drawn_enabled)
	_overlay_material.set_shader_parameter("drawn_mode", drawn_mode)
	_overlay_material.set_shader_parameter("drawn_strength", drawn_strength)
	_overlay_material.set_shader_parameter("drawn_outline", drawn_outline)
	_overlay_material.set_shader_parameter("drawn_hatch", drawn_hatch)
	_overlay_material.set_shader_parameter("drawn_hatch_scale", drawn_hatch_scale)
	_overlay_material.set_shader_parameter("drawn_paper", drawn_paper)
	_overlay_material.set_shader_parameter("drawn_ink", drawn_ink)
	_overlay_material.set_shader_parameter("drawn_edge_threshold", drawn_edge_threshold)
	_overlay_material.set_shader_parameter("drawn_wobble", drawn_wobble)
	_overlay_material.set_shader_parameter("drawn_comic_bands", drawn_comic_bands)
	_overlay_material.set_shader_parameter("drawn_mono", drawn_mono)
	_overlay_material.set_shader_parameter("drawn_detail", drawn_detail)
	_overlay_material.set_shader_parameter("drawn_contrast", drawn_contrast)
	_overlay_material.set_shader_parameter("drawn_random", drawn_random)
	_overlay_material.set_shader_parameter("drawn_seed", drawn_seed)
	_overlay_material.set_shader_parameter("cardboard_palette", cardboard_palette)
	_overlay_material.set_shader_parameter("cardboard_base_color", Vector4(cardboard_base_color.r, cardboard_base_color.g, cardboard_base_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_piece_color", Vector4(cardboard_piece_color.r, cardboard_piece_color.g, cardboard_piece_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_ink_color", Vector4(cardboard_ink_color.r, cardboard_ink_color.g, cardboard_ink_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_single_ink_color", Vector4(cardboard_single_ink_color.r, cardboard_single_ink_color.g, cardboard_single_ink_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_tape_color", Vector4(cardboard_tape_color.r, cardboard_tape_color.g, cardboard_tape_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_stamp_color", Vector4(cardboard_stamp_color.r, cardboard_stamp_color.g, cardboard_stamp_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_label_color", Vector4(cardboard_label_color.r, cardboard_label_color.g, cardboard_label_color.b, 1.0))
	_overlay_material.set_shader_parameter("cardboard_ink_mode", cardboard_ink_mode)
	_overlay_material.set_shader_parameter("cardboard_ink_strength", cardboard_ink_strength)
	_overlay_material.set_shader_parameter("cardboard_flutes", cardboard_flutes)
	_overlay_material.set_shader_parameter("cardboard_flute_scale", cardboard_flute_scale)
	_overlay_material.set_shader_parameter("cardboard_flute_dir", cardboard_flute_dir)
	_overlay_material.set_shader_parameter("cardboard_creases", cardboard_creases)
	_overlay_material.set_shader_parameter("cardboard_tape", cardboard_tape)
	_overlay_material.set_shader_parameter("cardboard_tape_width", cardboard_tape_width)
	_overlay_material.set_shader_parameter("cardboard_tear", cardboard_tear)
	_overlay_material.set_shader_parameter("cardboard_wear", cardboard_wear)
	_overlay_material.set_shader_parameter("cardboard_cutout", cardboard_cutout)
	_overlay_material.set_shader_parameter("cardboard_shadow", cardboard_shadow)
	_overlay_material.set_shader_parameter("cardboard_rainbow", cardboard_rainbow)
	_overlay_material.set_shader_parameter("cardboard_label", cardboard_label)
	_overlay_material.set_shader_parameter("cardboard_stamp", cardboard_stamp)
	_overlay_material.set_shader_parameter("cardboard_stamp_scale", cardboard_stamp_scale)
	_overlay_material.set_shader_parameter("newspaper_enabled", newspaper_enabled)
	_overlay_material.set_shader_parameter("newspaper_strength", newspaper_strength)
	_overlay_material.set_shader_parameter("newspaper_scale", newspaper_scale)
	_overlay_material.set_shader_parameter("newspaper_contrast", newspaper_contrast)
	_overlay_material.set_shader_parameter("newspaper_mono", newspaper_mono)
	_overlay_material.set_shader_parameter("newspaper_paper", newspaper_paper)
	_overlay_material.set_shader_parameter("newspaper_angle", newspaper_angle)
	_overlay_material.set_shader_parameter("newspaper_color", newspaper_color)
	_overlay_material.set_shader_parameter("newspaper_invert", newspaper_invert)
	_overlay_material.set_shader_parameter("newspaper_dot_softness", newspaper_dot_softness)
	_overlay_material.set_shader_parameter("newspaper_ink_strength", newspaper_ink_strength)
	_overlay_material.set_shader_parameter("newspaper_background", newspaper_background)
	_overlay_material.set_shader_parameter("newspaper_detail", newspaper_detail)
	_overlay_material.set_shader_parameter("watercolor_enabled", watercolor_enabled)
	_overlay_material.set_shader_parameter("watercolor_strength", watercolor_strength)
	_overlay_material.set_shader_parameter("watercolor_bleed", watercolor_bleed)
	_overlay_material.set_shader_parameter("watercolor_paper", watercolor_paper)
	_overlay_material.set_shader_parameter("watercolor_grain", watercolor_grain)
	_overlay_material.set_shader_parameter("watercolor_edge", watercolor_edge)
	_overlay_material.set_shader_parameter("watercolor_saturation", watercolor_saturation)
	_overlay_material.set_shader_parameter("watercolor_detail", watercolor_detail)
	_overlay_material.set_shader_parameter("watercolor_lighten", watercolor_lighten)
	_overlay_material.set_shader_parameter("crt_enabled", crt_enabled)
	_overlay_material.set_shader_parameter("crt_strength", crt_strength)
	_overlay_material.set_shader_parameter("crt_chromatic", crt_chromatic)
	_overlay_material.set_shader_parameter("crt_vignette", crt_vignette)
	_overlay_material.set_shader_parameter("crt_noise", crt_noise)

func _sync_canvas_materials() -> void:
	for entry in _applied_canvas_items:
		var mat: Variant = entry.get("material")
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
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


func _sync_3d_materials() -> void:
	for entry in _applied_3d_materials():
		var sm := entry as ShaderMaterial
		sm.set_shader_parameter("pixel_resolution", pixel_resolution_3d)
		sm.set_shader_parameter("vertex_snap", vertex_snap)
		sm.set_shader_parameter("color_steps", color_steps)
		sm.set_shader_parameter("dither", dither)
		sm.set_shader_parameter("affine_strength", affine_strength)
		sm.set_shader_parameter("alpha_scissor", alpha_scissor)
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
		# Keep albedo/roughness/metallic/emission as captured.


func _applied_3d_materials() -> Array:
	var out: Array = []
	for entry in _applied_meshes:
		var mat: Variant = entry.get("material")
		if mat is ShaderMaterial:
			out.append(mat)
	return out


func _collect_children_recursive(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child in cur.get_children():
			out.append(child)
			stack.push_back(child)
	return out


## Re-apply pixelation (useful if the target's mesh/material changed at runtime).
func refresh() -> void:
	_rebuild()
