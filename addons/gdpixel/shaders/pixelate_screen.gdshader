shader_type canvas_item;

#include "res://addons/gdpixel/shaders/gdpixel_common.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Size of one pixel block in screen pixels.
uniform float pixel_size : hint_range(1.0, 128.0, 1.0) = 4.0;

// Reduces colors per channel when > 0 (0 = disabled).
uniform int color_steps : hint_range(0, 256) = 0;

// Optional dithering amount (0 = off).
uniform float dither : hint_range(0.0, 1.0) = 0.0;

// Mix between original and pixelated (1 = fully pixelated).
uniform float mix_amount : hint_range(0.0, 1.0) = 1.0;

// Contrast adjustment (1 = unchanged).
uniform float contrast : hint_range(0.0, 3.0, 0.01) = 1.0;

// Brightness adjustment (0 = unchanged).
uniform float brightness : hint_range(-1.0, 1.0, 0.01) = 0.0;

// Saturation adjustment (1 = unchanged).
uniform float saturation : hint_range(0.0, 3.0, 0.01) = 1.0;

// Simple scanline darkening (0 = off).
uniform float scanline_strength : hint_range(0.0, 1.0, 0.01) = 0.0;

// Optional palette remap (1D palette texture).
uniform bool use_palette = false;
uniform sampler2D palette_texture : source_color, filter_nearest;
uniform int palette_size : hint_range(2, 256) = 16;
// 0 = luminance mapping, 1 = nearest RGB (slower but more accurate).
uniform int palette_mode : hint_range(0, 1) = 0;

// Enables the hand-drawn/sketch look.
uniform bool drawn_enabled = false;
// Overall drawn effect strength.
uniform float drawn_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
// Style index (see GDShader / GDPixelDrawn): 0 Sketch, 1 Ink, 2 Comic,
// 3 Woodcut ... 44 Punch Card.
uniform int drawn_mode : hint_range(0, 45) = 0;
// Dark edge/outline intensity.
uniform float drawn_outline : hint_range(0.0, 4.0, 0.01) = 1.2;
// Hatching/shading line intensity.
uniform float drawn_hatch : hint_range(0.0, 2.0, 0.01) = 0.8;
// Hatch line density.
uniform float drawn_hatch_scale : hint_range(1.0, 64.0, 0.5) = 16.0;
// Paper/grain amount.
uniform float drawn_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
// Ink darkness/color mix (0 = keep color, 1 = inky monochrome).
uniform float drawn_ink : hint_range(0.0, 1.0, 0.01) = 0.35;
// Edge sensitivity threshold.
uniform float drawn_edge_threshold : hint_range(0.0, 1.0, 0.01) = 0.15;
// Line wobble/jitter amount.
uniform float drawn_wobble : hint_range(0.0, 4.0, 0.05) = 0.6;
// Comic color band count.
uniform int drawn_comic_bands : hint_range(2, 12) = 4;
// Force monochrome drawn look.
uniform bool drawn_mono = false;
uniform float drawn_detail : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float drawn_contrast : hint_range(0.0, 3.0, 0.01) = 1.0;
// Randomness amount for the procedural styles (stroke/tile/dab jitter).
uniform float drawn_random : hint_range(0.0, 1.0, 0.01) = 0.45;
// Seed to re-roll the random pattern.
uniform float drawn_seed : hint_range(0.0, 999.0, 1.0) = 0.0;

// Enables newspaper/halftone look.
uniform bool newspaper_enabled = false;
uniform float newspaper_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
// Dot cell size in pixels.
uniform float newspaper_scale : hint_range(1.0, 32.0, 0.5) = 7.5;
// Dot contrast/sharpness.
uniform float newspaper_contrast : hint_range(0.1, 4.0, 0.01) = 1.15;
// Mix between original color and B/W newspaper (1 = full newspaper).
uniform float newspaper_mono : hint_range(0.0, 1.0, 0.01) = 1.0;
// Paper tint amount.
uniform float newspaper_paper : hint_range(0.0, 1.0, 0.01) = 0.15;
// Dot grid rotation in radians.
uniform float newspaper_angle : hint_range(0.0, 3.14159, 0.01) = 0.52;
// Keep colored halftone instead of grayscale.
uniform bool newspaper_color = false;
// Invert newspaper tones.
uniform bool newspaper_invert = false;
uniform float newspaper_dot_softness : hint_range(0.01, 0.5, 0.01) = 0.08;
uniform float newspaper_ink_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float newspaper_background : hint_range(0.0, 1.0, 0.01) = 0.0;
// Keep fine text/lines sharp instead of turning them into halftone dots.
uniform float newspaper_detail : hint_range(0.0, 1.0, 0.01) = 0.6;

uniform bool watercolor_enabled = false;
uniform float watercolor_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
// Bleed/smudge radius in pixels.
uniform float watercolor_bleed : hint_range(0.0, 8.0, 0.1) = 3.0;
// Paper texture strength.
uniform float watercolor_paper : hint_range(0.0, 1.0, 0.01) = 0.35;
// Color grain/noise.
uniform float watercolor_grain : hint_range(0.0, 1.0, 0.01) = 0.08;
// Darken edges like pigment pooling.
uniform float watercolor_edge : hint_range(0.0, 2.0, 0.01) = 0.6;
// Color boost.
uniform float watercolor_saturation : hint_range(0.0, 3.0, 0.01) = 1.22;
uniform float watercolor_detail : hint_range(0.0, 1.0, 0.01) = 0.30;
uniform float watercolor_lighten : hint_range(-0.5, 0.5, 0.01) = 0.04;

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

vec3 sample_src(vec2 uv) {
	return texture(screen_texture, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
}

void fragment() {
	vec4 original = texture(screen_texture, SCREEN_UV);
	bool do_pixel = pixel_size > 1.001;
	bool do_color = color_steps > 0;
	bool do_adjust = abs(contrast - 1.0) > 0.001 || abs(brightness) > 0.001 || abs(saturation - 1.0) > 0.001;
	bool do_scan = scanline_strength > 0.001;
	bool do_fx = drawn_enabled || newspaper_enabled || watercolor_enabled || crt_enabled || use_palette;
	if (!do_pixel && !do_color && !do_adjust && !do_scan && !do_fx) {
		COLOR = original;
	} else {
		vec2 tex_size = vec2(textureSize(screen_texture, 0));
		float res_scale = max(1.0, tex_size.y / 720.0);
		vec2 px = max(pixel_size, 1.0) / tex_size;
		vec2 snapped_uv = clamp(floor(SCREEN_UV / px) * px + px * 0.5, vec2(0.0), vec2(1.0));
		vec4 col = do_pixel ? texture(screen_texture, snapped_uv) : original;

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
					if (dist < best_d) { best_d = dist; best = pcol; }
				}
				col.rgb = best;
			} else {
				float lum_p = luminance(col.rgb);
				float idx = clamp(floor(lum_p * float(palette_size)), 0.0, float(palette_size - 1));
				col.rgb = texture(palette_texture, vec2((idx + 0.5) / float(palette_size), 0.5)).rgb;
			}
		}
		if (scanline_strength > 0.0) {
			float line = mod(floor(FRAGCOORD.y), 2.0);
			col.rgb *= 1.0 - (line * scanline_strength * 0.25);
		}

		vec3 final_rgb = col.rgb;
		vec2 step_uv = px;
		vec2 center_uv = snapped_uv;
		vec2 p = FRAGCOORD.xy / res_scale;

		if (drawn_enabled) {
			float er = ((drawn_mode == 2) ? (0.68 + 0.32 * clamp(drawn_outline, 0.0, 2.0)) : (0.72 + 0.30 * clamp(drawn_outline, 0.0, 2.0))) * res_scale;
			float wob_amt = (drawn_mode == 0 || drawn_mode == 1) ? drawn_wobble * 2.0 : 0.0;
			vec2 wob_uv = FRAGCOORD.xy / (9.0 * res_scale);
			vec2 wob = vec2(vnoise(wob_uv + vec2(3.1, 7.4)), vnoise(wob_uv + vec2(11.7, 2.3))) - 0.5;
			vec2 suv = clamp(center_uv + wob * step_uv * wob_amt, vec2(0.001), vec2(0.999));
			vec2 duv = step_uv * er;
			vec3 cc = sample_src(suv);
			vec3 cn = sample_src(suv + vec2(0.0, -duv.y));
			vec3 cs = sample_src(suv + vec2(0.0, duv.y));
			vec3 ce = sample_src(suv + vec2(duv.x, 0.0));
			vec3 cw = sample_src(suv + vec2(-duv.x, 0.0));
			vec3 ctl = sample_src(suv + vec2(-duv.x, -duv.y));
			vec3 ctr = sample_src(suv + vec2(duv.x, -duv.y));
			vec3 cbl = sample_src(suv + vec2(-duv.x, duv.y));
			vec3 cbr = sample_src(suv + vec2(duv.x, duv.y));
			float edge_contour = contour_signal(cc, ctl, cn, ctr, cw, ce, cbl, cs, cbr);
			float strength = clamp(drawn_strength, 0.0, 1.0);
			float mono = drawn_mono ? 1.0 : 0.0;
			vec2 vp = tex_size / res_scale;
			vec4 cut = vec4(0.0);
			if (drawn_mode == 45) {
				float cm = gdp_cut_mask(cc);
				float cm_ul = gdp_cut_mask(ctl);
				float cm_dr = gdp_cut_mask(cbr);
				float hi = cm * (1.0 - max(cm_ul, max(gdp_cut_mask(cn), gdp_cut_mask(cw))));
				float lo = cm * (1.0 - max(cm_dr, max(gdp_cut_mask(cs), gdp_cut_mask(ce))));
				vec2 sh = vec2(1.0) / vp;
				float ms = gdp_cut_mask(sample_src(suv - sh * vec2(3.5, 3.5)))
					+ gdp_cut_mask(sample_src(suv - sh * vec2(6.5, 6.5)))
					+ gdp_cut_mask(sample_src(suv - sh * vec2(9.5, 7.5)))
					+ gdp_cut_mask(sample_src(suv - sh * vec2(7.5, 9.5)));
				float shadow = smoothstep(0.10, 0.65, ms * 0.25) * (1.0 - cm);
				cut = vec4(cm, shadow, hi, lo);
			}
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
				float r = clamp(2.0 + watercolor_bleed * 1.8, 1.0, 14.0) * res_scale;
				vec2 ruv = step_uv * r;
				vec3 c0 = final_rgb;
				vec3 ctl = apply_color_adjust(sample_src(center_uv + vec2(-ruv.x, -ruv.y)));
				vec3 ct = apply_color_adjust(sample_src(center_uv + vec2(0.0, -ruv.y)));
				vec3 ctr = apply_color_adjust(sample_src(center_uv + vec2(ruv.x, -ruv.y)));
				vec3 cl = apply_color_adjust(sample_src(center_uv + vec2(-ruv.x, 0.0)));
				vec3 cr = apply_color_adjust(sample_src(center_uv + vec2(ruv.x, 0.0)));
				vec3 cbl = apply_color_adjust(sample_src(center_uv + vec2(-ruv.x, ruv.y)));
				vec3 cb = apply_color_adjust(sample_src(center_uv + vec2(0.0, ruv.y)));
				vec3 cbr = apply_color_adjust(sample_src(center_uv + vec2(ruv.x, ruv.y)));
				vec3 paint = gdp_paint(c0, ctl, ct, ctr, cl, cr, cbl, cb, cbr, p, watercolor_paper, watercolor_grain, watercolor_edge, watercolor_saturation, watercolor_detail, watercolor_lighten);
				final_rgb = mix(final_rgb, paint, ws);
			}
		}

		if (crt_enabled) {
			vec2 cpx = 1.0 / tex_size;
			float off = crt_chromatic * crt_strength * cpx.x * 20.0;
			vec3 ca;
			ca.r = texture(screen_texture, clamp(SCREEN_UV + vec2(off, 0.0), vec2(0.0), vec2(1.0))).r;
			ca.g = original.g;
			ca.b = texture(screen_texture, clamp(SCREEN_UV - vec2(off, 0.0), vec2(0.0), vec2(1.0))).b;
			final_rgb = mix(final_rgb, ca, 0.35 * clamp(crt_strength, 0.0, 1.0));
			vec2 uv2 = SCREEN_UV * 2.0 - 1.0;
			float vig = 1.0 - dot(uv2, uv2) * 0.25 * crt_vignette * crt_strength;
			final_rgb *= clamp(vig, 0.0, 1.0);
			final_rgb += (hash21(FRAGCOORD.xy + TIME * 60.0) - 0.5) * crt_noise * crt_strength;
			final_rgb = clamp(final_rgb, vec3(0.0), vec3(1.0));
		}

		COLOR = mix(original, vec4(final_rgb, original.a), mix_amount);
	}
}
