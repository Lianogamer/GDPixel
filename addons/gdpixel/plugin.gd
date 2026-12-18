@tool
extends EditorPlugin


func _enter_tree() -> void:
	add_custom_type(
		"GDPixel",
		"Node",
		preload("res://addons/gdpixel/scripts/gd_pixel.gd"),
		null
	)
	add_custom_type(
		"GDPixelOverlay",
		"ColorRect",
		preload("res://addons/gdpixel/scripts/gd_pixel_overlay.gd"),
		null
	)
	add_custom_type(
		"GDPixelScene3D",
		"SubViewportContainer",
		preload("res://addons/gdpixel/scripts/gd_pixel_scene_3d.gd"),
		null
	)
	add_custom_type(
		"GDPixelObject3D",
		"SubViewportContainer",
		preload("res://addons/gdpixel/scripts/gd_pixel_object_3d.gd"),
		null
	)


func _exit_tree() -> void:
	remove_custom_type("GDPixel")
	remove_custom_type("GDPixelOverlay")
	remove_custom_type("GDPixelScene3D")
	remove_custom_type("GDPixelObject3D")
