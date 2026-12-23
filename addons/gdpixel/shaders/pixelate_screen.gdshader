shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

## Size of one pixel block in screen pixels.
uniform float pixel_size : hint_range(1.0, 128.0, 1.0) = 4.0;

## Reduces colors per channel when > 0 (0 = disabled).
uniform int color_steps : hint_range(0, 256) = 0;

## Optional dithering amount (0 = off).
uniform float dither : hint_range(0.0, 1.0) = 0.0;

## Mix between original and pixelated (1 = fully pixelated).
uniform float mix_amount : hint_range(0.0, 1.0) = 1.0;

## Contrast adjustment (1 = unchanged).
uniform float contrast : hint_range(0.0, 3.0, 0.01) = 1.0;

## Brightness adjustment (0 = unchanged).
uniform float brightness : hint_range(-1.0, 1.0, 0.01) = 0.0;

## Saturation adjustment (1 = unchanged).
uniform float saturation : hint_range(0.0, 3.0, 0.01) = 1.0;

## Simple scanline darkening (0 = off).
uniform float scanline_strength : hint_range(0.0, 1.0, 0.01) = 0.0;

## Optional palette remap (1D palette texture).
uniform bool use_palette = false;
uniform sampler2D palette_texture : source_color, filter_nearest;
uniform int palette_size : hint_range(2, 256) = 16;
## 0 = luminance mapping, 1 = nearest RGB (slower but more accurate).
uniform int palette_mode : hint_range(0, 1) = 0;

@export_group("Drawn Filter")
## Enables the hand-drawn/sketch look.
uniform bool drawn_enabled = false;
## Overall drawn effect strength.
uniform float drawn_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
## 0 = Sketch, 1 = Ink, 2 = Comic.
uniform int drawn_mode : hint_range(0, 2) = 0;
## Dark edge/outline intensity.
uniform float drawn_outline : hint_range(0.0, 4.0, 0.01) = 1.2;
## Hatching/shading line intensity.
uniform float drawn_hatch : hint_range(0.0, 2.0, 0.01) = 0.8;
## Hatch line density.
uniform float drawn_hatch_scale : hint_range(1.0, 64.0, 0.5) = 10.0;
## Paper/grain amount.
uniform float drawn_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
## Ink darkness/color mix (0 = keep color, 1 = inky monochrome).
uniform float drawn_ink : hint_range(0.0, 1.0, 0.01) = 0.35;
## Edge sensitivity threshold.
uniform float drawn_edge_threshold : hint_range(0.0, 1.0, 0.01) = 0.15;
## Line wobble/jitter amount.
uniform float drawn_wobble : hint_range(0.0, 4.0, 0.05) = 0.6;
## Comic color band count.
uniform int drawn_comic_bands : hint_range(2, 12) = 4;
## Force monochrome drawn look.
uniform bool drawn_mono = false;
uniform float drawn_detail : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float drawn_contrast : hint_range(0.0, 3.0, 0.01) = 1.0;

@export_group("Newspaper Filter")
## Enables newspaper/halftone look.
uniform bool newspaper_enabled = false;
uniform float newspaper_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
## Dot cell size in pixels.
uniform float newspaper_scale : hint_range(1.0, 32.0, 0.5) = 6.0;
## Dot contrast/sharpness.
uniform float newspaper_contrast : hint_range(0.1, 4.0, 0.01) = 1.2;
## Mix between original color and B/W newspaper (1 = full newspaper).
uniform float newspaper_mono : hint_range(0.0, 1.0, 0.01) = 1.0;
## Paper tint amount.
uniform float newspaper_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
## Dot grid rotation in radians.
uniform float newspaper_angle : hint_range(0.0, 3.14159, 0.01) = 0.52;
## Keep colored halftone instead of grayscale.
uniform bool newspaper_color = false;
## Invert newspaper tones.
uniform bool newspaper_invert = false;
uniform float newspaper_dot_softness : hint_range(0.01, 0.5, 0.01) = 0.08;
uniform float newspaper_ink_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_background : hint_range(0.0, 1.0, 0.01) = 0.0;

@export_group("Watercolor Filter")
uniform bool watercolor_enabled = false;
uniform float watercolor_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
## Bleed/smudge radius in pixels.
uniform float watercolor_bleed : hint_range(0.0, 8.0, 0.1) = 2.5;
## Paper texture strength.
uniform float watercolor_paper : hint_range(0.0, 1.0, 0.01) = 0.25;
## Color grain/noise.
uniform float watercolor_grain : hint_range(0.0, 1.0, 0.01) = 0.08;
## Darken edges like pigment pooling.
uniform float watercolor_edge : hint_range(0.0, 2.0, 0.01) = 0.6;
## Color boost.
uniform float watercolor_saturation : hint_range(0.0, 3.0, 0.01) = 1.15;
uniform float watercolor_detail : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float watercolor_lighten : hint_range(-0.5, 0.5, 0.01) = 0.03;

@export_group("CRT / VFX")
uniform bool crt_enabled = false;
uniform float crt_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float crt_chromatic : hint_range(0.0, 10.0, 0.1) = 1.5;
uniform float crt_vignette : hint_range(0.0, 2.0, 0.01) = 0.35;
uniform float crt_noise : hint_range(0.0, 1.0, 0.01) = 0.05;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int v = 0;
	if (y == 0) {
		if (x == 0) v = 0; else if (x == 1) v = 8; else if (x == 2) v = 2; else v = 10;
	} else if (y == 1) {
		if (x == 0) v = 12; else if (x == 1) v = 4; else if (x == 2) v = 14; else v = 6;
	} else if (y == 2) {
		if (x == 0) v = 3; else if (x == 1) v = 11; else if (x == 2) v = 1; else v = 9;
	} else {
		if (x == 0) v = 15; else if (x == 1) v = 7; else if (x == 2) v = 13; else v = 5;
	}
	return (float(v) / 16.0) - 0.5;
}

vec3 apply_color_adjust(vec3 c) {
	c = (c - 0.5) * contrast + 0.5 + brightness;
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(luma), c, saturation);
	return clamp(c, vec3(0.0), vec3(1.0));
}

float luminance(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 tex_size = vec2(textureSize(screen_texture, 0));
	vec2 px = max(pixel_size, 1.0) / tex_size;

	vec2 snapped_uv = floor(SCREEN_UV / px) * px + px * 0.5;
	snapped_uv = clamp(snapped_uv, vec2(0.0), vec2(1.0));

	vec4 col = texture(screen_texture, snapped_uv);

	if (color_steps > 0) {
		float steps = float(color_steps);
		float d = (dither > 0.0) ? bayer4(FRAGCOORD.xy) * dither : 0.0;
		col.rgb = floor(clamp(col.rgb + d / steps, vec3(0.0), vec3(1.0)) * steps) / steps;
	}

	col.rgb = apply_color_adjust(col.rgb);

	if (use_palette) {
		if (palette_mode == 1) {
			vec3 best = col.rgb;
			float best_d = 9999.0;
			for (int i = 0; i < 256; i++) {
				if (i >= palette_size) break;
				float u = (float(i) + 0.5) / float(palette_size);
				vec3 pcol = texture(palette_texture, vec2(u, 0.5)).rgb;
				vec3 d = col.rgb - pcol;
				float dist = dot(d, d);
				if (dist < best_d) {
					best_d = dist;
					best = pcol;
				}
			}
			col.rgb = best;
		} else {
			float lum = dot(col.rgb, vec3(0.2126, 0.7152, 0.0722));
			float idx = clamp(floor(lum * float(palette_size)), 0.0, float(palette_size - 1));
			float u = (idx + 0.5) / float(palette_size);
			col.rgb = texture(palette_texture, vec2(u, 0.5)).rgb;
		}
	}

	if (scanline_strength > 0.0) {
		float line = mod(floor(FRAGCOORD.y), 2.0);
		col.rgb *= 1.0 - (line * scanline_strength * 0.25);
	}

	vec4 original = texture(screen_texture, SCREEN_UV);
	vec3 final_rgb = col.rgb;

	if (drawn_enabled) {
		vec2 wob = vec2((hash21(FRAGCOORD.xy + vec2(1.3, 2.7)) - 0.5), (hash21(FRAGCOORD.xy + vec2(5.2, 9.1)) - 0.5)) * (drawn_wobble * drawn_strength / tex_size);
		vec2 suv = clamp(SCREEN_UV + wob, 0.0, 1.0);
		vec2 px1 = 1.0 / tex_size;
		float tl = luminance(texture(screen_texture, clamp(suv + px1 * vec2(-1.0, -1.0), 0.0, 1.0)).rgb);
		float  l = luminance(texture(screen_texture, clamp(suv + px1 * vec2(-1.0,  0.0), 0.0, 1.0)).rgb);
		float bl = luminance(texture(screen_texture, clamp(suv + px1 * vec2(-1.0,  1.0), 0.0, 1.0)).rgb);
		float  t = luminance(texture(screen_texture, clamp(suv + px1 * vec2( 0.0, -1.0), 0.0, 1.0)).rgb);
		float  b = luminance(texture(screen_texture, clamp(suv + px1 * vec2( 0.0,  1.0), 0.0, 1.0)).rgb);
		float tr = luminance(texture(screen_texture, clamp(suv + px1 * vec2( 1.0, -1.0), 0.0, 1.0)).rgb);
		float  r = luminance(texture(screen_texture, clamp(suv + px1 * vec2( 1.0,  0.0), 0.0, 1.0)).rgb);
		float br = luminance(texture(screen_texture, clamp(suv + px1 * vec2( 1.0,  1.0), 0.0, 1.0)).rgb);
		float gx = -tl - 2.0*l - bl + tr + 2.0*r + br;
		float gy = -tl - 2.0*t - tr + bl + 2.0*b + br;
		float edge_raw = sqrt(gx*gx + gy*gy);
		float edge = clamp(smoothstep(drawn_edge_threshold, drawn_edge_threshold + 0.35, edge_raw) * drawn_outline * drawn_strength, 0.0, 1.0);

		float grain = (hash21(FRAGCOORD.xy) - 0.5) * drawn_paper * drawn_strength;
		float paper = 1.0 - abs(grain) * 0.6;
		float lum = luminance(final_rgb);
		vec2 p = FRAGCOORD.xy / max(drawn_hatch_scale, 1.0);

		float hatch = 1.0;
		float hatch_a = smoothstep(0.75, 0.35, lum);
		float hatch_b = smoothstep(0.45, 0.10, lum);
		float hatch_c = smoothstep(0.25, 0.02, lum);
		float line1 = abs(sin((p.x + p.y) * 3.14159));
		float line2 = abs(sin((p.x - p.y) * 3.14159));
		float line3 = abs(sin(p.y * 6.28318));
		hatch -= hatch_a * step(line1, 0.18) * 0.35 * drawn_hatch;
		hatch -= hatch_b * step(line2, 0.16) * 0.35 * drawn_hatch;
		hatch -= hatch_c * step(line3, 0.14) * 0.25 * drawn_hatch;
		hatch = clamp(hatch, 0.15, 1.0);

		vec3 ink_base = vec3(lum) * vec3(0.92, 0.90, 0.85);
		vec3 drawn = mix(final_rgb, ink_base, clamp(drawn_ink * drawn_strength, 0.0, 1.0));
		drawn *= paper;
		drawn *= hatch;

		if (drawn_mode == 1) {
			// Ink: stronger outlines, whiter paper, less color.
			vec3 ink_paper = vec3(0.97, 0.96, 0.93);
			vec3 inked = mix(ink_paper, vec3(0.05), 1.0 - lum);
			drawn = mix(drawn, inked, 0.55 * drawn_strength);
			edge = clamp(edge * 1.6 + step(0.18, edge) * 0.2, 0.0, 1.0);
			drawn = mix(drawn, vec3(0.02), edge);
		} else if (drawn_mode == 2) {
			// Comic: bold edges, punchy colors, cel-ish bands.
			float bands = float(drawn_comic_bands);
			vec3 comic = floor(clamp(final_rgb, 0.0, 1.0) * bands) / bands;
			comic = mix(comic, final_rgb, 0.25);
			comic = (comic - 0.5) * 1.15 + 0.5;
			drawn = mix(drawn, comic, 0.75);
			edge = smoothstep(0.12, 0.45, edge) * (0.9 * drawn_strength);
			drawn = mix(drawn, vec3(0.02), clamp(edge, 0.0, 1.0));
		} else {
			// Sketch
			drawn = mix(drawn, vec3(0.05, 0.04, 0.04), edge);
		}

		if (drawn_mono) {
			float dl = luminance(drawn);
			drawn = vec3(dl);
		}
		drawn = (drawn - 0.5) * drawn_contrast + 0.5;
		drawn = mix(drawn, mix(drawn, final_rgb, 0.5), drawn_detail * 0.35);
		drawn = mix(drawn, drawn * vec3(1.02, 1.0, 0.96), 0.5);
		final_rgb = clamp(drawn, vec3(0.0), vec3(1.0));
	}

	if (newspaper_enabled) {
		float lum = luminance(final_rgb);
		vec2 cell = vec2(newspaper_scale);
		vec2 uvp = FRAGCOORD.xy / max(cell, vec2(1.0));
		vec2 grid = fract(uvp) - 0.5;
		float dist = length(grid);
		// Darker areas get bigger dots.
		float radius = (1.0 - lum) * 0.65 * newspaper_contrast;
		float dot_mask = smoothstep(radius, radius - newspaper_dot_softness, dist);
		vec3 paper_col = vec3(0.96, 0.95, 0.92);
		vec3 ink_col = vec3(0.08, 0.08, 0.08);
		vec3 news = mix(paper_col, ink_col, dot_mask);
		vec3 mono_base = vec3(lum);
		vec3 toned = mix(final_rgb, mono_base, clamp(newspaper_mono, 0.0, 1.0));
		// Blend halftone over toned image.
		vec3 news_mix = mix(toned, news * (0.7 + toned * 0.6), clamp(0.85 * newspaper_ink_strength, 0.0, 1.5));
		news_mix = mix(news_mix, paper_col, newspaper_background * 0.25);
		news_mix = mix(news_mix, paper_col * toned, newspaper_paper * 0.15);
		final_rgb = mix(final_rgb, clamp(news_mix, vec3(0.0), vec3(1.0)), clamp(newspaper_strength, 0.0, 1.0));
	}


	if (watercolor_enabled) {
		vec2 px1 = 1.0 / tex_size;
		float n = hash21(FRAGCOORD.xy) * 6.28318;
		vec2 jitter = vec2(cos(n), sin(n)) * px1 * watercolor_bleed;
		vec3 c0 = texture(screen_texture, clamp(SCREEN_UV + jitter, 0.0, 1.0)).rgb;
		vec3 c1 = texture(screen_texture, clamp(SCREEN_UV + jitter * 0.5 + vec2(px1.x, 0.0) * watercolor_bleed, 0.0, 1.0)).rgb;
		vec3 c2 = texture(screen_texture, clamp(SCREEN_UV - jitter * 0.5 + vec2(-px1.x, px1.y) * watercolor_bleed, 0.0, 1.0)).rgb;
		vec3 c3 = texture(screen_texture, clamp(SCREEN_UV + vec2(0.0, -px1.y) * watercolor_bleed, 0.0, 1.0)).rgb;
		vec3 bleed = (c0 * 0.4 + c1 * 0.2 + c2 * 0.2 + c3 * 0.2);
		float lumw = luminance(bleed);
		bleed = mix(bleed, vec3(lumw), 0.08);
		float l2 = dot(bleed, vec3(0.2126,0.7152,0.0722));
		bleed = mix(vec3(l2), bleed, watercolor_saturation);
		float edgew = abs(luminance(c1) - luminance(c2));
		bleed *= 1.0 - clamp(edgew * watercolor_edge * 2.5, 0.0, 0.35);
		float paperw = 1.0 - (hash21(FRAGCOORD.xy * 0.7) - 0.5) * watercolor_paper * 0.35;
		bleed *= paperw;
		bleed += (hash21(FRAGCOORD.xy + 13.1) - 0.5) * watercolor_grain * 0.15;
		bleed = clamp(bleed, vec3(0.0), vec3(1.0));
		final_rgb = mix(final_rgb, bleed, clamp(watercolor_strength, 0.0, 1.0));
	}

	if (crt_enabled) {
		vec2 px1 = 1.0 / vec2(textureSize(screen_texture, 0));
		float off = crt_chromatic * crt_strength * px1.x * 20.0;
		vec3 ca;
		ca.r = texture(screen_texture, clamp(SCREEN_UV + vec2(off, 0.0), 0.0, 1.0)).r;
		ca.g = texture(screen_texture, SCREEN_UV).g;
		ca.b = texture(screen_texture, clamp(SCREEN_UV - vec2(off, 0.0), 0.0, 1.0)).b;
		final_rgb = mix(final_rgb, ca, 0.35 * clamp(crt_strength,0.0,1.0));
		vec2 uv2 = SCREEN_UV * 2.0 - 1.0;
		float vig = 1.0 - dot(uv2, uv2) * 0.25 * crt_vignette * crt_strength;
		final_rgb *= clamp(vig, 0.0, 1.0);
		final_rgb += (hash21(FRAGCOORD.xy + TIME * 60.0) - 0.5) * crt_noise * crt_strength;
		final_rgb = clamp(final_rgb, vec3(0.0), vec3(1.0));
	}

	COLOR = mix(original, vec4(final_rgb, original.a), mix_amount);
}
