@tool
class_name GDShader
extends ColorRect

## Unified GDPixel filter overlay / object shader.
##
## One node for every GDPixel filter:
##   - Pick a preset in `filter` (Pixelation, Sketch, Ink, Comic, Woodcut, ...,
##     Watercolor, Newspaper, CRT).
##   - Pick `Custom (Layers)` to switch layers on/off and combine them freely.
##
## Modes:
##   - SCREEN: full-screen/area post-process overlay (reads the screen behind).
##   - OBJECT: applies the filter to a 2D CanvasItem or 3D object (fills its shape).
##   - TARGET: applies the filter to `target`.
##   - AUTO: picks OBJECT when the parent is a visual object, else SCREEN.
##
## For custom 2D shapes (TextureRect, Sprite2D, Polygon2D, etc.) use OBJECT/AUTO
## so the filter is applied to the item's own material and respects its shape.
## For 3D, place as child of a GeometryInstance3D or set `target`.

const SHADER_SCREEN: Shader = preload("res://addons/gdpixel/shaders/pixelate_screen.gdshader")
const SHADER_CANVAS: Shader = preload("res://addons/gdpixel/shaders/pixelate_canvas_item.gdshader")
const SHADER_3D: Shader = preload("res://addons/gdpixel/shaders/pixelate_3d.gdshader")

enum ApplyMode {
	AUTO,    ## Screen overlay by default; object when parent/target is a visual object.
	SCREEN,  ## Full-screen or area post-process overlay.
	OBJECT,  ## Apply to the parent object (2D canvas shape or 3D mesh).
	TARGET,  ## Apply to `target` (and optionally children).
}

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
var _applied_canvas_items: Array[Dictionary] = []
var _applied_meshes: Array[Dictionary] = []
var _screen_active: bool = true

@export_group("GDShader")
## Master on/off switch.
@export var enabled: bool = true:
	set(v):
		enabled = v
		_apply_enabled_state()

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

## How this node is applied.
## AUTO: screen overlay by default, or applies to the parent/target when that is a visual object.
## OBJECT: apply to the parent object (CanvasItem custom shape / 3D mesh).
## TARGET: apply to `target`.
@export var mode: ApplyMode = ApplyMode.AUTO:
	set(v):
		mode = v
		if is_inside_tree():
			_rebuild()

## Node to style when mode is TARGET (or AUTO with a target). Leave empty to use the parent.
@export var target: NodePath = NodePath(""):
	set(v):
		target = v
		if is_inside_tree():
			_rebuild()

## Also apply to matching children (OBJECT/TARGET modes).
@export var apply_to_children: bool = true:
	set(v):
		apply_to_children = v
		if is_inside_tree():
			_rebuild()

## Include the target node itself when it matches (OBJECT/TARGET modes).
@export var include_self: bool = true:
	set(v):
		include_self = v
		if is_inside_tree():
			_rebuild()

## Fill the full viewport automatically (SCREEN mode).
@export var full_screen: bool = true:
	set(v):
		full_screen = v
		_apply_layout()
		if is_inside_tree() and mode == ApplyMode.AUTO:
			_rebuild()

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
@export_tool_button("N?chster Filter", "ArrowRight") var _next_filter_action: Callable = next_filter
## Switch to the previous filter.
@export_tool_button("Vorheriger Filter", "ArrowLeft") var _prev_filter_action: Callable = previous_filter
## Re-roll the random pattern (new seed) for the procedural styles.
@export_tool_button("Muster neu w?rfeln", "Reload") var _randomize_action: Callable = randomize_seed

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

@export_group("Cardboard Style")
## Cardboard colour palette. "Custom Colors" uses the colour pickers below; presets override them.
@export_enum("Custom Colors", "Kraft Classic", "Dark Kraft", "White / Ivory", "Charcoal", "Fire Red", "Cobalt Blue", "Forest Green", "Sunflower Yellow", "Tangerine Orange", "Grape Purple", "Bubblegum Pink", "Ocean Teal", "Recycled Grey", "Vintage Sepia", "Midnight Navy", "Rainbow Board", "Pastel Rainbow") var cardboard_palette: int = 0:
	set(v):
		cardboard_palette = clampi(v, 0, 17)
		if is_inside_tree():
			notify_property_list_changed()
		_sync()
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
	set(v):
		cardboard_tape = v
		if is_inside_tree():
			notify_property_list_changed()
		_sync()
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
	set(v):
		cardboard_stamp = clampi(v, 0, 3)
		if is_inside_tree():
			notify_property_list_changed()
		_sync()
@export_range(0.5, 2.0, 0.05) var cardboard_stamp_scale: float = 1.0:
	set(v): cardboard_stamp_scale = v; _sync()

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

@export_group("3D Object")
## Texture snap resolution for 3D objects. Lower = chunkier. 0 disables UV snapping.
@export_range(0.0, 1024.0, 1.0) var pixel_resolution_3d: float = 128.0:
	set(v):
		pixel_resolution_3d = v
		_sync()

## Vertex snap in screen space for chunky PS1/Megabonk silhouette. 0 disables.
@export_range(0.0, 640.0, 1.0) var vertex_snap: float = 0.0:
	set(v):
		vertex_snap = v
		_sync()

## Affine texture warp strength for retro PS1 feel (0 = off).
@export_range(0.0, 1.0, 0.01) var affine_strength: float = 0.0:
	set(v):
		affine_strength = v
		_sync()

## Alpha scissor threshold for cutout materials (0 = disabled).
@export_range(0.0, 1.0, 0.01) var alpha_scissor: float = 0.0:
	set(v):
		alpha_scissor = v
		_sync()

## Preserve original material properties when auto-applying to 3D meshes.
@export var preserve_material: bool = true:
	set(v):
		preserve_material = v
		if is_inside_tree():
			_rebuild()

## Use material_override (true) or surface override slot 0 (false) for 3D meshes.
@export var override_all_surfaces: bool = true:
	set(v):
		override_all_surfaces = v
		if is_inside_tree():
			_rebuild()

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
	_rebuild()
	visible = enabled


func _exit_tree() -> void:
	_clear_applied_materials()
	_screen_active = true
	_ensure_material()


func _apply_enabled_state() -> void:
	if not is_inside_tree():
		return
	# Rebuild to apply/remove object materials cleanly.
	_rebuild()


func _validate_property(property: Dictionary) -> void:
	var prop_name: String = property.name
	var drawn_active := _is_drawn_layer_active()
	var newspaper_active := _is_newspaper_layer_active()
	var watercolor_active := _is_watercolor_layer_active()
	var crt_active := _is_crt_layer_active()
	var obj_mode := _resolved_mode_name() != "screen"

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

	# Screen-only layout options.
	if prop_name in ["full_screen", "ignore_mouse"]:
		if obj_mode and mode != ApplyMode.AUTO:
			property.usage &= ~PROPERTY_USAGE_EDITOR
		return

	# 3D-only options.
	if prop_name in ["pixel_resolution_3d", "vertex_snap", "affine_strength", "alpha_scissor", "preserve_material", "override_all_surfaces"]:
		if _resolved_mode_name() != "3d":
			# Keep visible in AUTO when not resolved yet? hide to reduce noise.
			if mode != ApplyMode.AUTO:
				property.usage &= ~PROPERTY_USAGE_EDITOR
		return

	# Target/object options only relevant outside pure screen.
	if prop_name in ["target", "apply_to_children", "include_self"]:
		if mode == ApplyMode.SCREEN:
			property.usage &= ~PROPERTY_USAGE_EDITOR
		return

	# Cardboard options only show while the Cardboard style is active.
	if prop_name.begins_with("cardboard_"):
		if not (drawn_active and drawn_mode == 45):
			property.usage &= ~PROPERTY_USAGE_EDITOR
			return
		if prop_name == "cardboard_palette":
			return
		if prop_name in ["cardboard_base_color", "cardboard_piece_color", "cardboard_ink_color", "cardboard_single_ink_color", "cardboard_tape_color", "cardboard_stamp_color", "cardboard_label_color"] and cardboard_palette != 0:
			property.usage &= ~PROPERTY_USAGE_EDITOR
			return
		if prop_name == "cardboard_stamp_scale" and cardboard_stamp == 0:
			property.usage &= ~PROPERTY_USAGE_EDITOR
			return
		if prop_name == "cardboard_tape_width" and cardboard_tape <= 0.001:
			property.usage &= ~PROPERTY_USAGE_EDITOR
			return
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


func _resolve_target() -> Node:
	if not target.is_empty():
		return get_node_or_null(target)
	return get_parent()


func _is_visual_canvas_target(n: Node) -> bool:
	# Canvas items that have an actual visual shape/texture to style.
	if n is Sprite2D or n is AnimatedSprite2D or n is TextureRect or n is NinePatchRect:
		return true
	if n is TextureButton or n is VideoStreamPlayer:
		return true
	if n is Polygon2D or n is Line2D or n is MeshInstance2D or n is MultiMeshInstance2D:
		return true
	# A generic CanvasItem (e.g. custom draw) is also a valid object target.
	# But plain layout Controls/containers should default to screen overlay.
	if n is Control:
		return false
	return n is CanvasItem


func _resolved_mode_name() -> String:
	if mode == ApplyMode.SCREEN:
		return "screen"
	var t := _resolve_target()
	if mode == ApplyMode.TARGET:
		if t is GeometryInstance3D or t is Node3D:
			# If it is a Node3D but not a geometry, we may still want to scan children.
			if t is GeometryInstance3D:
				return "3d"
			# Node3D target: treat as 3D container.
			if t is Node3D:
				return "3d"
		if t is CanvasItem:
			return "canvas"
		return "screen"
	if mode == ApplyMode.OBJECT:
		if t is GeometryInstance3D or t is Node3D:
			return "3d"
		if t is CanvasItem:
			return "canvas"
		return "screen"
	# AUTO
	if not target.is_empty():
		if t is GeometryInstance3D or t is Node3D:
			return "3d"
		if t is CanvasItem:
			return "canvas" if _is_visual_canvas_target(t) else "screen"
	# No explicit target: decide from parent.
	var p := get_parent()
	if p == null:
		return "screen"
	if p is GeometryInstance3D or p is Node3D:
		# A 3D parent means "style this 3D object" (Control-as-child is allowed as a node).
		return "3d"
	if _is_visual_canvas_target(p):
		# Visual 2D object (TextureRect/Sprite2D/Polygon2D/...): style the object itself.
		return "canvas"
	# full_screen=true is the strong legacy signal for screen overlay.
	if full_screen:
		return "screen"
	if p is CanvasLayer or p is SubViewport or p is Window:
		return "screen"
	# Plain Control parent with full_screen=false: for a generic rectangular control keep
	# the screen-area overlay (filters content behind the rect). Use mode=OBJECT to force
	# applying the canvas shader to the control itself.
	return "screen"


func _rebuild() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return
	_clear_applied_materials()
	_ensure_material()

	if not enabled:
		_screen_active = (_resolved_mode_name() == "screen")
		if _screen_active:
			_ensure_material()
			visible = false
		else:
			material = null
			visible = false
		return

	var m := _resolved_mode_name()
	if m == "canvas":
		_screen_active = false
		material = null
		color = Color(1, 1, 1, 0)
		# The filter is applied to the parent/target object material, not to this rect.
		visible = false
		_apply_to_canvas_target()
	elif m == "3d":
		_screen_active = false
		material = null
		color = Color(1, 1, 1, 0)
		visible = false
		_apply_to_3d_target()
	else:
		_screen_active = true
		color = Color.WHITE
		_ensure_material()
		_apply_layout()
		_sync_screen_material()
		visible = enabled
	notify_property_list_changed()


func _ensure_material() -> void:
	var sm := material as ShaderMaterial
	if sm == null or sm.shader != SHADER_SCREEN:
		sm = ShaderMaterial.new()
		sm.shader = SHADER_SCREEN
		material = sm


func _apply_layout() -> void:
	if not is_inside_tree():
		return
	if not _screen_active:
		return
	if full_screen:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		set_offsets_preset(Control.PRESET_FULL_RECT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL


func _sync() -> void:
	if _screen_active:
		_sync_screen_material()
	_sync_canvas_materials()
	_sync_3d_materials()


func _common_params() -> Dictionary:
	var use_drawn := _is_drawn_layer_active()
	var use_newspaper := _is_newspaper_layer_active()
	var use_watercolor := _is_watercolor_layer_active()
	var use_crt := _is_crt_layer_active()
	var eff_pixel := 1.0
	if _is_pixelate_layer_active():
		eff_pixel = pixel_size
	return {
		"pixel_size": eff_pixel,
		"color_steps": color_steps,
		"dither": dither,
		"mix_amount": mix_amount * clamp(filter_strength, 0.0, 2.0),
		"contrast": contrast,
		"brightness": brightness,
		"saturation": saturation,
		"scanline_strength": scanline_strength,
		"use_palette": palette_texture != null,
		"palette_texture": palette_texture,
		"palette_size": palette_size,
		"palette_mode": palette_mode,
		"drawn_enabled": use_drawn,
		"drawn_mode": drawn_mode,
		"drawn_strength": drawn_strength,
		"drawn_outline": drawn_outline,
		"drawn_hatch": drawn_hatch,
		"drawn_hatch_scale": drawn_hatch_scale * pattern_scale,
		"drawn_paper": drawn_paper,
		"drawn_ink": drawn_ink,
		"drawn_edge_threshold": drawn_edge_threshold,
		"drawn_wobble": drawn_wobble,
		"drawn_comic_bands": drawn_comic_bands,
		"drawn_mono": drawn_mono,
		"drawn_detail": drawn_detail,
		"drawn_contrast": drawn_contrast,
		"drawn_random": drawn_random,
		"drawn_seed": drawn_seed,
		"cardboard_palette": cardboard_palette,
		"cardboard_base_color": Vector4(cardboard_base_color.r, cardboard_base_color.g, cardboard_base_color.b, 1.0),
		"cardboard_piece_color": Vector4(cardboard_piece_color.r, cardboard_piece_color.g, cardboard_piece_color.b, 1.0),
		"cardboard_ink_color": Vector4(cardboard_ink_color.r, cardboard_ink_color.g, cardboard_ink_color.b, 1.0),
		"cardboard_single_ink_color": Vector4(cardboard_single_ink_color.r, cardboard_single_ink_color.g, cardboard_single_ink_color.b, 1.0),
		"cardboard_tape_color": Vector4(cardboard_tape_color.r, cardboard_tape_color.g, cardboard_tape_color.b, 1.0),
		"cardboard_stamp_color": Vector4(cardboard_stamp_color.r, cardboard_stamp_color.g, cardboard_stamp_color.b, 1.0),
		"cardboard_label_color": Vector4(cardboard_label_color.r, cardboard_label_color.g, cardboard_label_color.b, 1.0),
		"cardboard_ink_mode": cardboard_ink_mode,
		"cardboard_ink_strength": cardboard_ink_strength,
		"cardboard_flutes": cardboard_flutes,
		"cardboard_flute_scale": cardboard_flute_scale,
		"cardboard_flute_dir": cardboard_flute_dir,
		"cardboard_creases": cardboard_creases,
		"cardboard_tape": cardboard_tape,
		"cardboard_tape_width": cardboard_tape_width,
		"cardboard_tear": cardboard_tear,
		"cardboard_wear": cardboard_wear,
		"cardboard_cutout": cardboard_cutout,
		"cardboard_shadow": cardboard_shadow,
		"cardboard_rainbow": cardboard_rainbow,
		"cardboard_label": cardboard_label,
		"cardboard_stamp": cardboard_stamp,
		"cardboard_stamp_scale": cardboard_stamp_scale,
		"newspaper_enabled": use_newspaper,
		"newspaper_strength": newspaper_strength,
		"newspaper_scale": newspaper_scale,
		"newspaper_contrast": newspaper_contrast,
		"newspaper_mono": newspaper_mono,
		"newspaper_paper": newspaper_paper,
		"newspaper_angle": newspaper_angle,
		"newspaper_color": newspaper_color,
		"newspaper_invert": newspaper_invert,
		"newspaper_dot_softness": newspaper_dot_softness,
		"newspaper_ink_strength": newspaper_ink_strength,
		"newspaper_background": newspaper_background,
		"newspaper_detail": newspaper_detail,
		"watercolor_enabled": use_watercolor,
		"watercolor_strength": watercolor_strength,
		"watercolor_bleed": watercolor_bleed,
		"watercolor_paper": watercolor_paper,
		"watercolor_grain": watercolor_grain,
		"watercolor_edge": watercolor_edge,
		"watercolor_saturation": watercolor_saturation,
		"watercolor_detail": watercolor_detail,
		"watercolor_lighten": watercolor_lighten,
		"crt_enabled": use_crt,
		"crt_strength": crt_strength,
		"crt_chromatic": crt_chromatic,
		"crt_vignette": crt_vignette,
		"crt_noise": crt_noise,
	}


func _sync_shader_material(sm: ShaderMaterial) -> void:
	var p := _common_params()
	for k in p.keys():
		sm.set_shader_parameter(k, p[k])


func _sync_screen_material() -> void:
	var sm := material as ShaderMaterial
	if sm == null:
		return
	_sync_shader_material(sm)


# -------------------------
# 2D canvas item pixelation (object/custom-shape mode)
# -------------------------

func _apply_to_canvas_target() -> void:
	var t := _resolve_target()
	if t == null:
		return
	var nodes: Array[CanvasItem] = []
	if include_self and t is CanvasItem:
		nodes.append(t as CanvasItem)
	if apply_to_children:
		for child in _collect_children_recursive(t):
			if child is CanvasItem and not nodes.has(child):
				# Don't style ourself.
				if child == self:
					continue
				nodes.append(child as CanvasItem)
	# Also include the node itself when mode is OBJECT and it's the parent canvas item.
	if not include_self and t is CanvasItem and mode == ApplyMode.OBJECT:
		# In OBJECT mode with no explicit include_self=false intention? include_self defaults true.
		pass
	for item in nodes:
		_apply_canvas_material(item)
	_sync_canvas_materials()


func _apply_canvas_material(item: CanvasItem) -> void:
	if item == null or item == self:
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


func _sync_canvas_materials() -> void:
	if _applied_canvas_items.is_empty():
		return
	var p := _common_params()
	for entry in _applied_canvas_items:
		var mat: Variant = entry.get("material")
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
			for k in p.keys():
				sm.set_shader_parameter(k, p[k])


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
	# If target itself is a Node3D container (not GeometryInstance3D), scan its children.
	if nodes.is_empty() and t is Node3D:
		for child in _collect_children_recursive(t):
			if child is GeometryInstance3D:
				var g2 := child as GeometryInstance3D
				if not nodes.has(g2):
					nodes.append(g2)
	for g in nodes:
		_apply_3d_material(g)
	_sync_3d_materials()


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
		for prop in ["albedo_texture", "albedo_color", "roughness", "metallic", "emission_color", "emission_energy"]:
			var v = s.get_shader_parameter(prop)
			if v != null:
				dst.set_shader_parameter(prop, v)


func _sync_3d_materials() -> void:
	if _applied_meshes.is_empty():
		return
	var p := _common_params()
	for entry in _applied_meshes:
		var mat: Variant = entry.get("material")
		if not (mat is ShaderMaterial):
			continue
		var sm := mat as ShaderMaterial
		sm.set_shader_parameter("pixel_resolution", pixel_resolution_3d)
		sm.set_shader_parameter("vertex_snap", vertex_snap)
		sm.set_shader_parameter("color_steps", int(p["color_steps"]))
		sm.set_shader_parameter("dither", p["dither"])
		sm.set_shader_parameter("affine_strength", affine_strength)
		sm.set_shader_parameter("alpha_scissor", alpha_scissor)
		sm.set_shader_parameter("use_palette", p["use_palette"])
		sm.set_shader_parameter("palette_texture", p["palette_texture"])
		sm.set_shader_parameter("palette_size", p["palette_size"])
		sm.set_shader_parameter("palette_mode", p["palette_mode"])
		sm.set_shader_parameter("drawn_enabled", p["drawn_enabled"])
		sm.set_shader_parameter("drawn_mode", p["drawn_mode"])
		sm.set_shader_parameter("drawn_strength", p["drawn_strength"])
		sm.set_shader_parameter("drawn_outline", p["drawn_outline"])
		sm.set_shader_parameter("drawn_hatch", p["drawn_hatch"])
		sm.set_shader_parameter("drawn_hatch_scale", p["drawn_hatch_scale"])
		sm.set_shader_parameter("drawn_paper", p["drawn_paper"])
		sm.set_shader_parameter("drawn_ink", p["drawn_ink"])
		sm.set_shader_parameter("drawn_edge_threshold", p["drawn_edge_threshold"])
		sm.set_shader_parameter("drawn_wobble", p["drawn_wobble"])
		sm.set_shader_parameter("drawn_comic_bands", p["drawn_comic_bands"])
		sm.set_shader_parameter("drawn_mono", p["drawn_mono"])
		sm.set_shader_parameter("drawn_detail", p["drawn_detail"])
		sm.set_shader_parameter("drawn_contrast", p["drawn_contrast"])
		sm.set_shader_parameter("drawn_random", p["drawn_random"])
		sm.set_shader_parameter("drawn_seed", p["drawn_seed"])
		sm.set_shader_parameter("cardboard_palette", p["cardboard_palette"])
		sm.set_shader_parameter("cardboard_base_color", p["cardboard_base_color"])
		sm.set_shader_parameter("cardboard_piece_color", p["cardboard_piece_color"])
		sm.set_shader_parameter("cardboard_ink_color", p["cardboard_ink_color"])
		sm.set_shader_parameter("cardboard_single_ink_color", p["cardboard_single_ink_color"])
		sm.set_shader_parameter("cardboard_tape_color", p["cardboard_tape_color"])
		sm.set_shader_parameter("cardboard_stamp_color", p["cardboard_stamp_color"])
		sm.set_shader_parameter("cardboard_label_color", p["cardboard_label_color"])
		sm.set_shader_parameter("cardboard_ink_mode", p["cardboard_ink_mode"])
		sm.set_shader_parameter("cardboard_ink_strength", p["cardboard_ink_strength"])
		sm.set_shader_parameter("cardboard_flutes", p["cardboard_flutes"])
		sm.set_shader_parameter("cardboard_flute_scale", p["cardboard_flute_scale"])
		sm.set_shader_parameter("cardboard_flute_dir", p["cardboard_flute_dir"])
		sm.set_shader_parameter("cardboard_creases", p["cardboard_creases"])
		sm.set_shader_parameter("cardboard_tape", p["cardboard_tape"])
		sm.set_shader_parameter("cardboard_tape_width", p["cardboard_tape_width"])
		sm.set_shader_parameter("cardboard_tear", p["cardboard_tear"])
		sm.set_shader_parameter("cardboard_wear", p["cardboard_wear"])
		sm.set_shader_parameter("cardboard_cutout", p["cardboard_cutout"])
		sm.set_shader_parameter("cardboard_shadow", p["cardboard_shadow"])
		sm.set_shader_parameter("cardboard_rainbow", p["cardboard_rainbow"])
		sm.set_shader_parameter("cardboard_label", p["cardboard_label"])
		sm.set_shader_parameter("cardboard_stamp", p["cardboard_stamp"])
		sm.set_shader_parameter("cardboard_stamp_scale", p["cardboard_stamp_scale"])
		sm.set_shader_parameter("newspaper_enabled", p["newspaper_enabled"])
		sm.set_shader_parameter("newspaper_strength", p["newspaper_strength"])
		sm.set_shader_parameter("newspaper_scale", p["newspaper_scale"])
		sm.set_shader_parameter("newspaper_contrast", p["newspaper_contrast"])
		sm.set_shader_parameter("newspaper_mono", p["newspaper_mono"])
		sm.set_shader_parameter("newspaper_paper", p["newspaper_paper"])
		sm.set_shader_parameter("newspaper_angle", p["newspaper_angle"])
		sm.set_shader_parameter("newspaper_color", p["newspaper_color"])
		sm.set_shader_parameter("newspaper_invert", p["newspaper_invert"])
		sm.set_shader_parameter("newspaper_dot_softness", p["newspaper_dot_softness"])
		sm.set_shader_parameter("newspaper_ink_strength", p["newspaper_ink_strength"])
		sm.set_shader_parameter("newspaper_background", p["newspaper_background"])
		sm.set_shader_parameter("newspaper_detail", p["newspaper_detail"])
		sm.set_shader_parameter("watercolor_enabled", p["watercolor_enabled"])
		sm.set_shader_parameter("watercolor_strength", p["watercolor_strength"])
		sm.set_shader_parameter("watercolor_bleed", p["watercolor_bleed"])
		sm.set_shader_parameter("watercolor_paper", p["watercolor_paper"])
		sm.set_shader_parameter("watercolor_grain", p["watercolor_grain"])
		sm.set_shader_parameter("watercolor_edge", p["watercolor_edge"])
		sm.set_shader_parameter("watercolor_saturation", p["watercolor_saturation"])
		sm.set_shader_parameter("watercolor_detail", p["watercolor_detail"])
		sm.set_shader_parameter("watercolor_lighten", p["watercolor_lighten"])


func _clear_applied_materials() -> void:
	for entry in _applied_canvas_items:
		var node: Variant = entry.get("node")
		if is_instance_valid(node) and node is CanvasItem:
			var prev: Variant = entry.get("previous")
			(node as CanvasItem).material = prev if prev is Material else null
	_applied_canvas_items.clear()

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


func _collect_children_recursive(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	if root == null:
		return out
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child in cur.get_children():
			out.append(child)
			stack.push_back(child)
	return out


# --- Runtime helpers -------------------------------------------------------

## Re-apply (useful if the target's mesh/material changed at runtime).
func refresh() -> void:
	_rebuild()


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
