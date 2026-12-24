shader_type spatial;

#include "res://addons/gdpixel/shaders/gdpixel_common.gdshaderinc"
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Albedo texture (optional). If empty, white is used and albedo_color applies.
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// Snap UVs to a texel grid. Higher = more detail, lower = chunkier. 0 disables.
uniform float pixel_resolution : hint_range(0.0, 1024.0, 1.0) = 128.0;

// Snap vertices in screen space for chunky PS1/Megabonk silhouette. 0 disables.
uniform float vertex_snap : hint_range(0.0, 640.0, 1.0) = 0.0;

// Reduce colors per channel (0 = off).
uniform int color_steps : hint_range(0, 256) = 0;

// Dithering amount (0 = off). Best with color_steps.
uniform float dither : hint_range(0.0, 1.0) = 0.0;

// Roughness / metallic.
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

// Emission.
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0, 0.01) = 0.0;

// Alpha scissor threshold (0 = disabled).
uniform float alpha_scissor : hint_range(0.0, 1.0, 0.01) = 0.0;

// Optional affine-like UV distortion strength for retro look (0 = off).
uniform float affine_strength : hint_range(0.0, 1.0, 0.01) = 0.0;

// Optional palette remap (1D palette texture).
uniform bool use_palette = false;
uniform sampler2D palette_texture : source_color, filter_nearest;
uniform int palette_size : hint_range(2, 256) = 16;
// 0 = luminance mapping, 1 = nearest RGB (slower but more accurate).
uniform int palette_mode : hint_range(0, 1) = 0;

// Hand-drawn/sketch filter.
uniform bool drawn_enabled = false;
uniform float drawn_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
// Style index (see GDShader / GDPixelDrawn): 0 Sketch, 1 Ink, 2 Comic,
// 3 Woodcut ... 44 Punch Card.
uniform int drawn_mode : hint_range(0, 45) = 0;
uniform float drawn_outline : hint_range(0.0, 4.0, 0.01) = 1.2;
uniform float drawn_hatch : hint_range(0.0, 2.0, 0.01) = 0.8;
uniform float drawn_hatch_scale : hint_range(1.0, 64.0, 0.5) = 16.0;
uniform float drawn_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float drawn_ink : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float drawn_edge_threshold : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float drawn_wobble : hint_range(0.0, 4.0, 0.05) = 0.6;
uniform int drawn_comic_bands : hint_range(2, 12) = 4;
uniform bool drawn_mono = false;
uniform float drawn_detail : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float drawn_contrast : hint_range(0.0, 3.0, 0.01) = 1.0;
uniform float drawn_random : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float drawn_seed : hint_range(0.0, 999.0, 1.0) = 0.0;

uniform bool newspaper_enabled = false;
uniform float newspaper_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_scale : hint_range(1.0, 32.0, 0.5) = 7.5;
uniform float newspaper_contrast : hint_range(0.1, 4.0, 0.01) = 1.15;
uniform float newspaper_mono : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float newspaper_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float newspaper_angle : hint_range(0.0, 3.14159, 0.01) = 0.52;
uniform bool newspaper_color = false;
uniform bool newspaper_invert = false;
uniform float newspaper_dot_softness : hint_range(0.01, 0.5, 0.01) = 0.08;
uniform float newspaper_ink_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_background : hint_range(0.0, 1.0, 0.01) = 0.0;
// Keep fine text/lines sharp instead of turning them into halftone dots.
uniform float newspaper_detail : hint_range(0.0, 1.0, 0.01) = 0.6;

uniform bool watercolor_enabled = false;
uniform float watercolor_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float watercolor_bleed : hint_range(0.0, 8.0, 0.1) = 3.0;
uniform float watercolor_paper : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float watercolor_grain : hint_range(0.0, 1.0, 0.01) = 0.08;
uniform float watercolor_edge : hint_range(0.0, 2.0, 0.01) = 0.6;
uniform float watercolor_saturation : hint_range(0.0, 3.0, 0.01) = 1.22;
uniform float watercolor_detail : hint_range(0.0, 1.0, 0.01) = 0.30;
uniform float watercolor_lighten : hint_range(-0.5, 0.5, 0.01) = 0.04;

varying float v_affine_w;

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

vec3 sample_albedo(vec2 uv) {
	return texture(albedo_texture, uv).rgb * albedo_color.rgb;
}

void fragment() {
	vec2 uv = UV;
	if (affine_strength > 0.0) {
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
				vec3 dcol = col.rgb - pcol;
				float dist = dot(dcol, dcol);
				if (dist < best_d) { best_d = dist; best = pcol; }
			}
			col.rgb = best;
		} else {
			float lum_p = luminance(col.rgb);
			float idx = clamp(floor(lum_p * float(palette_size)), 0.0, float(palette_size - 1));
			col.rgb = texture(palette_texture, vec2((idx + 0.5) / float(palette_size), 0.5)).rgb;
		}
	}

	vec3 final_rgb = col.rgb;
	vec2 tsz = vec2(textureSize(albedo_texture, 0));
	vec2 tex_step = 1.0 / max(tsz, vec2(1.0));
	float res_scale = max(1.0, VIEWPORT_SIZE.y / 720.0);
	vec2 p = FRAGCOORD.xy / res_scale;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.5);
	float silhouette = smoothstep(0.52, 0.92, rim);

	if (drawn_enabled) {
		float er = (drawn_mode == 2) ? (1.28 + 0.36 * clamp(drawn_outline, 0.0, 2.0)) : (1.15 + 0.32 * clamp(drawn_outline, 0.0, 2.0));
		float wob_amt = (drawn_mode == 0 || drawn_mode == 1) ? drawn_wobble * 2.0 : 0.0;
		vec2 wob_uv = FRAGCOORD.xy / (9.0 * res_scale);
		vec2 wob = vec2(vnoise(wob_uv + vec2(3.1, 7.4)), vnoise(wob_uv + vec2(11.7, 2.3))) - 0.5;
		vec2 suv = uv + wob * tex_step * wob_amt;
		vec2 duv = tex_step * er;
		vec3 cc = sample_albedo(suv);
		vec3 cn = sample_albedo(suv + vec2(0.0, -duv.y));
		vec3 cs = sample_albedo(suv + vec2(0.0, duv.y));
		vec3 ce = sample_albedo(suv + vec2(duv.x, 0.0));
		vec3 cw = sample_albedo(suv + vec2(-duv.x, 0.0));
		vec3 ctl = sample_albedo(suv + vec2(-duv.x, -duv.y));
		vec3 ctr = sample_albedo(suv + vec2(duv.x, -duv.y));
		vec3 cbl = sample_albedo(suv + vec2(-duv.x, duv.y));
		vec3 cbr = sample_albedo(suv + vec2(duv.x, duv.y));
		float edge_contour = max(contour_signal(cc, ctl, cn, ctr, cw, ce, cbl, cs, cbr), silhouette * 1.15);
		float strength = clamp(drawn_strength, 0.0, 1.0);
		float mono = drawn_mono ? 1.0 : 0.0;
		vec2 vp = VIEWPORT_SIZE / res_scale;
		vec4 cut = vec4(0.0, 0.0, silhouette * 0.75, 0.0);
		vec3 result = gdp_drawn_style(drawn_mode, final_rgb, edge_contour, p, vp,
			drawn_outline, drawn_hatch, drawn_hatch_scale, drawn_edge_threshold,
			drawn_ink, drawn_paper, drawn_contrast, float(drawn_comic_bands), drawn_detail,
			drawn_strength, mono, clamp(drawn_random, 0.0, 1.0), drawn_seed, cut);
		final_rgb = mix(final_rgb, result, strength);
	}

	if (newspaper_enabled) {
		vec3 news = gdp_newspaper(final_rgb, p, newspaper_scale, newspaper_contrast, newspaper_angle, newspaper_mono, newspaper_paper, newspaper_invert ? 1.0 : 0.0, newspaper_dot_softness, newspaper_ink_strength, newspaper_background, newspaper_color ? 1.0 : 0.0, newspaper_detail);
		final_rgb = mix(final_rgb, news, clamp(newspaper_strength, 0.0, 1.0));
	}

	if (watercolor_enabled) {
		float ws = clamp(watercolor_strength, 0.0, 1.0);
		if (ws > 0.0) {
			float r = clamp(2.0 + watercolor_bleed * 1.8, 2.0, 16.0);
			vec2 ruv = tex_step * r;
			vec3 c0 = final_rgb;
			vec3 ctl = sample_albedo(uv + vec2(-ruv.x, -ruv.y));
			vec3 ct = sample_albedo(uv + vec2(0.0, -ruv.y));
			vec3 ctr = sample_albedo(uv + vec2(ruv.x, -ruv.y));
			vec3 cl = sample_albedo(uv + vec2(-ruv.x, 0.0));
			vec3 cr = sample_albedo(uv + vec2(ruv.x, 0.0));
			vec3 cbl = sample_albedo(uv + vec2(-ruv.x, ruv.y));
			vec3 cb = sample_albedo(uv + vec2(0.0, ruv.y));
			vec3 cbr = sample_albedo(uv + vec2(ruv.x, ruv.y));
			vec3 paint = gdp_paint(c0, ctl, ct, ctr, cl, cr, cbl, cb, cbr, p, watercolor_paper, watercolor_grain, watercolor_edge, watercolor_saturation, watercolor_detail, watercolor_lighten);
			final_rgb = mix(final_rgb, paint, ws);
		}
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
