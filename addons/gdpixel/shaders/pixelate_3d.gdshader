shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

## Albedo texture (optional). If empty, white is used and albedo_color applies.
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

## Snap UVs to a texel grid. Higher = more detail, lower = chunkier. 0 disables.
uniform float pixel_resolution : hint_range(0.0, 1024.0, 1.0) = 128.0;

## Snap vertices in screen space for chunky PS1/Megabonk silhouette. 0 disables.
uniform float vertex_snap : hint_range(0.0, 640.0, 1.0) = 0.0;

## Reduce colors per channel (0 = off).
uniform int color_steps : hint_range(0, 256) = 0;

## Dithering amount (0 = off). Best with color_steps.
uniform float dither : hint_range(0.0, 1.0) = 0.0;

## Roughness / metallic.
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

## Emission.
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0, 0.01) = 0.0;

## Alpha scissor threshold (0 = disabled).
uniform float alpha_scissor : hint_range(0.0, 1.0, 0.01) = 0.0;

## Optional affine-like UV distortion strength for retro look (0 = off).
uniform float affine_strength : hint_range(0.0, 1.0, 0.01) = 0.0;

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
uniform float drawn_hatch : hint_range(0.0, 2.0, 0.01) = 0.8;
uniform float drawn_hatch_scale : hint_range(1.0, 64.0, 0.5) = 10.0;
uniform float drawn_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float drawn_ink : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float drawn_edge_threshold : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float drawn_wobble : hint_range(0.0, 4.0, 0.05) = 0.6;
uniform int drawn_comic_bands : hint_range(2, 12) = 4;
uniform bool drawn_mono = false;
uniform float drawn_detail : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float drawn_contrast : hint_range(0.0, 3.0, 0.01) = 1.0;

@export_group("Newspaper Filter")
uniform bool newspaper_enabled = false;
uniform float newspaper_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_scale : hint_range(1.0, 32.0, 0.5) = 6.0;
uniform float newspaper_contrast : hint_range(0.1, 4.0, 0.01) = 1.2;
uniform float newspaper_mono : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float newspaper_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float newspaper_angle : hint_range(0.0, 3.14159, 0.01) = 0.52;
uniform bool newspaper_color = false;
uniform bool newspaper_invert = false;
uniform float newspaper_dot_softness : hint_range(0.01, 0.5, 0.01) = 0.08;
uniform float newspaper_ink_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_background : hint_range(0.0, 1.0, 0.01) = 0.0;

@export_group("Watercolor Filter")
uniform bool watercolor_enabled = false;
uniform float watercolor_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float watercolor_bleed : hint_range(0.0, 8.0, 0.1) = 2.5;
uniform float watercolor_paper : hint_range(0.0, 1.0, 0.01) = 0.25;
uniform float watercolor_grain : hint_range(0.0, 1.0, 0.01) = 0.08;
uniform float watercolor_edge : hint_range(0.0, 2.0, 0.01) = 0.6;
uniform float watercolor_saturation : hint_range(0.0, 3.0, 0.01) = 1.15;
uniform float watercolor_detail : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float watercolor_lighten : hint_range(-0.5, 0.5, 0.01) = 0.03;

varying float v_affine_w;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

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

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);

	if (vertex_snap > 0.0) {
		vec2 resolution = vec2(vertex_snap);
		resolution.y = resolution.x * (VIEWPORT_SIZE.y / max(VIEWPORT_SIZE.x, 1.0));
		clip.xy = floor(clip.xy / clip.w * resolution + 0.5) / resolution * clip.w;
		POSITION = clip;
	}

	// Store clip.w for optional affine UV effect.
	v_affine_w = clip.w;
}

void fragment() {
	vec2 uv = UV;
	if (affine_strength > 0.0) {
		// Simple affine-ish warp cue by biasing UV with depth.
		uv = uv * mix(1.0, max(v_affine_w, 0.001), affine_strength * 0.05);
	}

	if (pixel_resolution > 0.0) {
		uv = (floor(uv * pixel_resolution) + 0.5) / pixel_resolution;
	}

	vec4 tex = texture(albedo_texture, uv);
	vec4 col = tex * albedo_color;

	if (color_steps > 0) {
		float steps = float(color_steps);
		float d = (dither > 0.0) ? bayer4(FRAGCOORD.xy) * dither : 0.0;
		col.rgb = floor(clamp(col.rgb + d / steps, vec3(0.0), vec3(1.0)) * steps) / steps;
	}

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

	vec3 final_rgb = col.rgb;
	if (drawn_enabled) {
		float lum = dot(final_rgb, vec3(0.2126, 0.7152, 0.0722));
		float grain = (hash21(FRAGCOORD.xy) - 0.5) * drawn_paper * drawn_strength;
		float paper = 1.0 - abs(grain) * 0.6;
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
			drawn = mix(drawn, inked, 0.65 * drawn_strength);
		} else if (drawn_mode == 2) {
			float bands = float(drawn_comic_bands);
			vec3 comic = floor(clamp(final_rgb, 0.0, 1.0) * bands) / bands;
			comic = mix(comic, final_rgb, 0.25);
			comic = (comic - 0.5) * 1.15 + 0.5;
			drawn = mix(drawn, comic, 0.8);
		}

		if (drawn_mono) { float dl = dot(drawn, vec3(0.2126,0.7152,0.0722)); drawn = vec3(dl); }
		drawn = (drawn - 0.5) * drawn_contrast + 0.5;
		drawn = mix(drawn, mix(drawn, final_rgb, 0.5), drawn_detail * 0.35);
		final_rgb = clamp(mix(drawn, drawn * vec3(1.02, 1.0, 0.96), 0.5), vec3(0.0), vec3(1.0));
	}

	if (newspaper_enabled) {
		float lum = dot(final_rgb, vec3(0.2126, 0.7152, 0.0722));
		vec2 cell = vec2(newspaper_scale);
		float ca = cos(newspaper_angle);
		float sa = sin(newspaper_angle);
		vec2 rp = mat2(vec2(ca, -sa), vec2(sa, ca)) * FRAGCOORD.xy;
		vec2 uvp = rp / max(cell, vec2(1.0));
		vec2 grid = fract(uvp) - 0.5;
		float dist = length(grid);
		float radius = (1.0 - lum) * 0.65 * newspaper_contrast;
		float dot_mask = smoothstep(radius, radius - newspaper_dot_softness, dist);
		vec3 paper_col = vec3(0.96, 0.95, 0.92);
		vec3 ink_col = newspaper_color ? final_rgb : vec3(0.08, 0.08, 0.08);
		if (newspaper_invert) { paper_col = vec3(0.1); ink_col = vec3(0.95) - ink_col * 0.2; }
		vec3 news = mix(paper_col, ink_col, dot_mask);
		vec3 mono_base = vec3(lum);
		vec3 toned = mix(final_rgb, mono_base, clamp(newspaper_mono, 0.0, 1.0));
		vec3 news_mix = mix(toned, news * (0.7 + toned * 0.6), clamp(0.85 * newspaper_ink_strength, 0.0, 1.5));
		news_mix = mix(news_mix, paper_col, newspaper_background * 0.25);
		final_rgb = mix(final_rgb, clamp(news_mix, vec3(0.0), vec3(1.0)), clamp(newspaper_strength, 0.0, 1.0));
	}

	if (watercolor_enabled) {
		float n = hash21(FRAGCOORD.xy) * 6.28318;
		float lumw = dot(final_rgb, vec3(0.2126,0.7152,0.0722));
		vec3 bleed = final_rgb;
		float l2 = dot(bleed, vec3(0.2126,0.7152,0.0722));
		bleed = mix(vec3(l2), bleed, watercolor_saturation);
		float paperw = 1.0 - (hash21(FRAGCOORD.xy * 0.7) - 0.5) * watercolor_paper * 0.35;
		bleed *= paperw;
		bleed += (hash21(FRAGCOORD.xy + 13.1) - 0.5) * watercolor_grain * 0.15;
		// fake edge pooling from luminance variation
		bleed *= 1.0 - clamp((0.5 - lumw) * watercolor_edge * 0.15, -0.1, 0.2);
		bleed += watercolor_lighten;
		bleed = mix(bleed, final_rgb, watercolor_detail * 0.3);
		final_rgb = mix(final_rgb, clamp(bleed, vec3(0.0), vec3(1.0)), clamp(watercolor_strength, 0.0, 1.0));
	}

	ALBEDO = final_rgb;
	ALPHA = col.a;
	ROUGHNESS = roughness;
	METALLIC = metallic;

	if (alpha_scissor > 0.0) {
		ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	}

	if (emission_energy > 0.0) {
		EMISSION = emission_color.rgb * emission_energy;
	}
}
