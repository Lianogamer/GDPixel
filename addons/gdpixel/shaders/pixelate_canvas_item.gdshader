shader_type canvas_item;

## Pixelate this object's own texture (not the screen behind it).
## Apply as a material to any CanvasItem (Sprite2D, TextureRect, AnimatedSprite2D, etc.).

## Size of one pixel block in texture pixels.
uniform float pixel_size : hint_range(1.0, 128.0, 1.0) = 4.0;

## Reduce colors per channel (0 = off).
uniform int color_steps : hint_range(0, 256) = 0;

## Dithering amount (0 = off). Only visible when color_steps > 0.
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

## Hand-drawn/sketch filter.
uniform bool drawn_enabled = false;
uniform float drawn_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
## 0 = Sketch, 1 = Ink, 2 = Comic.
uniform int drawn_mode : hint_range(0, 2) = 0;
uniform float drawn_outline : hint_range(0.0, 4.0, 0.01) = 1.2;
uniform float drawn_hatch : hint_range(0.0, 2.0, 0.01) = 0.8;
uniform float drawn_hatch_scale : hint_range(1.0, 64.0, 0.5) = 10.0;
uniform float drawn_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float drawn_ink : hint_range(0.0, 1.0, 0.01) = 0.35;

@export_group("Newspaper Filter")
uniform bool newspaper_enabled = false;
uniform float newspaper_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_scale : hint_range(1.0, 32.0, 0.5) = 6.0;
uniform float newspaper_contrast : hint_range(0.1, 4.0, 0.01) = 1.2;
uniform float newspaper_mono : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float newspaper_paper : hint_range(0.0, 1.0, 0.01) = 0.15;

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

float luminance(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec4 modulate = COLOR;
	vec2 tex_size = vec2(textureSize(TEXTURE, 0));
	vec2 px = max(pixel_size, 1.0) / max(tex_size, vec2(1.0));

	vec2 snapped_uv = floor(UV / px) * px + px * 0.5;
	snapped_uv = clamp(snapped_uv, vec2(0.001), vec2(0.999));

	vec4 col = texture(TEXTURE, snapped_uv);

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

	vec4 original = texture(TEXTURE, UV);
	vec3 final_rgb = col.rgb;

	if (drawn_enabled) {
		vec2 px1 = 1.0 / max(tex_size, vec2(1.0));
		float tl = luminance(texture(TEXTURE, clamp(UV + px1 * vec2(-1.0, -1.0), 0.0, 1.0)).rgb);
		float  l = luminance(texture(TEXTURE, clamp(UV + px1 * vec2(-1.0,  0.0), 0.0, 1.0)).rgb);
		float bl = luminance(texture(TEXTURE, clamp(UV + px1 * vec2(-1.0,  1.0), 0.0, 1.0)).rgb);
		float  t = luminance(texture(TEXTURE, clamp(UV + px1 * vec2( 0.0, -1.0), 0.0, 1.0)).rgb);
		float  b = luminance(texture(TEXTURE, clamp(UV + px1 * vec2( 0.0,  1.0), 0.0, 1.0)).rgb);
		float tr = luminance(texture(TEXTURE, clamp(UV + px1 * vec2( 1.0, -1.0), 0.0, 1.0)).rgb);
		float  r = luminance(texture(TEXTURE, clamp(UV + px1 * vec2( 1.0,  0.0), 0.0, 1.0)).rgb);
		float br = luminance(texture(TEXTURE, clamp(UV + px1 * vec2( 1.0,  1.0), 0.0, 1.0)).rgb);
		float gx = -tl - 2.0*l - bl + tr + 2.0*r + br;
		float gy = -tl - 2.0*t - tr + bl + 2.0*b + br;
		float edge = clamp(sqrt(gx*gx + gy*gy) * drawn_outline * drawn_strength, 0.0, 1.0);

		float grain = (hash21(FRAGCOORD.xy) - 0.5) * drawn_paper * drawn_strength;
		float paper = 1.0 - abs(grain) * 0.6;
		float lum = luminance(final_rgb);
		vec2 pp = FRAGCOORD.xy / max(drawn_hatch_scale, 1.0);
		float hatch = 1.0;
		float hatch_a = smoothstep(0.75, 0.35, lum);
		float hatch_b = smoothstep(0.45, 0.10, lum);
		float hatch_c = smoothstep(0.25, 0.02, lum);
		float line1 = abs(sin((pp.x + pp.y) * 3.14159));
		float line2 = abs(sin((pp.x - pp.y) * 3.14159));
		float line3 = abs(sin(pp.y * 6.28318));
		hatch -= hatch_a * step(line1, 0.18) * 0.35 * drawn_hatch;
		hatch -= hatch_b * step(line2, 0.16) * 0.35 * drawn_hatch;
		hatch -= hatch_c * step(line3, 0.14) * 0.25 * drawn_hatch;
		hatch = clamp(hatch, 0.15, 1.0);

		vec3 ink_base = vec3(lum) * vec3(0.92, 0.90, 0.85);
		vec3 drawn = mix(final_rgb, ink_base, clamp(drawn_ink * drawn_strength, 0.0, 1.0));
		drawn *= paper;
		drawn *= hatch;

		if (drawn_mode == 1) {
			vec3 ink_paper = vec3(0.97, 0.96, 0.93);
			vec3 inked = mix(ink_paper, vec3(0.05), 1.0 - lum);
			drawn = mix(drawn, inked, 0.55 * drawn_strength);
			edge = clamp(edge * 1.6 + step(0.18, edge) * 0.2, 0.0, 1.0);
			drawn = mix(drawn, vec3(0.02), edge);
		} else if (drawn_mode == 2) {
			float bands = 4.0;
			vec3 comic = floor(clamp(final_rgb, 0.0, 1.0) * bands) / bands;
			comic = mix(comic, final_rgb, 0.25);
			comic = (comic - 0.5) * 1.15 + 0.5;
			drawn = mix(drawn, comic, 0.75);
			edge = smoothstep(0.12, 0.45, edge) * (0.9 * drawn_strength);
			drawn = mix(drawn, vec3(0.02), clamp(edge, 0.0, 1.0));
		} else {
			drawn = mix(drawn, vec3(0.05, 0.04, 0.04), edge);
		}

		drawn = mix(drawn, drawn * vec3(1.02, 1.0, 0.96), 0.5);
		final_rgb = clamp(drawn, vec3(0.0), vec3(1.0));
	}

	if (newspaper_enabled) {
		float lum = luminance(final_rgb);
		vec2 cell = vec2(newspaper_scale);
		vec2 uvp = FRAGCOORD.xy / max(cell, vec2(1.0));
		vec2 grid = fract(uvp) - 0.5;
		float dist = length(grid);
		float radius = (1.0 - lum) * 0.65 * newspaper_contrast;
		float dot_mask = smoothstep(radius, radius - 0.08, dist);
		vec3 paper_col = vec3(0.96, 0.95, 0.92);
		vec3 ink_col = vec3(0.08, 0.08, 0.08);
		vec3 news = mix(paper_col, ink_col, dot_mask);
		vec3 mono_base = vec3(lum);
		vec3 toned = mix(final_rgb, mono_base, clamp(newspaper_mono, 0.0, 1.0));
		vec3 news_mix = mix(toned, news * (0.7 + toned * 0.6), 0.85);
		news_mix = mix(news_mix, paper_col * toned, newspaper_paper * 0.15);
		final_rgb = mix(final_rgb, clamp(news_mix, vec3(0.0), vec3(1.0)), clamp(newspaper_strength, 0.0, 1.0));
	}

	COLOR = mix(original, vec4(final_rgb, col.a), mix_amount) * modulate;
}
