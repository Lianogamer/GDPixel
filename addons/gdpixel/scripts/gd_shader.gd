@tool
class_name GDShader
extends ColorRect

## Unified GDPixel filter overlay (screen or area).
##
## One ColorRect for every GDPixel screen filter:
##   - Pick a preset in `filter` (Pixelation, Sketch, Ink, Comic, Woodcut, ...,
##     Watercolor, Newspaper, CRT).
##   - Pick `Custom (Layers)` to switch layers on/off and combine them freely.
##
## - full_screen = true: filters the whole screen behind this rect.
## - full_screen = false: filters only this rect's area.
##
## Tip: place under a CanvasLayer for reliable full-screen coverage.
## Use `next_filter()` / `previous_filter()` / `toggle_enabled()` from code
## (or bind them to input actions) to cycle through all filters at runtime.

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")

enum Filter {
	OFF,         ## No filter, original image.
	PIXELATION,  ## Classic retro pixelation.
	SKETCH,      ## Pencil sketch on paper.
	INK,         ## Ink outlines with watercolor wash.
	COMIC,       ## Cel-shaded comic look.
	WOODCUT,     ## Woodcut / linocut print.
	CHALK,       ## Chalk on a dark board.
	MOSAIC,      ## Mosaic tiles.
	GLASS,       ## Rippled / frosted glass.
	POINTILLISM, ## Pointillism dabs.
	CRAYON,      ## Wax crayon on paper.
	BLUEPRINT,   ## Blueprint drawing.
	RISOGRAPH,   ## Risograph spot-ink print.
	STAINED,     ## Stained glass.
	HALFTONE,  ## CMYK halftone dots.
	VHS,  ## VHS tape wobble.
	THERMAL,  ## Thermal camera.
	NIGHTVISION,  ## Green night vision.
	GAMEBOY,  ## Game Boy LCD.
	SEPIA,  ## Old sepia photo.
	NEON,  ## Neon sign glow.
	POPART,  ## Warhol pop art.
	CROSSSTITCH,  ## Cross-stitch embroidery.
	KNIT,  ## Knitted wool.
	BEADS,  ## Perler beads.
	QUILT,  ## Patchwork quilt.
	ASCII,  ## ASCII terminal.
	JIGSAW,  ## Jigsaw puzzle.
	LEGO,  ## Toy bricks.
	CAMO,  ## Military camouflage.
	TIEDYE,  ## Tie-dye swirl.
	HOLOGRAPHIC,  ## Holographic foil.
	MARBLE,  ## Marble stone.
	WOODGRAIN,  ## Wood grain.
	RUST,  ## Rusted metal.
	PHOTOCOPY,  ## Photocopy / Xerox.
	DOTMATRIX,  ## Dot matrix print.
	ETCHING,  ## Engraving / etching.
	CLAY,  ## Claymation.
	FELT,  ## Felt fabric.
	PAPERCUTOUT,  ## Paper cutout layers.
	LOWPOLY,  ## Low-poly facets.
	MONDRIAN,  ## Mondrian painting.
	STICKER,  ## Die-cut sticker.
	SPRAY,  ## Spray paint.
	GLITCH,  ## Datamosh glitch.
	PUNCHCARD,  ## Punch card.
	CARDBOARD,  ## Cardboard / kraft paper.
	WATERCOLOR,  ## Canvas painting / watercolor.
	NEWSPAPER,   ## Newspaper halftone.
	CRT,         ## CRT / VFX.
	CUSTOM,      ## Combine layers with the `*_enabled` toggles below.
}

const FILTER_NAMES: PackedStringArray = [
	"Off",
	"Pixelation",
	"Sketch",
	"Ink",
	"Comic",
	"Woodcut",
	"Chalk",
	"Mosaic",
	"Glass",
	"Pointillism",
	"Crayon",
	"Blueprint",
	"Risograph",
	"Stained Glass",
	"Halftone",
	"VHS",
	"Thermal",
	"Night Vision",
	"Game Boy",
	"Sepia",
	"Neon",
	"Pop Art",
	"Cross-stitch",
	"Knit",
	"Beads",
	"Quilt",
	"ASCII",
	"Jigsaw",
	"Lego",
	"Camo",
	"Tie-Dye",
	"Holographic",
	"Marble",
	"Wood Grain",
	"Rust",
	"Photocopy",
	"Dot Matrix",
	"Etching",
	"Clay",
	"Felt",
	"Paper Cutout",
	"Low Poly",
	"Mondrian",
	"Sticker",
	"Spray",
	"Glitch",
	"Punch Card",
	"Cardboard",
	"Watercolor",
	"Newspaper",
	"CRT",
	"Custom",
]

var _preset_lock: bool = false

@export_group("GDShader")
## Master on/off switch.
@export var enabled: bool = true:
	set(v):
		enabled = v
		visible = enabled

## Active filter preset. `Custom (Layers)` enables the layer toggles below.
@export_enum(
	"Off",
	"Pixelation",
	"Sketch",
	"Ink",
	"Comic",
	"Woodcut",
	"Chalk",
	"Mosaic",
	"Glass",
	"Pointillism",
	"Crayon",
	"Blueprint",
	"Risograph",
	"Stained Glass",
	"Halftone",
	"VHS",
	"Thermal",
	"Night Vision",
	"Game Boy",
	"Sepia",
	"Neon",
	"Pop Art",
	"Cross-stitch",
	"Knit",
	"Beads",
	"Quilt",
	"ASCII",
	"Jigsaw",
	"Lego",
	"Camo",
	"Tie-Dye",
	"Holographic",
	"Marble",
	"Wood Grain",
	"Rust",
	"Photocopy",
	"Dot Matrix",
	"Etching",
	"Clay",
	"Felt",
	"Paper Cutout",
	"Low Poly",
	"Mondrian",
	"Sticker",
	"Spray",
	"Glitch",
	"Punch Card",
	"Cardboard",
	"Watercolor / Painting",
	"Newspaper / Halftone",
	"CRT / VFX",
	"Custom (Layers)"
) var filter: int = Filter.PIXELATION:
	set(v):
		v = clampi(v, 0, Filter.CUSTOM)
		if filter == v:
			return
		filter = v
		_apply_filter_preset()
		notify_property_list_changed()
		_sync()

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

@export_group("Global Strength")
## Overall strength of the selected filter (1 = default, 0 = off, 2 = double).
@export_range(0.0, 2.0, 0.01) var filter_strength: float = 1.0:
	set(v):
		filter_strength = v
		_sync()

## Scales all procedural pattern sizes (strokes, tiles, dabs, dots).
@export_range(0.25, 4.0, 0.05) var pattern_scale: float = 1.0:
	set(v):
		pattern_scale = v
		_sync()

@export_group("Quick Actions")
## Switch to the next filter without touching the inspector dropdown.
@export_tool_button("Nächster Filter", "ArrowRight") var _next_filter_action: Callable = next_filter
## Switch to the previous filter.
@export_tool_button("Vorheriger Filter", "ArrowLeft") var _prev_filter_action: Callable = previous_filter
## Re-roll the random pattern (new seed) for the procedural styles.
@export_tool_button("Muster neu würfeln", "Reload") var _randomize_action: Callable = randomize_seed

@export_group("Pixelation")
## Pixel block size in screen pixels (Pixelation preset and Custom mode).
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

## Blend between original (0) and filtered result (1).
@export_range(0.0, 1.0, 0.01) var mix_amount: float = 1.0:
	set(v):
		mix_amount = v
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

@export_group("Drawn / Style Settings")
## Drawn style (set automatically by the matching filter preset; selectable in Custom mode).
@export_enum("Sketch", "Ink", "Comic", "Woodcut", "Chalk", "Mosaic", "Glass", "Pointillism", "Crayon", "Blueprint", "Risograph", "Stained Glass", "Halftone", "VHS", "Thermal", "Night Vision", "Game Boy", "Sepia", "Neon", "Pop Art", "Cross-stitch", "Knit", "Beads", "Quilt", "ASCII", "Jigsaw", "Lego", "Camo", "Tie-Dye", "Holographic", "Marble", "Wood Grain", "Rust", "Photocopy", "Dot Matrix", "Etching", "Clay", "Felt", "Paper Cutout", "Low Poly", "Mondrian", "Sticker", "Spray", "Glitch", "Punch Card", "Cardboard") var drawn_mode: int = 0:
	set(v):
		v = clampi(v, 0, 45)
		if drawn_mode == v:
			return
		drawn_mode = v
		if _preset_lock:
			return
		if filter >= Filter.SKETCH and filter <= Filter.CARDBOARD:
			filter = v + Filter.SKETCH
			return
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

## Randomness amount for the procedural styles (stroke/tile/dab jitter).
@export_range(0.0, 1.0, 0.01) var drawn_random: float = 0.45:
	set(v):
		drawn_random = v
		_sync()

## Seed to re-roll the random pattern.
@export_range(0.0, 999.0, 1.0) var drawn_seed: float = 0.0:
	set(v):
		drawn_seed = v
		_sync()

@export_group("Newspaper Filter")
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

@export_group("CRT / VFX")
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

@export_group("Custom / Layers")
## Only used when `filter` is `Custom (Layers)`.
@export var pixelate_enabled: bool = false:
	set(v):
		if pixelate_enabled == v:
			return
		pixelate_enabled = v
		if _preset_lock:
			return
		if filter != Filter.CUSTOM:
			filter = Filter.CUSTOM
			return
		notify_property_list_changed()
		_sync()

## Only used when `filter` is `Custom (Layers)`.
@export var drawn_enabled: bool = false:
	set(v):
		if drawn_enabled == v:
			return
		drawn_enabled = v
		if _preset_lock:
			return
		if filter != Filter.CUSTOM:
			filter = Filter.CUSTOM
			return
		notify_property_list_changed()
		_sync()

## Only used when `filter` is `Custom (Layers)`.
@export var newspaper_enabled: bool = false:
	set(v):
		if newspaper_enabled == v:
			return
		newspaper_enabled = v
		if _preset_lock:
			return
		if filter != Filter.CUSTOM:
			filter = Filter.CUSTOM
			return
		notify_property_list_changed()
		_sync()

## Only used when `filter` is `Custom (Layers)`.
@export var watercolor_enabled: bool = false:
	set(v):
		if watercolor_enabled == v:
			return
		watercolor_enabled = v
		if _preset_lock:
			return
		if filter != Filter.CUSTOM:
			filter = Filter.CUSTOM
			return
		notify_property_list_changed()
		_sync()

## Only used when `filter` is `Custom (Layers)`.
@export var crt_enabled: bool = false:
	set(v):
		if crt_enabled == v:
			return
		crt_enabled = v
		if _preset_lock:
			return
		if filter != Filter.CUSTOM:
			filter = Filter.CUSTOM
			return
		notify_property_list_changed()
		_sync()


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_ensure_material()
	_apply_filter_preset()
	_apply_layout()
	_sync()
	visible = enabled


func _validate_property(property: Dictionary) -> void:
	var prop_name: String = property.name
	var drawn_active := _is_drawn_layer_active()
	var newspaper_active := _is_newspaper_layer_active()
	var watercolor_active := _is_watercolor_layer_active()
	var crt_active := _is_crt_layer_active()

	# Layer toggles are only editable in Custom mode.
	if prop_name in ["pixelate_enabled", "drawn_enabled", "newspaper_enabled", "watercolor_enabled", "crt_enabled"]:
		if filter != Filter.CUSTOM:
			property.usage &= ~PROPERTY_USAGE_EDITOR
		return

	# Pixel size only matters when the pixelation layer is active.
	if prop_name == "pixel_size":
		if not _is_pixelate_layer_active():
			property.usage &= ~PROPERTY_USAGE_EDITOR
		return

	# Drawn style is chosen with `filter` in presets; available directly in Custom mode.
	if prop_name == "drawn_mode":
		if not (filter == Filter.CUSTOM and drawn_enabled):
			property.usage &= ~PROPERTY_USAGE_EDITOR
		return

	if prop_name.begins_with("drawn_") and not drawn_active:
		property.usage &= ~PROPERTY_USAGE_EDITOR
		return
	if prop_name.begins_with("newspaper_") and not newspaper_active:
		property.usage &= ~PROPERTY_USAGE_EDITOR
		return
	if prop_name.begins_with("watercolor_") and not watercolor_active:
		property.usage &= ~PROPERTY_USAGE_EDITOR
		return
	if prop_name.begins_with("crt_") and not crt_active:
		property.usage &= ~PROPERTY_USAGE_EDITOR
		return


func _is_drawn_filter(f: int) -> bool:
	return f >= Filter.SKETCH and f <= Filter.CARDBOARD


func _is_pixelate_layer_active() -> bool:
	if filter == Filter.CUSTOM:
		return pixelate_enabled
	return filter == Filter.PIXELATION


func _is_drawn_layer_active() -> bool:
	if filter == Filter.CUSTOM:
		return drawn_enabled
	return _is_drawn_filter(filter)


func _is_newspaper_layer_active() -> bool:
	if filter == Filter.CUSTOM:
		return newspaper_enabled
	return filter == Filter.NEWSPAPER


func _is_watercolor_layer_active() -> bool:
	if filter == Filter.CUSTOM:
		return watercolor_enabled
	return filter == Filter.WATERCOLOR


func _is_crt_layer_active() -> bool:
	if filter == Filter.CUSTOM:
		return crt_enabled
	return filter == Filter.CRT


func _apply_filter_preset() -> void:
	if filter == Filter.CUSTOM:
		return
	_preset_lock = true
	pixelate_enabled = filter == Filter.PIXELATION
	drawn_enabled = _is_drawn_filter(filter)
	newspaper_enabled = filter == Filter.NEWSPAPER
	watercolor_enabled = filter == Filter.WATERCOLOR
	crt_enabled = filter == Filter.CRT
	if _is_drawn_filter(filter):
		drawn_mode = filter - Filter.SKETCH
	if filter == Filter.PIXELATION and pixel_size <= 1.001:
		pixel_size = 4.0
	_preset_lock = false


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
	var use_drawn := _is_drawn_layer_active()
	var use_newspaper := _is_newspaper_layer_active()
	var use_watercolor := _is_watercolor_layer_active()
	var use_crt := _is_crt_layer_active()
	var eff_pixel := 1.0
	if _is_pixelate_layer_active():
		eff_pixel = pixel_size

	sm.set_shader_parameter("pixel_size", eff_pixel)
	sm.set_shader_parameter("color_steps", color_steps)
	sm.set_shader_parameter("dither", dither)
	sm.set_shader_parameter("mix_amount", mix_amount * clamp(filter_strength, 0.0, 2.0))
	sm.set_shader_parameter("contrast", contrast)
	sm.set_shader_parameter("brightness", brightness)
	sm.set_shader_parameter("saturation", saturation)
	sm.set_shader_parameter("scanline_strength", scanline_strength)
	sm.set_shader_parameter("use_palette", palette_texture != null)
	sm.set_shader_parameter("palette_texture", palette_texture)
	sm.set_shader_parameter("palette_size", palette_size)
	sm.set_shader_parameter("palette_mode", palette_mode)
	sm.set_shader_parameter("drawn_enabled", use_drawn)
	sm.set_shader_parameter("drawn_mode", drawn_mode)
	sm.set_shader_parameter("drawn_strength", drawn_strength)
	sm.set_shader_parameter("drawn_outline", drawn_outline)
	sm.set_shader_parameter("drawn_hatch", drawn_hatch)
	sm.set_shader_parameter("drawn_hatch_scale", drawn_hatch_scale * pattern_scale)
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
	sm.set_shader_parameter("newspaper_enabled", use_newspaper)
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
	sm.set_shader_parameter("watercolor_enabled", use_watercolor)
	sm.set_shader_parameter("watercolor_strength", watercolor_strength)
	sm.set_shader_parameter("watercolor_bleed", watercolor_bleed)
	sm.set_shader_parameter("watercolor_paper", watercolor_paper)
	sm.set_shader_parameter("watercolor_grain", watercolor_grain)
	sm.set_shader_parameter("watercolor_edge", watercolor_edge)
	sm.set_shader_parameter("watercolor_saturation", watercolor_saturation)
	sm.set_shader_parameter("watercolor_detail", watercolor_detail)
	sm.set_shader_parameter("watercolor_lighten", watercolor_lighten)
	sm.set_shader_parameter("crt_enabled", use_crt)
	sm.set_shader_parameter("crt_strength", crt_strength)
	sm.set_shader_parameter("crt_chromatic", crt_chromatic)
	sm.set_shader_parameter("crt_vignette", crt_vignette)
	sm.set_shader_parameter("crt_noise", crt_noise)


# --- Runtime helpers -------------------------------------------------------

## Switch to the next filter (wraps around).
func next_filter() -> void:
	filter = (filter + 1) % (Filter.CUSTOM + 1)


## Switch to the previous filter (wraps around).
func previous_filter() -> void:
	filter = (filter - 1 + Filter.CUSTOM + 1) % (Filter.CUSTOM + 1)


## Alias for next_filter().
func cycle_filter() -> void:
	next_filter()


## Turn the whole overlay on/off.
func toggle_enabled() -> void:
	enabled = not enabled


## Re-rolls the random pattern of the procedural styles.
func randomize_seed() -> void:
	drawn_seed = fmod(float(randi()) + 0.5, 1000.0)


## Current filter display name (e.g. "Comic").
func get_filter_name() -> String:
	return FILTER_NAMES[clampi(filter, 0, FILTER_NAMES.size() - 1)]


## Select a filter by display name (e.g. "comic", "watercolor", "off").
func set_filter_by_name(filter_name: String) -> bool:
	var wanted := filter_name.strip_edges().to_lower()
	for i in FILTER_NAMES.size():
		if FILTER_NAMES[i].to_lower() == wanted:
			filter = i
			return true
	return false


## Keep the old GDPixel overlay API working on this node.
func set_enabled(v: bool) -> void:
	enabled = v
