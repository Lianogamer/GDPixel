@tool
class_name GDPixelObject3D
extends SubViewportContainer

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


func get_pixel_viewport() -> SubViewport:
	_ensure_viewport()
	return _viewport


func get_pivot() -> Node3D:
	_ensure_pivot()
	return _pivot
