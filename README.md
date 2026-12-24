# GDPixel

Simple, universal **Godot 4** pixelation and style-filter addon for 3D scenes, 3D objects, 2D objects, full screen, and screen regions (Megabonk-style friendly).

Einfacher Godot-4-Pixelator für **alles**:
- ganze 3D-Szenen (Megabonk-Look)
- einzelne 3D-Objekte
- einzelne 2D-Objekte (Sprites/UI)
- ganzen Screen oder nur einen Screen-Bereich

## Installation

1. `addons/gdpixel` in dein Projekt nach `res://addons/gdpixel` kopieren.
2. In Godot aktivieren: `Project -> Project Settings -> Plugins -> GDPixel`.

---

## Einheitlicher Filter-Node: `GDShader`

`GDShader` ist ein einzelner Node für **alle** Filter (Screen, 2D-Objekt, 3D-Objekt):

- **Filter** per Dropdown wählen (Pixelation, alle Drawn-Styles, Watercolor, Newspaper, CRT, Custom).
- **Mode**:
  - `AUTO` (Standard): Screen-Overlay. Wenn der Parent ein visuelles 2D-Objekt (`TextureRect`, `Sprite2D`, `AnimatedSprite2D`, `Polygon2D` usw.) oder ein 3D-Objekt (`MeshInstance3D`/`Node3D`) ist, wird der Filter automatisch auf dieses Objekt angewendet.
  - `SCREEN`: Fullscreen/Area-Overlay (liest den Screen hinter dem Rect).
  - `OBJECT`: Filter auf das Parent-Objekt anwenden (füllt die Form des Objekts, inkl. Custom Shapes/Alpha).
  - `TARGET`: Filter auf `target` anwenden.
- **Custom Shapes / UI-Objekte**: `GDShader` als Child des Objekts platzieren und `mode = OBJECT` (oder `AUTO`; bei 2D-Objekten mit `full_screen = false`). Der CanvasItem-Shader wird auf das Objekt gelegt, daher folgt der Effekt exakt der Objektform/Alpha.
- **3D**: als Child eines `MeshInstance3D`/`Node3D` platzieren oder `target` auf das 3D-Objekt setzen (AUTO erkennt 3D-Parents). `refresh()` nach Material/Mesh-Wechsel aufrufen.
- Fuer Screen-Overlays: `full_screen = true`, ideal unter einem `CanvasLayer`.
- `filter_strength` (0-2), `pattern_scale` (0.25-4), `randomize_seed()`/`next_filter()`/`previous_filter()`/`set_filter_by_name()`/`toggle_enabled()`.
- Die alten Einzel-Nodes (`GDPixelDrawn`, `GDPixelNewspaper`, `GDPixelWatercolor`, `GDPixelCRT`, `GDPixelOverlay`) bleiben für bestehende Szenen erhalten, werden aber nicht mehr neu im "Node erstellen"-Dialog angeboten - `GDShader` ersetzt sie.

## Schnellstart (einfachste Nutzung)
**Tipp (am universellsten):** Einen `GDPixel`-Node in die Szene legen und `target_group` (z. B. `pixel`) setzen. Dann bekommen alle Nodes in dieser Gruppe automatisch Pixelation (2D + 3D/GeometryInstance3D).


### 1) Einzelnes 3D-Objekt pixelieren (am einfachsten)

1. `GDPixel`-Node als **Child** von deinem `MeshInstance3D` hinzufügen.
2. Fertig.

`GDPixel` erkennt das Mesh automatisch und wendet den 3D-Pixel-Shader an.

Wichtige Settings dafür:
- `pixel_resolution_3d` – Textur/UV-Pixelung (kleiner = gröber)
- `vertex_snap` – chunky Retro/Megabonk-Silhouette (z. B. `160` bis `320`, `0` = aus)
- `color_steps` – Farb-Quantisierung (z. B. `24`, `0` = aus)
- `dither` – Dithering
- `apply_to_children` – auch alle Mesh-Kinder pixelieren

### 2) Mehrere 3D-Objekte auf einmal pixelieren

- `GDPixel` als Child auf einen Parent-Node (z. B. `Node3D`) legen.
- `apply_to_children = true` (Default) lässt alle `MeshInstance3D`-Kinder automatisch pixelieren.

### 3) Einzelnes 2D-Objekt pixelieren

1. `GDPixel`-Node als **Child** von `Sprite2D`, `TextureRect` o. ä. hinzufügen.
2. Fertig.

Wichtige Settings:
- `pixel_size`
- `color_steps`
- `dither`
- `contrast` / `brightness` / `saturation`
- `scanline_strength`
- `palette_texture` + `palette_size` + `palette_mode` (Luminanz oder Nearest-RGB Palette-Lookup)
- **Drawn-Filter:** `drawn_enabled`, `drawn_mode` (46 Styles / 0-45, inkl. Cardboard, siehe `GDShader`-Tabelle), `drawn_strength`, `drawn_outline`, `drawn_hatch`, `drawn_hatch_scale`, `drawn_paper`, `drawn_ink`, `drawn_edge_threshold`, `drawn_wobble`, `drawn_comic_bands`, `drawn_mono`, `drawn_detail`, `drawn_contrast`, `drawn_random`, `drawn_seed`
- **Cardboard-Filter:** eigene `cardboard_*`-Optionen (Paletten, Papier-/Klebe-/Stempel-/Label-Farben, Fl?ten, Falten, Tape, Riss, Abnutzung, Cutout, Schatten, Stempel, Versandlabel, Regenbogen) ? siehe Abschnitt ?Cardboard-Stil?
- **Newspaper-Filter:** `newspaper_enabled`, `newspaper_strength`, `newspaper_scale`, `newspaper_contrast`, `newspaper_mono`, `newspaper_paper`, `newspaper_angle`, `newspaper_color`, `newspaper_invert`, `newspaper_dot_softness`, `newspaper_ink_strength`, `newspaper_background` (Halftone/Zeitungs-Look)
- **Watercolor/Paint-Filter:** `watercolor_enabled`, `watercolor_strength`, `watercolor_bleed`, `watercolor_paper`, `watercolor_grain`, `watercolor_edge`, `watercolor_saturation`, `watercolor_detail`, `watercolor_lighten`
- **CRT/VFX:** `crt_enabled`, `crt_strength`, `crt_chromatic`, `crt_vignette`, `crt_noise`

### 4) Ganzen Screen filtern

Option A (`GDShader`-ColorRect, sehr direkt):
1. `GDShader` in die Szene ziehen (am besten unter `CanvasLayer`).
2. `full_screen = true` lassen.
3. Bei `filter` den Look auswählen (z. B. `Comic`, `Watercolor / Painting`, `Sketch` oder `Pixelation`).

Option B (universell):
1. `GDPixel` in die Szene setzen.
2. `mode = SCREEN` wählen.

### 5) Nur einen Screen-Bereich filtern

1. `GDShader` hinzufügen.
2. `full_screen = false`.
3. Rect-Position/Größe auf den gewünschten Bereich setzen und `filter` wählen.

So wird nur der Bereich hinter dem Overlay pixeliert.

### 6) Echter Megabonk-Look für komplette 3D-Szene (empfohlen)

Für den „richtigen“ Low-Res-3D-Look (wie Megabonk) ist ein Low-Res-Viewport am besten:

1. `GDPixelScene3D` in die Szene ziehen.
2. Auf Full Rect setzen.
3. `Camera3D`, Licht, Welt/Objekte als Kinder hinzufügen.
   - zur Laufzeit werden sie automatisch in den internen `PixelViewport` verschoben.
4. `pixel_size` setzen (z. B. `3` bis `6`).

Vorteil: 3D wird chunky gerendert, UI außerhalb von `GDPixelScene3D` bleibt scharf.

### 7) Einzelnes 3D-Objekt als echter Low-Res-Render (isoliert)

1. `GDPixelObject3D` in die Szene ziehen.
2. Dein 3D-Objekt als Child hinzufügen (wird zur Laufzeit in den internen Viewport verschoben).
3. `transparent_bg = true` (Default) für Objekt-only Darstellung.
4. `pixel_size` einstellen.
5. Optional: `camera_distance`, `camera_height`, `object_rotation_degrees`, `rotation_speed_degrees`.

`GDPixelObject3D` erstellt standardmäßig eine Auto-Kamera und ein Auto-Light (falls keine vorhanden sind).

---

## Nodes

### `GDShader` (einheitlicher Screen-/Bereichs-Filter, ColorRect)
- `filter` (Off, Pixelation, Sketch, Ink, Comic, Woodcut, Chalk, Mosaic, Glass, Pointillism, Crayon, Blueprint, Risograph, Stained Glass, Watercolor / Painting, Newspaper / Halftone, CRT / VFX, Custom (Layers))
- `enabled`, `full_screen`, `ignore_mouse`
- Pixelation: `pixel_size`, `color_steps`, `dither`, `mix_amount`, `palette_texture`, `palette_size`, `palette_mode`
- Color: `contrast`, `brightness`, `saturation`, `scanline_strength`
- Global: `filter_strength` (0–2), `pattern_scale` (0.25–4) skaliert alle prozeduralen Muster
- Custom-Layer: `pixelate_enabled`, `drawn_enabled`, `newspaper_enabled`, `watercolor_enabled`, `crt_enabled`
- Stil-Parameter: `drawn_mode`, `drawn_strength`, `drawn_outline`, `drawn_hatch`, `drawn_hatch_scale`, `drawn_paper`, `drawn_ink`, `drawn_edge_threshold`, `drawn_wobble`, `drawn_comic_bands`, `drawn_mono`, `drawn_detail`, `drawn_contrast`, `drawn_random`, `drawn_seed`
- Cardboard (nur bei Filter `Cardboard` sichtbar): `cardboard_palette`, `cardboard_base_color`, `cardboard_piece_color`, `cardboard_ink_color`, `cardboard_single_ink_color`, `cardboard_tape_color`, `cardboard_stamp_color`, `cardboard_label_color`, `cardboard_ink_mode`, `cardboard_ink_strength`, `cardboard_flutes`, `cardboard_flute_scale`, `cardboard_flute_dir`, `cardboard_creases`, `cardboard_tape`, `cardboard_tape_width`, `cardboard_tear`, `cardboard_wear`, `cardboard_cutout`, `cardboard_shadow`, `cardboard_rainbow`, `cardboard_label`, `cardboard_stamp`, `cardboard_stamp_scale`
- Watercolor: `watercolor_strength`, `watercolor_bleed`, `watercolor_paper`, `watercolor_grain`, `watercolor_edge`, `watercolor_saturation`, `watercolor_detail`, `watercolor_lighten`
- Newspaper: `newspaper_strength`, `newspaper_scale`, `newspaper_contrast`, `newspaper_mono`, `newspaper_paper`, `newspaper_angle`, `newspaper_color`, `newspaper_invert`, `newspaper_dot_softness`, `newspaper_ink_strength`, `newspaper_background`, `newspaper_detail` (Text bleibt lesbar)
- CRT: `crt_strength`, `crt_chromatic`, `crt_vignette`, `crt_noise`
- Methoden: `next_filter()`, `previous_filter()`, `cycle_filter()`, `set_filter_by_name(name)`, `get_filter_name()`, `toggle_enabled()`, `set_enabled(bool)`

### Cardboard-Stil (Filter `Cardboard` / `drawn_mode = 45`)

Der Cardboard-Filter baut die Szene aus Wellpappe, aufgedruckten Farben, Cutout-St?cken mit Schattenkante, Klebeband, Falten, Rissen und Abnutzung. Alle Optionen gibt es auf `GDShader`, `GDPixelDrawn`, `GDPixelOverlay`, `GDPixel`, `GDPixelScene3D` und `GDPixelObject3D` als `cardboard_*`-Properties. Bei `GDShader` erscheinen sie nur, wenn Filter `Cardboard` aktiv ist.

**Paletten (`cardboard_palette`, 0?17):**
`0 Custom Colors`, `1 Kraft Classic`, `2 Dark Kraft`, `3 White / Ivory`, `4 Charcoal`, `5 Fire Red`, `6 Cobalt Blue`, `7 Forest Green`, `8 Sunflower Yellow`, `9 Tangerine Orange`, `10 Grape Purple`, `11 Bubblegum Pink`, `12 Ocean Teal`, `13 Recycled Grey`, `14 Vintage Sepia`, `15 Midnight Navy`, `16 Rainbow Board`, `17 Pastel Rainbow`.

- Presets setzen Pappe, Cutout-St?ck, Tape, Ink-T?nung, Single-Ink-, Stempel- und Label-Farbe passend zur Palette.
- `Custom Colors` (0) nutzt die Farbw?hler: `cardboard_base_color`, `cardboard_piece_color`, `cardboard_ink_color` (T?nung f?r Vollfarbe), `cardboard_single_ink_color` (f?r Single Ink), `cardboard_tape_color`, `cardboard_stamp_color`, `cardboard_label_color`.
- `cardboard_rainbow` (0?1) mischt zus?tzlich einen Regenbogen-Verlauf in die Pappe (z. B. auf eine beliebige Palette).

**Druck & Farbe:**
- `cardboard_ink_mode`: `Full Color`, `Vivid Print` (kr?ftigere S?ttigung), `Pastel Print` (weicher, cremiger), `Single Ink` (Ein-Farb-Druck mit `cardboard_single_ink_color`).
- `cardboard_ink_strength` (0?2): Deckkraft des Aufdrucks.
- `cardboard_cutout` (0?1.5) und `cardboard_shadow` (0?1.5): St?rke von Cutout-Effekt, heller Schnittkante und Schlagschatten.

**Pappe & Struktur:**
- `cardboard_flutes` (0?2), `cardboard_flute_scale` (0.4?2.5), `cardboard_flute_dir` (`Auto (Seed)`, `Horizontal`, `Vertical`, `Diagonal`): Wellpappe-Rippen.
- `cardboard_creases` (0?1.5): Knickfalten mit Schattierung und Faserbruch.
- `cardboard_tear` (0?1.5): abgerissene Ecke mit sichtbarer Wellpappe (0 = aus).
- `cardboard_wear` (0?2): Kratzer, Flecken, Staub und Papierflecken.

**Klebeband, Label & Stempel:**
- `cardboard_tape` (0?1.5) und `cardboard_tape_width` (0.4?2.0): Packband am unteren Rand.
- `cardboard_label` (0?1): Versandlabel mit Barcode als Aufkleber in einer Ecke.
- `cardboard_stamp`: `None`, `This Way Up` (Pfeile), `Fragile` (Glas), `Recycle` (Dreieck) ? aufgedruckter, abgenutzter Stempel; `cardboard_stamp_scale` (0.5?2.0) skaliert ihn.
- `drawn_random` / `cardboard_rainbow` / `drawn_seed` (bzw. `randomness` / `random_seed` bei `GDPixelDrawn`) ?ndern die Verteilung von Falten, Riss, Tape und Stempel.

### `GDPixel` (universell, einfach)
Ein Node zum „Dranhängen“. Funktioniert für:
- `MeshInstance3D` / 3D-Objekt-Hierarchien (`OBJECT_3D`)
- `CanvasItem` / 2D-Objekte (`CANVAS_ITEM`)
- Screen-Overlay (`SCREEN`)
- `AUTO` erkennt das Ziel automatisch

Praktische Properties:
- `target` (optional, sonst Parent)
- `mode`
- `pixel_size`
- `pixel_resolution_3d`
- `vertex_snap`
- `color_steps`
- `dither`
- `mix_amount`
- `contrast`, `brightness`, `saturation`, `scanline_strength`
- `apply_to_children`, `include_self`
- `preserve_material`
- `enabled`

### `GDPixelOverlay` (alt, weiterhin kompatibel)
- Wird nicht mehr im „Node erstellen“-Dialog angeboten; für neue Szenen `GDShader` verwenden.
- `full_screen`
- `pixel_size`, `color_steps`, `dither`, `mix_amount`
- `contrast`, `brightness`, `saturation`, `scanline_strength`
- `enabled`

### `GDPixelScene3D` (Megabonk 3D-Viewport)
- `pixel_size` (Low-Res-Stärke)
- `fixed_height` (alternative feste Zielhöhe)
- `nearest_filter`
- `disable_3d_antialiasing`
- `transparent_bg`
- `update_mode`

### `GDPixelObject3D` (isoliertes 3D-Objekt, Low-Res-Render)
- rendert Objekt(e) in eigenem transparentem SubViewport
- Auto-Kamera + Auto-Light (optional)
- `pixel_size`, `transparent_bg`, `nearest_filter`
- `camera_distance`, `camera_height`, `camera_look_at`, `camera_fov`
- `object_rotation_degrees`, `rotation_speed_degrees`
- unterstützt Post-Process/Filter (Drawn/Ink/Comic, Newspaper, Watercolor, Palette, Color-Adjust) auf dem 3D-Output

---

## Shader (manuell nutzbar)

- `res://addons/gdpixel/shaders/pixelate_screen.gdshader` (Screen/Bereich)
- `res://addons/gdpixel/shaders/pixelate_canvas_item.gdshader` (2D-Objekt)
- `res://addons/gdpixel/shaders/pixelate_3d.gdshader` (3D-Objekt)

## Wann welches Tool?

- **Einzelnes 3D-Objekt schnell pixelieren:** `GDPixel` als Child ans Mesh
- **Viele 3D-Objekte pixelieren:** `GDPixel` auf Parent oder `GDPixelScene3D`
- **Komplette 3D-Szene im Megabonk-Look:** `GDPixelScene3D` (beste Option)
- **Einzelnes 2D-Objekt:** `GDPixel` als Child oder `pixelate_canvas_item.gdshader`
- **Ganzer Screen / nur Bereich:** `GDShader` (ColorRect; `filter` wählen, `full_screen` an/aus)

## Demos

Im Ordner `demo/`:
- `demo_screen_overlay.tscn`
- `demo_megabonk_3d.tscn`

## Hinweise

- Godot 4 Addon.
- Für den echten Megabonk-Look bei 3D ist `GDPixelScene3D` (Low-Res-Render) meist besser als nur Material-UV-Pixelung.
- Für crisp Pixel `nearest_filter` aktiv lassen.
- Bei 3D-Material-Pixelung mit bestehenden Materialien versucht `GDPixel`, Albedo/Farbe/Roughness/Metallic/Emission zu übernehmen (`preserve_material`).
