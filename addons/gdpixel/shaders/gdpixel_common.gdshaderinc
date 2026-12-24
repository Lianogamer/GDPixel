// Shared helpers and style algorithms for GDPixel.
// All procedural patterns expect `p` in resolution-independent virtual pixels
// (real pixels divided by res_scale = max(1, height / 720)).

// Cardboard style options (shared by screen, canvas item and 3D shaders).
uniform int cardboard_palette : hint_range(0, 17) = 0;
uniform vec4 cardboard_base_color = vec4(0.795, 0.625, 0.405, 1.0);
uniform vec4 cardboard_piece_color = vec4(0.90, 0.77, 0.55, 1.0);
uniform vec4 cardboard_ink_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 cardboard_single_ink_color = vec4(0.16, 0.09, 0.055, 1.0);
uniform vec4 cardboard_tape_color = vec4(0.98, 0.94, 0.78, 1.0);
uniform vec4 cardboard_stamp_color = vec4(0.20, 0.12, 0.08, 1.0);
uniform vec4 cardboard_label_color = vec4(0.96, 0.93, 0.84, 1.0);
uniform int cardboard_ink_mode : hint_range(0, 3) = 0;
uniform float cardboard_ink_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float cardboard_flutes : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float cardboard_flute_scale : hint_range(0.4, 2.5, 0.05) = 1.0;
uniform int cardboard_flute_dir : hint_range(0, 3) = 0;
uniform float cardboard_creases : hint_range(0.0, 1.5, 0.01) = 1.0;
uniform float cardboard_tape : hint_range(0.0, 1.5, 0.01) = 1.0;
uniform float cardboard_tape_width : hint_range(0.4, 2.0, 0.01) = 1.0;
uniform float cardboard_tear : hint_range(0.0, 1.5, 0.01) = 1.0;
uniform float cardboard_wear : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float cardboard_cutout : hint_range(0.0, 1.5, 0.01) = 1.0;
uniform float cardboard_shadow : hint_range(0.0, 1.5, 0.01) = 1.0;
uniform float cardboard_rainbow : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float cardboard_label : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform int cardboard_stamp : hint_range(0, 3) = 0;
uniform float cardboard_stamp_scale : hint_range(0.5, 2.0, 0.05) = 1.0;


float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.56);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	return vnoise(p) * 0.65 + vnoise(p * 2.03 + vec2(17.1, 9.2)) * 0.35;
}

float luminance(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 0.00001)), d / (q.x + 0.00001), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

// Smooth staircase: flat bands joined by short ramps so gradients posterize
// into clean cel steps without breaking into noisy islands.
float soft_band(float x, float bands) {
	float b = max(bands, 1.0);
	float t = clamp(x, 0.0, 1.0) * b;
	float i = floor(t);
	float f = t - i;
	float s = smoothstep(0.34, 0.66, f);
	return clamp((i + s) / b, 0.0, 1.0);
}

// Contour response across a 3x3 tap ring. The full local contrast is gated
// to the DARK side of each boundary: ink lines hug the shadow side of bright
// shapes and outlines of dark shapes sit inside the dark shape. This keeps
// bright/coloured fills (and especially small text glyphs) clean instead of
// burying them under a thick black stroke.
float contour_signal(vec3 c, vec3 tl, vec3 t, vec3 tr, vec3 l, vec3 r, vec3 bl, vec3 b, vec3 br) {
	float lc = luminance(c);
	float ltl = luminance(tl);
	float lt = luminance(t);
	float ltr = luminance(tr);
	float ll = luminance(l);
	float lr = luminance(r);
	float lbl = luminance(bl);
	float lb = luminance(b);
	float lbr = luminance(br);
	float lmax = max(max(ltl, lt), max(ltr, ll));
	lmax = max(lmax, max(max(lr, lbl), max(lb, lbr)));
	float lmin = min(min(ltl, lt), min(ltr, ll));
	lmin = min(lmin, min(min(lr, lbl), min(lb, lbr)));
	float hi = max(lmax, lc);
	float lo = min(lmin, lc);
	float lspan = hi - lo;
	float cspan = max(max(length(tl - c), length(t - c)), max(length(tr - c), length(l - c)));
	cspan = max(cspan, max(max(length(r - c), length(bl - c)), max(length(b - c), length(br - c))));
	float span = max(lspan, cspan * 0.40);
	// 1 on the darkest side of the neighborhood, 0 on the brightest side.
	float ratio = (hi - lc) / max(hi - lo, 0.001);
	float gate = smoothstep(0.30, 0.66, ratio);
	return span * gate;
}

// ---------------------------------------------------------------------------
// Paper and drawing helpers

vec3 paper_base(vec2 p, float paper) {
	vec3 col = vec3(0.958, 0.943, 0.905);
	// Broad warm mottling, then fine tooth that catches the graphite.
	float cloud = fbm2(p * 0.020 + vec2(3.1, 8.4)) - 0.5;
	float tooth = vnoise(p * 0.90 + vec2(7.3, 2.7)) - 0.5;
	float fiber = vnoise(p * vec2(0.20, 1.05)) - 0.5;
	float amt = clamp(paper, 0.0, 1.0);
	col *= 1.0 + cloud * 0.085 * amt + tooth * 0.050 * amt + fiber * 0.030 * amt;
	return col;
}

// Organic hand-shading marks: thin warped directional graphite strokes
// (about 14 px long, 2.6 px wide at hatch_scale 16) instead of a line grid.
// x = main strokes, y = fine tooth, z = cross strokes for deep shadow.
vec3 pencil_strokes(vec2 p, float scale) {
	float k = max(scale, 4.0) / 16.0;
	vec2 q = p / k;
	vec2 w = vec2(fbm2(q * 0.018 + vec2(3.7, 1.9)), fbm2(q * 0.018 + vec2(8.2, 6.4))) - 0.5;
	vec2 wp = q + w * 14.0;
	vec2 r = vec2(wp.x * 0.80 + wp.y * 0.60, -wp.x * 0.60 + wp.y * 0.80);
	float a = vnoise(vec2(r.x / 14.0, r.y / 2.6));
	float b = vnoise(vec2(r.x / 6.0 + 9.0, r.y / 1.55 + 3.0));
	vec2 r2 = vec2(wp.x * 0.55 - wp.y * 0.83, wp.x * 0.83 + wp.y * 0.55);
	float c = vnoise(vec2(r2.x / 15.0 + 5.0, r2.y / 2.9 + 2.0));
	return vec3(a, b, c);
}

// ---------------------------------------------------------------------------
// Comic: clean cel bands, vivid colors, bold ink contour on the dark side.

vec3 gdp_comic(vec3 base, float edge, float bands, float sat_boost, float contrast, float outline, float edge_threshold, float detail, float mono) {
	vec3 c = clamp((base - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 hsv = rgb2hsv(c);
	// Band in sqrt(V) so dark tones keep finer steps instead of splitting
	// into huge posterized patches.
	float lv = sqrt(clamp(hsv.z, 0.0, 1.0));
	float lq = soft_band(lv, max(bands, 2.0));
	float nl = mix(hsv.z, lq * lq, 0.80);
	hsv.z = nl;
	hsv.y = clamp(hsv.y * sat_boost, 0.0, 1.0);
	vec3 col = hsv2rgb(hsv);

	// Classic comic color script: cool inky shadows, warm sunny highlights.
	float lum = luminance(col);
	col = mix(col, col * vec3(0.88, 0.93, 1.12), smoothstep(0.34, 0.03, lum) * 0.52);
	col = mix(col, col * vec3(1.07, 1.02, 0.92), smoothstep(0.60, 0.98, lum) * 0.34);

	// Detail slider restores a little of the original gradient.
	col = mix(col, base, clamp(detail, 0.0, 1.0) * 0.10);
	col = clamp(col, 0.0, 1.0);

	// Bold clean contour.
	float th = 0.10 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.14, edge);
	line = clamp(line * clamp(outline, 0.0, 1.8) * 0.92, 0.0, 1.0);
	col = mix(col, vec3(0.040, 0.036, 0.058), line);

	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Sketch: layered pencil strokes, grainy graphite tone and paper tooth.

vec3 gdp_sketch(vec3 base, float edge, vec2 p, float outline, float hatch, float hatch_scale, float edge_threshold, float ink_amt, float paper, float contrast, float mono) {
	vec3 paper_col = paper_base(p, paper);
	float lum = luminance(base);
	float dark = 1.0 - lum;
	// Apply contrast to the tone, never to the paper.
	float cg = 1.0 + (contrast - 1.0) * 0.85;
	dark = clamp((dark - 0.5) * cg + 0.5, 0.0, 1.0);

	float keep = 1.0 - clamp(ink_amt, 0.0, 1.0);
	vec3 chroma = base / max(max(base.r, max(base.g, base.b)), 0.06);
	// Colored-pencil lead keeps a hint of the local hue; graphite is neutral.
	vec3 pencil_tint = mix(vec3(1.0), chroma, 0.46) * 0.56;
	vec3 graphite = vec3(0.170, 0.164, 0.180);
	vec3 lead = mix(graphite, pencil_tint, keep * 0.55);
	vec3 lead_dark = mix(lead, graphite, 0.65) * 0.46;

	// Shading comes from hand-drawn strokes of graphite, not a line grid.
	// The fill stays light and airy so the drawing reads as a pencil sketch
	// and small text keeps its contrast against the paper.
	float tooth2 = vnoise(p * 1.10 + vec2(5.3, 1.9));
	vec3 marks = pencil_strokes(p, hatch_scale);
	float m1 = marks.x * 0.64 + marks.y * 0.36;
	float m2 = marks.z * 0.64 + marks.y * 0.36;
	float pressure = 0.70 + 0.30 * vnoise(p * 0.035 + vec2(9.0, 4.0));
	float hm = clamp(hatch, 0.0, 2.0);
	float shade = smoothstep(0.30, 0.99, dark);
	float fill_a = shade * pressure * 0.06;
	fill_a += shade * pressure * smoothstep(0.34, 0.86, m1) * 0.52 * hm;
	fill_a += smoothstep(0.72, 0.99, dark) * smoothstep(0.38, 0.86, m2) * 0.17 * hm;
	fill_a = clamp(fill_a, 0.0, 0.72);

	// Pencil contour: solid line with pressure variation and slight breaks.
	float th = 0.11 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.10, edge);
	float lpress = 0.78 + 0.22 * vnoise(p * 0.09 + vec2(4.0, 6.0));
	line = clamp(line * clamp(outline, 0.0, 2.0) * 1.0 * lpress, 0.0, 0.98);

	vec3 col = mix(paper_col, lead, fill_a);
	col = mix(col, lead_dark, line);
	// Paper grain shows through the pencil.
	col *= 1.0 - (tooth2 - 0.5) * 0.06 * clamp(paper, 0.0, 1.0);

	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Ink: bold pen contours, colored ink wash and pen hatching on paper.

vec3 gdp_ink(vec3 base, float edge, vec2 p, float outline, float hatch, float hatch_scale, float edge_threshold, float ink_amt, float paper, float contrast, float mono) {
	vec3 paper_col = paper_base(p, paper);
	float lum = luminance(base);
	float cg = 1.0 + (contrast - 1.0) * 0.85;
	lum = clamp((lum - 0.5) * cg + 0.5, 0.0, 1.0);
	float dark = 1.0 - lum;
	float keep = 1.0 - clamp(ink_amt, 0.0, 1.0);

	// Colored ink wash: highlights keep bare paper, shadows carry pigment.
	// The wash is translucent and blotchy so paper fibres and pooling stay
	// visible and the look reads as ink, not as a flat recolour.
	vec3 wash_target = mix(vec3(0.17, 0.16, 0.19), base, keep);
	wash_target = mix(wash_target, wash_target * wash_target * (3.0 - 2.0 * wash_target), 0.20);
	wash_target = pow(wash_target, vec3(0.86));
	float tone = smoothstep(0.12, 0.95, dark);
	float pool = fbm2(p * 0.040 + vec2(2.1, 5.7));
	float wash_amt = clamp(tone * 0.70 * (0.72 + 0.44 * pool), 0.0, 0.88);
	vec3 col = mix(paper_col, wash_target * paper_col * 1.03, wash_amt);

	// Organic pen hatching that thickens only where the ink wash is deep.
	vec3 hm = pencil_strokes(p, hatch_scale);
	float t1 = smoothstep(0.36, 0.74, hm.x * 0.62 + hm.y * 0.38);
	float t2 = smoothstep(0.42, 0.80, hm.z * 0.62 + hm.y * 0.38);
	float hatch_a = clamp((t1 * smoothstep(0.34, 0.68, dark) * 0.68 + t2 * smoothstep(0.66, 0.92, dark) * 0.50) * clamp(hatch, 0.0, 2.0), 0.0, 0.85);
	vec3 ink_col = vec3(0.055, 0.050, 0.066);
	col = mix(col, ink_col, hatch_a * 0.84);

	// Bold ink contour.
	float th = 0.12 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge);
	line = clamp(line * clamp(outline, 0.0, 1.8) * 1.0, 0.0, 0.98);
	col = mix(col, ink_col, line * 0.95);

	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Canvas painting: weighted Kuwahara brush dabs, bristle streaks, canvas weave.

float quad_weight(float v) {
	return 1.0 / (0.0012 + v * 16.0 + v * v * 260.0);
}

// Structure-aligned brush relief. Four rotated anisotropic bristle fields
// (long, thin strokes) are blended by the local gradient direction so the
// strokes follow the forms of the picture like real brush marks.
// Returns x = main bristle relief, y = finer secondary bristle, z = broad dabs.
vec3 paint_bristle(vec2 p, vec2 grad) {
	vec2 warp = vec2(fbm2(p * 0.014 + vec2(1.7, 8.2)), fbm2(p * 0.014 + vec2(9.4, 3.1))) - 0.5;
	vec2 q = p + warp * 26.0;

	float gm = length(grad);
	vec2 dir = (gm > 0.004) ? vec2(-grad.y, grad.x) / gm : vec2(0.80, 0.60);

	// Anisotropic noise: slow along the stroke axis, fast across it.
	float s0 = vnoise(vec2(q.x * 0.040, q.y * 0.62) + vec2(3.0, 7.0));
	float s2 = vnoise(vec2(q.y * 0.040 + 5.0, q.x * 0.62 + 1.0));
	float a1 = (q.x + q.y) * 0.7071;
	float c1 = (-q.x + q.y) * 0.7071;
	float s1 = vnoise(vec2(a1 * 0.040 + 11.0, c1 * 0.58 + 2.0));
	float a3 = (q.x - q.y) * 0.7071;
	float c3 = (q.x + q.y) * 0.7071;
	float s3 = vnoise(vec2(a3 * 0.040 + 7.0, c3 * 0.58 + 9.0));

	// Smooth angular blend of the four stroke fields (cos^4 lobes).
	float w0 = dir.x * dir.x; w0 *= w0;
	float w2 = dir.y * dir.y; w2 *= w2;
	float w1 = (dir.x + dir.y) * 0.7071; w1 *= w1; w1 *= w1;
	float w3 = (dir.x - dir.y) * 0.7071; w3 *= w3; w3 *= w3;
	float relief = (s0 * w0 + s1 * w1 + s2 * w2 + s3 * w3) / max(w0 + w1 + w2 + w3, 0.0001);

	float fine = vnoise(vec2(q.x * 0.55, q.y * 0.09) + vec2(19.0, 4.0)) * 0.5
		+ vnoise(vec2(q.y * 0.50 + 3.0, q.x * 0.10 + 12.0)) * 0.5;
	float dabs = vnoise(p * 0.055 + vec2(4.2, 1.3));
	return vec3(relief, fine, dabs);
}

// Embossed canvas weave, roughly in [-1, 1].
float canvas_height(vec2 p, float period) {
	vec2 cp = p / max(period, 1.5);
	float px = cp.x * 6.2831853;
	float py = cp.y * 6.2831853;
	float weave = sin(px) * sin(py);
	// Derivative-like relief lit from the upper left.
	float light = cos(px) * sin(py) * 0.62 + sin(px) * cos(py) * 0.78;
	// Thread fibers running along each thread direction.
	float fib = vnoise(vec2(cp.x * 0.40, cp.y * 2.8)) + vnoise(vec2(cp.x * 2.8 + 11.0, cp.y * 0.40)) - 1.0;
	return weave * 0.55 + light * 0.45 + fib * 0.35;
}

vec3 gdp_paint(vec3 c0, vec3 tl, vec3 t, vec3 tr, vec3 l, vec3 r, vec3 bl, vec3 b, vec3 br, vec2 p, float paper_amt, float grain_amt, float edge_amt, float sat_boost, float detail, float lighten) {
	// Weighted Kuwahara over four 2x2 neighborhoods (9 taps total).
	float l0 = luminance(c0);
	float ltl = luminance(tl);
	float lt = luminance(t);
	float ltr = luminance(tr);
	float ll = luminance(l);
	float lr = luminance(r);
	float lbl = luminance(bl);
	float lb = luminance(b);
	float lbr = luminance(br);

	vec3 a0 = (tl + t + l + c0) * 0.25;
	float m0 = (ltl + lt + ll + l0) * 0.25;
	float v0 = ((ltl - m0) * (ltl - m0) + (lt - m0) * (lt - m0) + (ll - m0) * (ll - m0) + (l0 - m0) * (l0 - m0)) * 0.25;

	vec3 a1 = (t + tr + c0 + r) * 0.25;
	float m1 = (lt + ltr + l0 + lr) * 0.25;
	float v1 = ((lt - m1) * (lt - m1) + (ltr - m1) * (ltr - m1) + (l0 - m1) * (l0 - m1) + (lr - m1) * (lr - m1)) * 0.25;

	vec3 a2 = (l + c0 + bl + b) * 0.25;
	float m2 = (ll + l0 + lbl + lb) * 0.25;
	float v2 = ((ll - m2) * (ll - m2) + (l0 - m2) * (l0 - m2) + (lbl - m2) * (lbl - m2) + (lb - m2) * (lb - m2)) * 0.25;

	vec3 a3 = (c0 + r + b + br) * 0.25;
	float m3 = (l0 + lr + lb + lbr) * 0.25;
	float v3 = ((l0 - m3) * (l0 - m3) + (lr - m3) * (lr - m3) + (lb - m3) * (lb - m3) + (lbr - m3) * (lbr - m3)) * 0.25;

	float w0 = quad_weight(v0);
	float w1 = quad_weight(v1);
	float w2 = quad_weight(v2);
	float w3 = quad_weight(v3);
	vec3 paint = (a0 * w0 + a1 * w1 + a2 * w2 + a3 * w3) / (w0 + w1 + w2 + w3);

	// Pigment pooling along shape edges: strong color jumps collect darker
	// pigment, which gives hand-painted shapes their drawn-in contour.
	float jump = max(max(length(c0 - t), length(c0 - b)), max(length(c0 - l), length(c0 - r)));
	float rim = smoothstep(0.04, 0.34, jump);
	float ea = clamp(edge_amt, 0.0, 2.0);
	paint *= 1.0 - rim * ea * 0.24;

	// Varnish-like grade: richer color, deeper darks, luminous lights.
	paint = clamp(paint, 0.0, 1.0);
	paint = paint * paint * (3.0 - 2.0 * paint) * 0.20 + paint * 0.80;
	paint = paint * 0.965 + 0.022;
	vec3 hsv = rgb2hsv(clamp(paint, 0.0, 1.0));
	hsv.y = clamp(hsv.y * sat_boost, 0.0, 1.0);
	paint = hsv2rgb(hsv);

	float lum = luminance(paint);
	// Warm sunlight, cool shadow: classic oil-painting color script.
	paint += vec3(0.030, 0.014, -0.020) * smoothstep(0.42, 1.0, lum);
	paint += vec3(-0.018, -0.008, 0.032) * smoothstep(0.42, 0.0, lum);

	// Structure-aligned bristle relief: lit ridges, shaded valleys, and
	// broad color dabs that break up mechanical gradients.
	vec2 grad = vec2(lr - ll, lb - lt);
	vec3 brush = paint_bristle(p, grad);
	float relief = brush.x;
	float fine = brush.y;
	float dabs = brush.z;
	float pa = clamp(paper_amt, 0.0, 1.0);
	paint *= 0.84 + 0.30 * relief;
	paint += vec3(0.034, 0.020, -0.012) * (relief - 0.5);
	paint *= 0.93 + 0.14 * fine;
	paint *= 0.93 + 0.14 * dabs;

	// Woven canvas: embossed thread grid with warp/weft fiber and a hint of
	// warm gesso catching the raised threads.
	float cper = 3.9;
	float weave = canvas_height(p, cper);
	paint *= 1.0 + weave * (0.15 + 0.14 * pa);
	paint += vec3(0.060, 0.052, 0.038) * smoothstep(0.18, 0.95, weave) * pa * 0.24;

	// Keep a little source detail so the picture stays readable. Strong local
	// jumps (letter strokes, thin lines) retain more of the crisp source so
	// text stays legible on top of the brushwork.
	float keep_detail = clamp(detail, 0.0, 1.0) * 0.22 + smoothstep(0.10, 0.46, jump) * 0.30;
	paint = mix(clamp(paint, 0.0, 1.0), c0, clamp(keep_detail, 0.0, 0.60));
	paint *= 1.0 - (vnoise(p * 1.10 + vec2(4.0, 7.0)) - 0.5) * clamp(grain_amt, 0.0, 1.0) * 0.42;
	paint += lighten;
	return clamp(paint, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Newspaper: rotated AM halftone with proper dot-area tone mapping.

vec3 gdp_newspaper(vec3 base, vec2 p, float scale, float contrast, float angle, float mono, float paper_amt, float invert, float soften, float ink_strength, float background, float color_dots, float detail_amt) {
	float lum = luminance(base);
	// Print lifts the shadows (gamma) so dark scenes still read as dot tone
	// instead of collapsing into solid black slabs. Higher contrast raises
	// the exponent (deeper ink), lower washes the print out.
	float expo = clamp(0.42 * contrast, 0.12, 3.0);
	float tone = clamp(pow(clamp(lum, 0.0, 1.0), expo), 0.0, 1.0);
	float dark = 1.0 - tone;

	// Rotated grid. `dist` is normalized so 1.0 is the cell corner; a dot of
	// radius r covers fraction pi * r^2 / 2 of the cell, hence r = 0.798 * sqrt(f).
	float ca = cos(angle);
	float sa = sin(angle);
	vec2 rp = mat2(vec2(ca, -sa), vec2(sa, ca)) * (p / max(scale, 1.0));
	vec2 grid = fract(rp) - 0.5;
	float dist = length(grid) * 1.41421356;
	float radius = sqrt(clamp(dark, 0.0, 1.0)) * 0.798;
	float aa = max(soften, 0.012);
	float dot_mask = 1.0 - smoothstep(radius - aa, radius + aa, dist);
	// Merge dots into solid ink in the deepest shadows.
	dot_mask = max(dot_mask, smoothstep(0.90, 0.99, dark));
	dot_mask *= smoothstep(0.006, 0.040, dark);

	vec3 paper_col = vec3(0.938, 0.925, 0.878);
	paper_col *= 0.955 + 0.085 * fbm2(p / 34.0);
	paper_col *= 0.985 + 0.030 * vnoise(p * 1.05);

	// Ink coverage is slightly uneven, like real newsprint.
	float ink_tex = 0.88 + 0.16 * fbm2(p * 0.09 + vec2(5.0, 2.0));
	float cover = clamp(dot_mask * ink_strength * ink_tex, 0.0, 1.0);

	vec3 ink_col = vec3(0.075, 0.072, 0.070);
	if (color_dots > 0.5) {
		vec3 hsv = rgb2hsv(base);
		hsv.y = clamp(hsv.y * 1.15, 0.0, 1.0);
		ink_col = clamp(hsv2rgb(hsv) * 0.82, vec3(0.0), vec3(1.0));
	}
	if (invert > 0.5) {
		vec3 old_paper = paper_col;
		paper_col = vec3(0.10, 0.098, 0.11);
		paper_col *= 0.96 + 0.08 * fbm2(p / 34.0);
		ink_col = old_paper;
	}

	vec3 printed = mix(paper_col, ink_col, cover);
	// Keep fine structures (letters, thin lines) readable: where the source
	// changes sharply between neighbouring pixels, print solid ink instead of
	// breaking the shape into dots.
	float dpx = length(dFdx(base)) + length(dFdy(base));
	float sharp = smoothstep(0.03, 0.14, dpx) * clamp(detail_amt, 0.0, 1.0);
	vec3 solid = mix(paper_col, ink_col, smoothstep(0.30, 0.62, dark));
	printed = mix(printed, solid, sharp * 0.85);
	// Old paper build-up: warm tint where paper dominates.
	printed = mix(printed, printed * paper_col * 1.08, clamp(paper_amt, 0.0, 1.0) * 0.35);
	printed *= 1.0 - clamp(background, 0.0, 1.0) * 0.18;
	printed = clamp(printed, vec3(0.0), vec3(1.0));
	return mix(base, printed, clamp(mono, 0.0, 1.0));
}

// ---------------------------------------------------------------------------
// Extra drawn/print styles. All of them take `rnd` (0..1 randomness) and
// `seed` so the same filter can be re-rolled for unique strokes, tiles and
// dabs.

// Woodcut / linocut block print: two-tone carved ink on warm cream paper.
vec3 gdp_woodcut(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 17.3, seed * 9.1);
	float lum = luminance(base);
	lum = clamp((lum - 0.5) * contrast + 0.5, 0.0, 1.0);
	lum = pow(max(lum, 0.0), 0.60);
	float gr = vnoise(vec2((q.x + q.y) * 0.075 + 3.0, (q.x - q.y) * 0.58) + seed);
	float bl = fbm2(q * 0.032 + 5.0);
	float tone = clamp(lum + (bl - 0.5) * (0.10 + 0.22 * rnd) + (gr - 0.5) * (0.05 + 0.10 * rnd), 0.0, 1.0);
	// Solid ink masses in the shadows.
	float ink = 1.0 - smoothstep(0.30, 0.44, tone);
	// Gouge cuts: white lines carved out of the ink block.
	float gouge = vnoise(vec2((q.x - q.y) * 0.52 + 7.0, (q.x + q.y) * 0.065) + seed);
	float carve = smoothstep(0.48, 0.66, gouge);
	ink *= 1.0 - carve * smoothstep(0.35, 0.75, ink) * 0.85;
	// Mid tones are cut as separate hatch dashes.
	float mid = (1.0 - smoothstep(0.42, 0.66, tone)) * smoothstep(0.24, 0.42, tone);
	float hatch = smoothstep(0.52, 0.72, vnoise(vec2((q.x + q.y) * 0.50 + 11.0, (q.x - q.y) * 0.08) + seed));
	ink = max(ink, mid * hatch * 0.80);
	// Contour lines are cut bold and black.
	float th = 0.14 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 2.0) * 0.95;
	ink = clamp(max(ink, line), 0.0, 1.0);
	// Ink erosion: tiny paper flecks inside large black areas.
	ink *= 0.88 + 0.18 * smoothstep(0.18, 0.70, vnoise(q * 0.80 + 2.0));
	vec3 paper = vec3(0.935, 0.900, 0.800) * (0.92 + 0.13 * fbm2(q * 0.055 + 1.0));
	vec3 hue = base / max(max(base.r, max(base.g, base.b)), 0.08);
	vec3 ink_col = vec3(0.085, 0.068, 0.080) + hue * 0.14 * (1.0 - mono);
	vec3 col = mix(paper, ink_col, clamp(ink, 0.0, 1.0));
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Chalk on a dark slate blackboard: dusty pastel strokes, erased smudges.
vec3 gdp_chalk(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 11.7, seed * 5.3);
	float lum = luminance(base);
	lum = clamp((lum - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 board = vec3(0.105, 0.135, 0.122);
	board *= 0.80 + 0.42 * fbm2(q * 0.014 + vec2(2.0, 7.0));
	// Eraser smudges left on the board.
	float smudge = smoothstep(0.55, 0.80, fbm2(q * 0.008 + 11.0));
	board = mix(board, board * 1.7 + vec3(0.02, 0.025, 0.022), smudge * 0.35);
	// Chalk strokes: short pastel marks, angle re-rolled by the seed.
	float ang = (hash21(vec2(seed, 3.7)) - 0.5) * 1.2;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 r = vec2(q.x * ca + q.y * sa, -q.x * sa + q.y * ca);
	float stroke = vnoise(vec2(r.x * 0.06 + seed, r.y * 0.55));
	float stroke2 = vnoise(vec2(r.x * 0.22 + 4.0, r.y * 0.90 + seed));
	float fine = vnoise(q * vec2(0.95, 0.55) + 4.0);
	float tooth = vnoise(q * 0.34 + 9.0);
	// Pastel chalk colour lifted from the source hue.
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.10, 0.0, 1.0);
	hsv.z = clamp(0.58 + pow(max(lum, 0.0001), 0.40) * 0.46, 0.0, 1.0);
	vec3 chalk = hsv2rgb(hsv);
	chalk = mix(chalk, vec3(0.93, 0.93, 0.89), 0.16);
	// Bright areas are heavily chalked, shadows stay board.
	float cover = smoothstep(0.12, 0.72, lum + (stroke - 0.5) * (0.22 + 0.30 * rnd) + (tooth - 0.5) * 0.16);
	cover *= 0.55 + 0.45 * smoothstep(0.25, 0.75, fine);
	cover *= 0.75 + 0.25 * stroke2;
	// Stray chalk dust specks.
	float speck = smoothstep(0.955, 0.995, vnoise(q * 1.15 + 13.0)) * (0.4 + 0.6 * rnd);
	cover = clamp(max(cover, speck * 0.35), 0.0, 1.0);
	// Bright chalk contour.
	float th = 0.15 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.12, edge) * clamp(outline, 0.0, 1.8) * 0.92;
	line *= 0.55 + 0.45 * smoothstep(0.25, 0.75, fine);
	vec3 col = board;
	col = mix(col, chalk, cover * 0.92);
	col = mix(col, vec3(0.94, 0.93, 0.88), clamp(line, 0.0, 0.88));
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Mosaic: hand-cut square tiles with grout, bevels and random shade jitter.
vec3 gdp_mosaic(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 1.85, 12.0, 64.0);
	vec2 q = p + vec2(seed * 23.1, seed * 7.9);
	float tilt = (hash21(vec2(seed, 8.1)) - 0.5) * 0.5 * rnd;
	float ct = cos(tilt);
	float st = sin(tilt);
	q = vec2(q.x * ct + q.y * st, -q.x * st + q.y * ct);
	// Staggered rows with random row offsets.
	float row = floor(q.y / cell);
	float row_off = hash21(vec2(row, seed * 3.1 + 1.7)) * rnd;
	vec2 g = vec2(q.x / cell + row_off, q.y / cell);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h1 = hash21(id + seed * 5.3);
	float h2 = hash21(id * 1.7 + seed * 2.9 + 4.0);
	float h3 = hash21(id * 2.3 + seed + 9.0);
	float mx = 0.032 + 0.025 * h1 + 0.018 * rnd;
	float my = 0.032 + 0.025 * h2 + 0.018 * rnd;
	vec2 d2 = abs(f - 0.5);
	vec2 ed = vec2(0.5 - mx - d2.x, 0.5 - my - d2.y);
	float min_ed = min(ed.x, ed.y);
	float tile_mask = smoothstep(-0.010, 0.016, min_ed);
	// Tile colour: local picture colour with random brightness/hue jitter.
	float shade = 1.0 + (h3 - 0.5) * 0.34 * (0.4 + rnd);
	vec3 tile = base * shade;
	vec3 hsv = rgb2hsv(clamp(tile, 0.0, 1.0));
	hsv.x = fract(hsv.x + (h1 - 0.5) * 0.08 * rnd);
	hsv.y = clamp(hsv.y * (0.95 + 0.25 * h2 * rnd), 0.0, 1.0);
	tile = hsv2rgb(hsv);
	// Bevel highlight top-left, shade bottom-right.
	float bev = clamp(-(f.x - 0.5 + f.y - 0.5) * 2.2, -1.0, 1.0);
	float rim = smoothstep(0.13, 0.0, min_ed);
	tile *= 1.0 + bev * 0.13;
	tile += vec3(0.90, 0.86, 0.76) * rim * max(bev, 0.0) * 0.26;
	tile *= 1.0 - rim * max(-bev, 0.0) * 0.22;
	// Grout with sandy grain.
	vec3 grout = vec3(0.20, 0.19, 0.18) * (0.82 + 0.32 * fbm2(q * 0.25 + 3.0));
	float th = 0.17 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.55;
	vec3 col = mix(grout * 1.35, tile, tile_mask);
	col *= 1.0 - line * 0.45;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Fluted / reeded glass: wavy vertical ribs with refraction glints and
// chromatic fringing, like looking through an old glass pane.
vec3 gdp_glass_style(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float rnd, float seed, float mono) {
	float flute = clamp(hatch_scale * 1.55, 12.0, 56.0);
	vec2 q = p + vec2(seed * 7.3, seed * 2.1);
	float tilt = (hash21(vec2(seed, 4.4)) - 0.5) * 0.30 * rnd;
	float ct = cos(tilt);
	float st = sin(tilt);
	vec2 r = vec2(q.x * ct + q.y * st, -q.x * st + q.y * ct);
	// Broad slow warp so the flutes are not perfectly straight.
	float wob = (fbm2(vec2(r.x * 0.008 + seed, r.y * 0.020)) - 0.5) * 1.6 * (0.4 + rnd);
	float x = r.x / flute + wob;
	float rib = sin(x * 6.2831853);
	float rib2 = sin(x * 12.5663706 + 1.3);
	// Gentle cylinder-like shading: soft bands, not harsh stripes.
	float shade = 0.90 + 0.12 * rib + 0.035 * rib2;
	vec3 col = base * shade;
	// Chromatic fringing only where the picture has real edges.
	float fringe = smoothstep(0.10, 0.55, edge);
	col.r += 0.055 * fringe * smoothstep(0.25, 0.95, rib);
	col.b -= 0.055 * fringe * smoothstep(0.25, 0.95, -rib);
	// Frosted haze, stronger in the troughs.
	float frost = fbm2(vec2(r.x * 0.20, r.y * 0.045) + 3.0);
	col = mix(col, vec3(luminance(col)) * 1.06 + 0.05, (0.10 + 0.14 * frost) * (0.6 + 0.4 * (1.0 - rib * 0.5)));
	// Specular glint along the crests.
	float glint = pow(max(rib, 0.0), 14.0);
	col += vec3(0.20, 0.21, 0.23) * glint * (0.5 + 0.3 * rnd);
	// A broad diagonal sheen across the pane.
	float sheen = smoothstep(0.22, 0.0, abs(fract((r.x + r.y * 0.7) / 420.0 + seed) - 0.5));
	col += vec3(0.05, 0.06, 0.07) * sheen * 0.5;
	// Dust specks trapped in the glass.
	float dust = smoothstep(0.965, 1.0, vnoise(q * 0.8 + 4.0));
	col += dust * 0.10;
	// Pane seams from strong edges.
	float th = 0.18 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.45;
	col *= 1.0 - line * 0.55;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Pointillism: jittered, randomly rotated dabs of pure colour on warm paper.
vec3 gdp_pointillism(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.80, 6.0, 40.0);
	vec2 q = p + vec2(seed * 13.1, seed * 4.7);
	float ang = 0.35 + (hash21(vec2(seed, 1.3)) - 0.5) * 0.7 * rnd;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 r = vec2(q.x * ca + q.y * sa, -q.x * sa + q.y * ca);
	vec2 g = r / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	vec2 jit = vec2(hash21(id + seed * 3.3), hash21(id + seed * 5.7 + 2.0)) - 0.5;
	vec2 c = vec2(0.5) + jit * (0.35 + 0.45 * rnd);
	vec2 dv = f - c;
	// Random elongated dab shape and orientation.
	float da = hash21(id + seed * 7.1) * 3.14159;
	float dc = cos(da);
	float ds = sin(da);
	vec2 dr = vec2(dv.x * dc + dv.y * ds, -dv.x * ds + dv.y * dc);
	float elong = 0.85 + 0.5 * hash21(id + seed * 9.3) * rnd;
	dr.x *= elong;
	float dist = length(dr);
	float lum = luminance(base);
	float radius = 0.28 + 0.22 * (1.0 - lum);
	float dab_mask = 1.0 - smoothstep(radius - 0.10, radius + 0.06, dist);
	// Pure colour dab with random value/hue variation.
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.35 + 0.12, 0.0, 1.0);
	hsv.z = clamp(0.45 + lum * 0.62 + (hash21(id + 6.0) - 0.5) * 0.16 * rnd, 0.0, 1.0);
	hsv.x = fract(hsv.x + (hash21(id + seed * 11.0) - 0.5) * 0.06 * rnd);
	vec3 dab = hsv2rgb(hsv);
	// Very bright areas (white lettering, highlights) use near-white warm dabs.
	dab = mix(dab, vec3(0.98, 0.965, 0.91), smoothstep(0.72, 0.98, lum) * 0.70);
	if (mono > 0.5) dab = vec3(luminance(dab));
	vec3 paper = vec3(0.945, 0.925, 0.870) * (0.95 + 0.08 * fbm2(p * 0.05 + seed));
	vec3 under = mix(paper, base, 0.14);
	float th = 0.17 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.75;
	vec3 col = mix(under, dab, dab_mask);
	col = mix(col, dab * 0.28, clamp(line, 0.0, 0.85) * 0.75);
	return clamp(col, 0.0, 1.0);
}

// Crayon / wax pastel drawing: saturated waxy strokes on paper tooth.
vec3 gdp_crayon(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	vec3 paper_col = paper_base(p, 0.42);
	vec2 q = p + vec2(seed * 9.7, seed * 3.3);
	float lum = luminance(base);
	lum = clamp((lum - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.40 + 0.10, 0.0, 1.0);
	hsv.z = clamp(0.44 + lum * 0.56, 0.0, 0.99);
	vec3 wax = hsv2rgb(hsv);
	// Long directional wax strokes instead of uniform grain.
	float k = max(hatch_scale, 6.0) / 14.0;
	vec2 s = q / k;
	float ang = (hash21(vec2(seed, 2.2)) - 0.5) * 1.4;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 r = vec2(s.x * ca + s.y * sa, -s.x * sa + s.y * ca);
	float m1 = vnoise(vec2(r.x * 0.055 + seed, r.y * 0.42));
	float m2 = vnoise(vec2(r.y * 0.060 + 4.0 + seed, r.x * 0.40 + 2.0));
	float tooth = vnoise(q * 0.85 + vec2(3.0, 9.0));
	float grain = vnoise(q * 0.32 + vec2(8.0, 1.0));
	float scribble = smoothstep(0.30, 0.70, m1 * 0.62 + m2 * 0.38);
	float tone = 1.0 - lum;
	// Wax builds up with pressure in the shadows.
	float wax_amt = smoothstep(0.06, 0.70, tone * 0.95 + (scribble - 0.5) * (0.28 + 0.18 * rnd));
	// Paper tooth resists the wax, leaving tiny light gaps.
	float resist = smoothstep(0.28, 0.68, tooth + (grain - 0.5) * 0.30);
	wax_amt *= 0.42 + 0.58 * resist;
	wax_amt = clamp(wax_amt * 1.18, 0.0, 0.97);
	// Waxy sheen along the stroke ridges.
	wax *= 0.82 + 0.34 * scribble;
	vec3 col = mix(paper_col, wax, wax_amt);
	// Dark wax contour with pressure breaks.
	vec3 dark = mix(wax * 0.35, vec3(0.11, 0.10, 0.12), 0.55);
	float th = 0.13 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.11, edge) * clamp(outline, 0.0, 2.0) * 0.95;
	line *= 0.55 + 0.45 * smoothstep(0.25, 0.70, m2);
	col = mix(col, dark, clamp(line, 0.0, 0.92));
	col *= 1.0 - (tooth - 0.5) * 0.07;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Blueprint / cyanotype: deep blue print with white drafting lines and grid.
vec3 gdp_blueprint(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 3.1, seed * 6.3);
	float lum = luminance(base);
	vec3 blue = vec3(0.055, 0.19, 0.42);
	blue *= 0.82 + 0.36 * fbm2(q * 0.018 + 3.0);
	blue += vec3(0.0, 0.02, 0.04) * fbm2(q * 0.05 + 9.0);
	// White cyanotype linework from bright regions and contour edges.
	float th = 0.12 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 2.0) * 0.95;
	// Per-pixel detail catches thin UI frames the 3x3 contour can miss, so
	// every element keeps its border.
	float dpx = length(dFdx(base)) + length(dFdy(base));
	line = max(line, smoothstep(0.020, 0.090, dpx) * clamp(outline, 0.0, 1.6) * 0.85);
	float shade = smoothstep(0.40, 0.94, lum + (vnoise(q * 0.25 + seed) - 0.5) * 0.10 * rnd);
	// Drafting grid: fine minor lines and bold major lines.
	float minor = 12.0;
	float major = minor * 4.0;
	vec2 gm = abs(fract(q / minor) - 0.5);
	vec2 gM = abs(fract(q / major) - 0.5);
	float gl = max(smoothstep(0.46, 0.485, gm.x), smoothstep(0.46, 0.485, gm.y));
	float gL = max(smoothstep(0.482, 0.495, gM.x), smoothstep(0.482, 0.495, gM.y));
	float grid = max(gl * 0.32, gL * 0.72);
	vec3 line_col = vec3(0.80, 0.93, 1.0);
	vec3 col = blue;
	col = mix(col, line_col, clamp(line, 0.0, 0.95) * 0.92);
	col = mix(col, line_col * (0.80 + 0.20 * shade), clamp(shade, 0.0, 1.0) * 0.36);
	col = mix(col, line_col * 0.82, grid * 0.50);
	// Paper grain and blotchy exposure.
	col *= 0.94 + 0.10 * vnoise(q * 0.9 + 4.0);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Risograph: limited spot inks (blue / fluorescent pink / yellow) printed on
// cream paper with ink grain, roller streaks and random misregistration.
vec3 gdp_risograph(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.7, seed * 2.9);
	float lum = luminance(base);
	float t = clamp((lum - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	// Misregistration offset between the ink drums.
	float ra = hash21(vec2(seed, 9.1)) * 6.2831853;
	vec2 off_a = vec2(cos(ra), sin(ra)) * (1.2 + 2.2 * rnd);
	vec2 off_b = vec2(-off_a.y, off_a.x) * (0.8 + 1.4 * rnd);
	float n_a = vnoise((q + off_a) * 0.55) * 0.55 + vnoise((q + off_a) * 1.15 + 5.0) * 0.45;
	float n_b = vnoise((q + off_b) * 0.55 + 11.0) * 0.55 + vnoise((q + off_b) * 1.15 + 3.0) * 0.45;
	float blot = fbm2(q * 0.04 + 2.0);
	float dk = 1.0 - t;
	float c_blue = smoothstep(0.50, 0.30, t + (n_a - 0.5) * (0.22 + 0.28 * rnd) + (blot - 0.5) * 0.12);
	float c_pink = smoothstep(0.34, 0.62, t + (n_b - 0.5) * (0.24 + 0.30 * rnd)) * smoothstep(0.02, 0.22, dk + hsv.y * 0.35);
	float c_yel = smoothstep(0.62, 0.94, t + (n_a - 0.5) * 0.12) * smoothstep(0.02, 0.18, dk + hsv.y * 0.20) * 0.85;
	vec3 paper = vec3(0.95, 0.93, 0.87) * (0.95 + 0.08 * fbm2(q * 0.05 + 4.0));
	vec3 blue = vec3(0.10, 0.28, 0.66);
	vec3 pink = vec3(1.0, 0.30, 0.55);
	vec3 yellow = vec3(1.0, 0.84, 0.24);
	vec3 col = paper;
	col = mix(col, col * (1.0 - c_blue * 0.90) + blue * c_blue * 0.88, clamp(c_blue, 0.0, 1.0) * 0.86);
	col = mix(col, col * (1.0 - c_pink * 0.88) + pink * c_pink * 0.82, clamp(c_pink, 0.0, 1.0) * 0.82);
	col = mix(col, col * (1.0 - c_yel * 0.85) + yellow * c_yel * 0.80, clamp(c_yel, 0.0, 1.0) * 0.80);
	// Roller streaks and ink grain.
	float streak = vnoise(vec2(q.x * 0.012 + seed, q.y * 0.65)) - 0.5;
	col *= 1.0 + streak * 0.10 * (0.5 + rnd);
	col *= 0.94 + 0.10 * vnoise(q * 0.85 + 7.0);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Voronoi helper for stained glass: returns (F1, F2, cell hash A, cell hash B).
vec4 gdp_voronoi(vec2 x, float rnd, float seed) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float md = 8.0;
	float md2 = 8.0;
	float ch = 0.0;
	float ch2 = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash21(n + g + vec2(seed, 3.1)), hash21(n + g + vec2(11.0, seed + 17.0)));
			vec2 r = g + mix(vec2(0.5), o, 0.55 + 0.45 * rnd) - f;
			float d = dot(r, r);
			if (d < md) {
				md2 = md;
				md = d;
				ch = hash21(n + g + vec2(seed * 2.3 + 3.1, 7.7));
				ch2 = hash21(n + g + vec2(seed * 1.1 + 11.0, 1.3));
			} else if (d < md2) {
				md2 = d;
			}
		}
	}
	return vec4(sqrt(md), sqrt(md2), ch, ch2);
}

// Stained glass: irregular jewel-coloured panes separated by dark lead came.
vec3 gdp_stained(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 1.05, 8.0, 48.0);
	vec2 q = p / cell + vec2(seed * 3.7, seed * 1.9);
	// Organic hand-cut warp of the pane boundaries.
	vec2 warp = vec2(fbm2(q * 0.55 + seed), fbm2(q * 0.55 + 7.0 + seed)) - 0.5;
	q += warp * (0.25 + 0.35 * rnd);
	vec4 v = gdp_voronoi(q, rnd, seed);
	float border = v.y - v.x;
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.x = fract(hsv.x + (v.z - 0.5) * 0.10 * rnd);
	hsv.y = clamp(0.55 + hsv.y * 0.55, 0.0, 1.0);
	hsv.z = clamp(0.35 + hsv.z * 0.55 + (v.w - 0.5) * 0.14 * rnd, 0.12, 0.95);
	vec3 pane = hsv2rgb(hsv);
	// Glassy shading: brighter pane centers, cooler and darker near the lead.
	float gd = smoothstep(0.0, 0.42, border);
	pane *= 0.72 + 0.34 * gd;
	pane += vec3(0.10, 0.12, 0.14) * smoothstep(0.30, 0.75, border) * 0.26;
	// Lead came lines plus contour-derived leading.
	float lead = 1.0 - smoothstep(0.035, 0.075, border);
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.78;
	lead = clamp(max(lead, line), 0.0, 1.0);
	vec3 lead_col = vec3(0.045, 0.043, 0.050);
	lead_col += vec3(0.11, 0.11, 0.12) * smoothstep(0.055, 0.030, border) * smoothstep(0.008, 0.030, border) * 0.7;
	vec3 col = mix(pane, lead_col, lead);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Second wave of styles: screens, prints, crafts and materials.

// Distance from point p to segment a-b.
float gdp_seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

// One AM halftone screen cell. Returns 1 inside the dot.
float gdp_halftone_dot(vec2 q, float ang, float cell, float amount, float aa) {
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 r = vec2(q.x * ca + q.y * sa, -q.x * sa + q.y * ca) / max(cell, 1.0);
	vec2 g = fract(r) - 0.5;
	float d = length(g) * 1.41421356;
	float rad = sqrt(clamp(amount, 0.0, 1.0)) * 0.80;
	return 1.0 - smoothstep(rad - aa, rad + aa, d);
}

// Halftone: classic CMYK colour separation with rotated dot screens.
vec3 gdp_halftone(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.1, seed * 2.7);
	float cell = clamp(hatch_scale * 0.80, 6.0, 30.0);
	float aa = 0.10;
	vec3 c = clamp((base - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 ink = (1.0 - c) * 0.82;
	float jitter = 0.85 + 0.30 * rnd;
	float dR = gdp_halftone_dot(q, 0.26, cell, ink.x * jitter, aa);
	float dG = gdp_halftone_dot(q, 0.79, cell, ink.y * jitter, aa);
	float dB = gdp_halftone_dot(q, 1.31, cell, ink.z * jitter, aa);
	vec3 paper = vec3(0.96, 0.95, 0.90) * (0.96 + 0.06 * fbm2(q * 0.05));
	vec3 col = paper;
	col *= mix(vec3(1.0), vec3(0.10, 0.65, 0.85), dR * 0.90);
	col *= mix(vec3(1.0), vec3(0.92, 0.20, 0.55), dG * 0.90);
	col *= mix(vec3(1.0), vec3(1.00, 0.86, 0.15), dB * 0.88);
	// Extra black key dots for punch in the shadows.
	float key = smoothstep(0.55, 0.18, luminance(c));
	float kd = gdp_halftone_dot(q, 0.52, cell, key, aa);
	col = mix(col, col * 0.30, kd * 0.65);
	// Contours.
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.50;
	col *= 1.0 - line * 0.75;
	col *= 0.94 + 0.10 * vnoise(q * 0.9);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// VHS tape: per-line chroma wobble, tracking band, scanlines and dropout.
vec3 gdp_vhs(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 3.3, seed * 1.7);
	float line = floor(q.y);
	float ln = hash21(vec2(line, seed + 1.0));
	float wob = (vnoise(vec2(q.y * 0.35, seed * 2.0)) - 0.5) * (0.16 + 0.20 * rnd);
	float wob2 = (vnoise(vec2(q.y * 0.14 + 8.0, seed)) - 0.5) * (0.10 + 0.16 * rnd);
	vec3 col = base;
	col.r = clamp(col.r + wob * 0.55 + (ln - 0.5) * 0.05, 0.0, 1.0);
	col.g = clamp(col.g + wob2 * 0.30, 0.0, 1.0);
	col.b = clamp(col.b - wob * 0.45 - (ln - 0.5) * 0.05, 0.0, 1.0);
	vec3 hsv = rgb2hsv(col);
	hsv.y = clamp(hsv.y * 1.12 + 0.04, 0.0, 1.0);
	col = hsv2rgb(hsv);
	// Tracking band rolling down the picture.
	float band = fract(q.y * 0.0016 + seed * 0.07);
	float track = smoothstep(0.020, 0.0, abs(band - 0.5)) * 0.9;
	col = mix(col, col * 1.35 + 0.06, track * 0.55);
	col += (hash21(q + seed) - 0.5) * 0.10 * (0.4 + rnd);
	col *= 0.86 + 0.14 * sin(q.y * 3.14159);
	float drop = smoothstep(0.992, 1.0, hash21(vec2(floor(q.y * 0.5), seed * 5.0))) * rnd;
	col = mix(col, vec3(0.85, 0.86, 0.90), drop * 0.5);
	col = mix(col, col * 0.75, smoothstep(0.15, 0.55, edge) * 0.30);
	col = clamp((col - 0.5) * contrast + 0.5, 0.0, 1.0);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Inferno-style heat palette.
vec3 gdp_inferno(float t) {
	t = clamp(t, 0.0, 1.0);
	vec3 c = mix(vec3(0.0, 0.0, 0.02), vec3(0.34, 0.06, 0.43), smoothstep(0.0, 0.25, t));
	c = mix(c, vec3(0.74, 0.21, 0.33), smoothstep(0.25, 0.50, t));
	c = mix(c, vec3(0.98, 0.55, 0.04), smoothstep(0.50, 0.75, t));
	c = mix(c, vec3(0.99, 1.0, 0.64), smoothstep(0.75, 1.0, t));
	return c;
}

// Thermal camera: heat map with sensor noise and hot edges.
vec3 gdp_thermal(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 6.1, seed * 3.3);
	float l = luminance(base);
	float heat = fbm2(q * 0.018 + seed) - 0.5;
	float n = (vnoise(q * 0.45) - 0.5) * (0.10 + 0.12 * rnd);
	l = clamp((l - 0.5) * contrast + 0.5 + heat * 0.22 + n, 0.0, 1.0);
	l = clamp(l + smoothstep(0.2, 0.7, edge) * 0.18, 0.0, 1.0);
	vec3 col = gdp_inferno(l);
	col = mix(vec3(0.02, 0.01, 0.08), col, smoothstep(0.0, 0.15, l));
	// Sensor grid.
	float grid = max(smoothstep(0.47, 0.5, abs(fract(q.x * 0.25) - 0.5)), smoothstep(0.47, 0.5, abs(fract(q.y * 0.25) - 0.5)));
	col *= 1.0 - grid * 0.05;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Night vision: green phosphor, grain and scanlines.
vec3 gdp_nightvision(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 2.3, seed * 7.1);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	l = pow(max(l, 0.0), 0.85);
	vec3 col = vec3(0.06, 0.26, 0.08) * (0.25 + l * 1.25);
	col += vec3(0.02, 0.14, 0.03) * smoothstep(0.25, 0.7, edge) * 0.5;
	col += (vnoise(q * 0.6) - 0.5) * (0.05 + 0.08 * rnd);
	col *= 0.82 + 0.18 * sin(q.y * 3.14159);
	col += vec3(0.25, 0.45, 0.22) * smoothstep(0.75, 1.0, l);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Game Boy LCD: four green shades with ordered dither and a pixel grid.
vec3 gdp_gameboy(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 4.7, seed * 1.3);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec2 gp = floor(q * 0.5);
	float bayer = mod(gp.x + gp.y * 2.0, 4.0) * 0.0625 + mod(gp.x * 2.0 + gp.y, 4.0) * 0.125;
	float t = clamp(l + (bayer - 0.125) * 0.5, 0.0, 1.0);
	vec3 c0 = vec3(0.06, 0.19, 0.06);
	vec3 c1 = vec3(0.19, 0.38, 0.19);
	vec3 c2 = vec3(0.55, 0.67, 0.06);
	vec3 c3 = vec3(0.61, 0.74, 0.06);
	vec3 col = t < 0.30 ? c0 : (t < 0.55 ? c1 : (t < 0.80 ? c2 : c3));
	vec2 gr = abs(fract(q * 0.5) - 0.5);
	float grid = smoothstep(0.45, 0.5, max(gr.x, gr.y));
	col *= 1.0 - grid * 0.18;
	col *= 0.92 + 0.12 * vnoise(q * 0.35);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Sepia: faded old photograph with grain, dust and scratches.
vec3 gdp_sepia(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 3.9, seed * 8.2);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	l = pow(max(l, 0.0), 1.15);
	vec3 col = vec3(1.0, 0.88, 0.68) * l * 1.02 + vec3(0.14, 0.10, 0.06);
	col += (vnoise(q * 0.9) - 0.5) * 0.10 * (0.4 + rnd);
	col += (hash21(q + seed) - 0.5) * 0.05;
	float dust = smoothstep(0.985, 0.999, vnoise(q * 0.7 + 3.0));
	col = mix(col, vec3(0.85, 0.78, 0.62), dust * 0.5);
	float scratch = smoothstep(0.995, 1.0, vnoise(vec2(q.x * 0.9, q.y * 0.02 + seed)));
	col = mix(col, vec3(0.95, 0.90, 0.80), scratch * 0.6);
	col *= 1.0 - smoothstep(0.3, 0.9, edge) * 0.10;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Neon sign: dark city background and glowing tubes.
vec3 gdp_neon(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.3, seed * 2.9);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	float l = luminance(base);
	hsv.y = clamp(0.70 + hsv.y * 0.30, 0.0, 1.0);
	hsv.z = 1.0;
	vec3 tube = hsv2rgb(hsv);
	float glow = smoothstep(0.05, 0.7, 1.0 - l) * 0.55 + smoothstep(0.25, 0.8, edge) * 0.55;
	glow *= 0.8 + 0.3 * rnd;
	vec3 bg = vec3(0.02, 0.012, 0.05) * (0.85 + 0.3 * fbm2(q * 0.02));
	vec3 col = bg + tube * pow(max(glow, 0.0), 1.5) * 1.1;
	col += tube * smoothstep(0.55, 0.95, edge) * 0.8;
	float grid = max(smoothstep(0.48, 0.5, abs(fract(q.x * 0.12) - 0.5)), smoothstep(0.48, 0.5, abs(fract(q.y * 0.12) - 0.5)));
	col += vec3(0.10, 0.04, 0.18) * grid * 0.12;
	col *= 0.85 + 0.15 * sin(q.y * 3.14159);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Pop art: Warhol-style flat poster colors with halftone in the mids.
vec3 gdp_popart(vec3 base, vec2 p, float bands, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 7.7, seed * 4.1);
	float l = luminance(base);
	float h = hash21(vec2(seed, 2.7));
	vec3 cA = hsv2rgb(vec3(fract(h), 0.85, 0.95));
	vec3 cB = hsv2rgb(vec3(fract(h + 0.33), 0.85, 0.95));
	vec3 cC = hsv2rgb(vec3(fract(h + 0.66), 0.85, 0.95));
	vec3 cD = vec3(0.06, 0.05, 0.08);
	float b = max(bands, 2.0);
	float t = soft_band(l, b);
	vec3 col = t < 0.25 ? cA : (t < 0.5 ? cB : (t < 0.75 ? cC : cD));
	float cell = 7.0;
	vec2 g = fract(q / cell) - 0.5;
	float d = length(g) * 1.414;
	float rad = 0.55 + 0.2 * sin(l * 3.14159);
	float dotm = 1.0 - smoothstep(rad - 0.12, rad + 0.12, d);
	col = mix(col, col * 0.55, dotm * smoothstep(0.3, 0.7, t) * 0.35);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Cross-stitch embroidery on aida fabric.
vec3 gdp_crossstitch(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.80, 6.0, 26.0);
	vec2 q = p + vec2(seed * 3.7, seed * 6.1);
	vec2 g = q / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	vec3 fabric = vec3(0.93, 0.91, 0.84) * (0.92 + 0.10 * vnoise(q * 0.4));
	float hole = 1.0 - smoothstep(0.05, 0.10, length(abs(f - 0.5)));
	fabric *= 1.0 - hole * 0.12;
	float d1 = abs(f.x - f.y) * 0.7071;
	float d2 = abs(f.x + f.y - 1.0) * 0.7071;
	float thread_w = 0.09 + 0.02 * hash21(id + seed);
	float m1 = 1.0 - smoothstep(thread_w, thread_w + 0.05, d1);
	float m2 = 1.0 - smoothstep(thread_w, thread_w + 0.05, d2);
	float stitch = clamp(max(m1, m2), 0.0, 1.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.15 + 0.15, 0.0, 1.0);
	hsv.z = clamp(0.35 + hsv.z * 0.65, 0.0, 1.0);
	vec3 thread = hsv2rgb(hsv);
	thread *= 0.78 + 0.30 * max(m1, m2);
	vec3 col = mix(fabric, thread, stitch);
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.6;
	col = mix(col, thread * 0.40, line * stitch);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Knitted wool: rows of V stitches with soft wool shading.
vec3 gdp_knit(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.95, 7.0, 30.0);
	vec2 q = p + vec2(seed * 4.9, seed * 2.3);
	vec2 g = q / vec2(cell, cell * 0.8);
	float row = floor(g.y);
	g.x += mod(row, 2.0) * 0.5;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float d1 = gdp_seg_dist(f, vec2(0.5, 0.28), vec2(0.12, 0.96));
	float d2 = gdp_seg_dist(f, vec2(0.5, 0.28), vec2(0.88, 0.96));
	float stitch = 1.0 - smoothstep(0.07, 0.11, min(d1, d2));
	float shade = 0.68 + 0.36 * smoothstep(0.0, 0.18, min(d1, d2));
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.15 + 0.20, 0.0, 1.0);
	hsv.z = clamp(0.35 + hsv.z * 0.65, 0.0, 1.0);
	vec3 wool = hsv2rgb(hsv) * shade;
	wool *= 0.92 + 0.10 * hash21(id + seed);
	vec3 bg = vec3(0.80, 0.76, 0.68) * (0.9 + 0.12 * vnoise(q * 0.5));
	vec3 col = mix(bg, wool, stitch * 0.98);
	float th = 0.17 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.45;
	col = mix(col, wool * 0.35, line * stitch);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Perler beads on a pegboard.
vec3 gdp_beads(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.68, 6.0, 22.0);
	vec2 q = p + vec2(seed * 6.7, seed * 2.9);
	vec2 g = q / cell;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float d = length(f);
	float bead = 1.0 - smoothstep(0.43, 0.49, d);
	float hole = 1.0 - smoothstep(0.09, 0.14, d);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.1 + 0.05, 0.0, 1.0);
	hsv.z = clamp(0.45 + hsv.z * 0.55 + (hash21(id + seed) - 0.5) * 0.08, 0.08, 1.0);
	vec3 bead_col = hsv2rgb(hsv);
	bead_col *= clamp(0.72 + (-f.x - f.y) * 0.55, 0.4, 1.25);
	bead_col += vec3(0.3) * smoothstep(0.22, 0.30, d) * smoothstep(0.38, 0.30, d) * max(-f.x - f.y, 0.0) * 0.4;
	vec3 bg = vec3(0.16, 0.15, 0.18) * (0.9 + 0.2 * vnoise(q * 0.5));
	vec3 col = mix(bg, bead_col, bead);
	col = mix(col, bg * 0.6, hole);
	float th = 0.17 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.4;
	col = mix(col, bead_col * 0.3, line * bead);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Patchwork quilt: printed fabric patches with running-stitch seams.
vec3 gdp_quilt(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 1.6, 14.0, 56.0);
	vec2 q = p + vec2(seed * 8.3, seed * 3.1);
	vec2 g = q / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h1 = hash21(id + seed * 3.1);
	float h2 = hash21(id * 1.7 + seed * 5.3 + 2.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.x = fract(hsv.x + (h1 - 0.5) * 0.10 * rnd);
	hsv.y = clamp(hsv.y * (0.9 + 0.25 * h2), 0.0, 1.0);
	hsv.z = clamp((hsv.z - 0.5) * contrast + 0.5 + (h2 - 0.5) * 0.10, 0.10, 0.95);
	vec3 fabric = hsv2rgb(hsv);
	float polka = 1.0 - smoothstep(0.10, 0.16, length(fract(f * 5.0) - 0.5));
	float stripe = smoothstep(0.42, 0.5, abs(fract(f.x * 8.0) - 0.5));
	fabric = mix(fabric, fabric * 1.25 + 0.05, polka * step(0.5, h1) * 0.25);
	fabric *= 1.0 - stripe * step(0.5, h2) * 0.12;
	float seam = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float stitch_line = smoothstep(0.045, 0.030, seam);
	float dash = step(0.45, fract((f.x + f.y) * 14.0));
	vec3 thread = vec3(0.95, 0.92, 0.82);
	vec3 col = mix(fabric, vec3(0.16, 0.13, 0.18), smoothstep(0.012, 0.0, seam));
	col = mix(col, thread, stitch_line * dash * 0.7);
	col *= 0.85 + 0.15 * smoothstep(0.0, 0.08, seam);
	float th = 0.17 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.40;
	col = mix(col, fabric * 0.35, line);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// ASCII terminal: procedural glyphs chosen by tone.
vec3 gdp_ascii(vec3 base, vec2 p, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.60, 5.0, 18.0);
	vec2 q = p + vec2(seed * 2.1, seed * 5.7);
	vec2 g = q / vec2(cell * 0.62, cell);
	vec2 f = fract(g);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	int gi = int(clamp(l * 6.0, 0.0, 5.0));
	float d = length(f - 0.5);
	float mark = 0.0;
	if (gi == 0) {
		mark = 1.0 - smoothstep(0.06, 0.12, d);
	} else if (gi == 1) {
		mark = max(1.0 - smoothstep(0.05, 0.10, length(f - vec2(0.5, 0.32))), 1.0 - smoothstep(0.05, 0.10, length(f - vec2(0.5, 0.68))));
	} else if (gi == 2) {
		mark = max(1.0 - smoothstep(0.05, 0.09, abs(f.x - 0.5)), 1.0 - smoothstep(0.05, 0.09, abs(f.y - 0.5)));
	} else if (gi == 3) {
		mark = max(1.0 - smoothstep(0.04, 0.08, abs(f.x - f.y)), 1.0 - smoothstep(0.04, 0.08, abs(f.x + f.y - 1.0)));
	} else if (gi == 4) {
		mark = max(max(1.0 - smoothstep(0.04, 0.08, abs(f.x - 0.33)), 1.0 - smoothstep(0.04, 0.08, abs(f.x - 0.66))), max(1.0 - smoothstep(0.04, 0.08, abs(f.y - 0.33)), 1.0 - smoothstep(0.04, 0.08, abs(f.y - 0.66))));
	} else {
		mark = 1.0 - smoothstep(0.28, 0.38, d);
	}
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.x = mix(0.33, hsv.x, 0.25);
	hsv.y = 0.85;
	hsv.z = 1.0;
	vec3 glyph = hsv2rgb(hsv);
	vec3 bg = vec3(0.015, 0.03, 0.02) * (1.0 + 0.4 * vnoise(q * 0.3));
	vec3 col = mix(bg, glyph, mark * 0.92);
	vec2 gf = abs(f - 0.5);
	float grid = smoothstep(0.48, 0.5, max(gf.x, gf.y));
	col += glyph * grid * 0.05;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Jigsaw puzzle: wavy piece edges, bevels and per-piece shade jitter.
vec3 gdp_jigsaw(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 1.90, 16.0, 64.0);
	vec2 q = p + vec2(seed * 4.3, seed * 7.9);
	vec2 g = q / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	vec2 w = vec2(sin(f.y * 6.2831853 + id.y * 2.1), sin(f.x * 6.2831853 + id.x * 3.7)) * (0.06 + 0.05 * rnd);
	vec2 fw = f + w;
	float border = min(min(fw.x, 1.0 - fw.x), min(fw.y, 1.0 - fw.y));
	float seam = smoothstep(0.045, 0.014, border);
	float bevel = smoothstep(0.100, 0.014, border);
	float h = hash21(id + seed * 2.3);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.z = clamp((hsv.z - 0.5) * contrast + 0.5 + (h - 0.5) * 0.10, 0.06, 1.0);
	vec3 piece = hsv2rgb(hsv);
	piece *= 0.86 + 0.24 * smoothstep(0.0, 0.12, border);
	vec3 col = mix(piece, vec3(0.10, 0.09, 0.12), seam);
	col += vec3(0.14) * bevel * (1.0 - seam) * 0.45;
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.35;
	col = mix(col, piece * 0.4, line);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Toy bricks: 2x1 plastic bricks with studs and seams.
vec3 gdp_lego(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.85, 8.0, 30.0);
	vec2 q = p + vec2(seed * 3.1, seed * 6.7);
	vec2 g = vec2(q.x / (cell * 2.0), q.y / cell);
	g.x += mod(floor(g.y), 2.0) * 0.5;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float seam = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float face = smoothstep(0.0, 0.03, seam);
	float sd = length((f - vec2(0.5, 0.48)) * vec2(1.0, 1.0));
	float stud = 1.0 - smoothstep(0.22, 0.28, sd);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(0.75 + hsv.y * 0.25, 0.0, 1.0);
	hsv.z = clamp(0.55 + hsv.z * 0.35, 0.0, 1.0);
	vec3 plastic = hsv2rgb(hsv);
	float lit = clamp((-f.x - f.y + 1.0) * 0.5 + 0.5, 0.0, 1.0);
	plastic *= 0.82 + 0.28 * lit;
	plastic += vec3(0.25) * smoothstep(0.30, 0.24, sd) * smoothstep(0.10, 0.22, sd) * 0.5;
	vec3 col = mix(vec3(0.10, 0.09, 0.12), plastic, face);
	col = mix(col, plastic * 1.05, stud * face * 0.25);
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.35;
	col = mix(col, plastic * 0.35, line);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Military camouflage: layered organic blobs.
vec3 gdp_camo(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 6.1, seed * 1.9);
	float n1 = fbm2(q * (0.020 + 0.006 * rnd) + seed);
	float n2 = fbm2(q * 0.050 + seed * 2.0 + 7.0);
	float m = n1 * 0.65 + n2 * 0.35;
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	vec3 c1 = vec3(0.20, 0.23, 0.13);
	vec3 c2 = vec3(0.31, 0.35, 0.18);
	vec3 c3 = vec3(0.44, 0.38, 0.24);
	vec3 c4 = vec3(0.10, 0.10, 0.08);
	vec3 col = mix(c1, c2, smoothstep(0.34, 0.44, m));
	col = mix(col, c3, smoothstep(0.48, 0.56, m));
	col = mix(col, c4, smoothstep(0.60, 0.68, m));
	col = mix(col, hsv2rgb(vec3(hsv.x, 0.25, 0.30)), 0.18);
	col *= 0.92 + 0.12 * vnoise(q * 0.8);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Tie-dye: rainbow swirl with white resist streaks on fabric.
vec3 gdp_tiedye(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 c = vec2(260.0 + seed * 37.0, 220.0 + seed * 13.0);
	vec2 d = p - c;
	float r = length(d);
	float a = atan(d.y, d.x);
	float swirl = r * 0.045 + a * 1.35 + fbm2(d * 0.015 + seed) * 3.2;
	vec3 huebase = rgb2hsv(clamp(base, 0.0, 1.0));
	float h = fract(swirl * 0.16 + huebase.x + seed * 0.05);
	vec3 col = hsv2rgb(vec3(h, clamp(0.55 + 0.30 * rnd, 0.0, 0.95), 0.92));
	float streak = smoothstep(0.32, 0.0, abs(fract(swirl * 0.5) - 0.5));
	col = mix(col, vec3(0.97, 0.95, 0.90), streak * 0.35);
	col *= 0.90 + 0.14 * vnoise(p * vec2(0.45, 0.25));
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Holographic foil: iridescent metallic bands and sparkle.
vec3 gdp_holographic(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 4.7, seed * 2.3);
	float v = fbm2(q * 0.020 + seed) * 1.3 + q.x * 0.0011 + q.y * 0.0017;
	float hue = fract(v + seed * 0.03);
	float shiny = 0.5 + 0.5 * sin(v * 26.0);
	vec3 foil = hsv2rgb(vec3(hue, 0.55 + 0.25 * rnd, 0.65 + 0.35 * shiny));
	foil += vec3(0.18) * pow(shiny, 5.0);
	vec3 col = mix(foil, base, 0.22);
	float sp = smoothstep(0.985, 1.0, hash21(floor(q * 0.8) + seed));
	col += sp * 0.6;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Marble: soft stone with warped veins and fine cracks.
vec3 gdp_marble(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 3.3, seed * 8.1);
	float t = fbm2(q * 0.010 + seed);
	float vein = abs(sin(q.x * 0.018 + q.y * 0.012 + t * 8.0));
	vein = pow(1.0 - vein, 3.0);
	float fine = abs(sin(q.x * 0.06 - q.y * 0.04 + fbm2(q * 0.04) * 5.0));
	fine = pow(1.0 - fine, 12.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	vec3 stone = hsv2rgb(vec3(hsv.x, hsv.y * 0.18, 0.95));
	vec3 col = stone;
	col = mix(col, vec3(0.26, 0.24, 0.26), pow(vein, 0.7) * 0.85);
	col = mix(col, vec3(0.15, 0.14, 0.16), fine * 0.55);
	col = mix(col, vec3(0.55, 0.47, 0.34), smoothstep(0.4, 0.9, fbm2(q * 0.008 + 3.0)) * 0.25);
	col *= 0.86 + 0.22 * fbm2(q * 0.02 + 9.0);
	col *= 0.94 + 0.10 * vnoise(q * 0.5);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Wood grain: warped growth rings, fibers and knots.
vec3 gdp_woodgrain(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.1, seed * 2.7);
	float warp = fbm2(q * vec2(0.006, 0.020) + seed);
	float rings = sin((q.y * 0.06 + warp * 14.0) + fbm2(q * 0.03) * 3.0);
	float grain = 0.5 + 0.5 * rings;
	float fiber = vnoise(vec2(q.x * 0.45, q.y * 0.03) + seed);
	float knot = fbm2(q * 0.012 + 4.0);
	vec3 wood_light = vec3(0.72, 0.52, 0.30);
	vec3 wood_dark = vec3(0.36, 0.22, 0.11);
	vec3 col = mix(wood_dark, wood_light, smoothstep(0.2, 0.8, grain * 0.6 + fiber * 0.4));
	float kn = smoothstep(0.62, 0.80, knot);
	col = mix(col, wood_dark * 0.8, kn * 0.6);
	col = mix(col, base, 0.18);
	col *= 0.90 + 0.14 * vnoise(q * 0.6);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Rusted metal: brushed steel eaten by orange corrosion.
vec3 gdp_rust(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 2.9, seed * 6.1);
	float metal_l = luminance(base);
	vec3 metal = mix(vec3(0.42, 0.43, 0.46), vec3(0.72, 0.73, 0.76), metal_l);
	metal *= 0.92 + 0.12 * vnoise(vec2(q.x * 0.06, q.y * 0.7));
	float patch = fbm2(q * 0.020 + seed) + (vnoise(q * 0.15) - 0.5) * 0.22;
	float rust = smoothstep(0.46, 0.60, patch);
	vec3 rust_col = mix(vec3(0.45, 0.18, 0.06), vec3(0.80, 0.42, 0.14), vnoise(q * 0.10 + 3.0));
	rust_col *= 0.75 + 0.4 * fbm2(q * 0.09 + 7.0);
	float pits = smoothstep(0.72, 0.80, vnoise(q * 0.65));
	rust_col *= 1.0 - pits * 0.35;
	vec3 col = mix(metal, rust_col, rust);
	col *= 0.85 + 0.2 * fbm2(q * 0.03 + 1.0);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Photocopy: gritty high-contrast toner on copy paper.
vec3 gdp_photocopy(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 4.1, seed * 7.3);
	float l = luminance(base);
	l = clamp((l - 0.5) * (contrast * 1.4) + 0.5, 0.0, 1.0);
	float grain = vnoise(q * 0.9);
	float toner = smoothstep(0.35, 0.60, (1.0 - l) + (grain - 0.5) * (0.35 + 0.3 * rnd));
	float speck = smoothstep(0.90, 0.99, vnoise(q * 0.6 + 3.0)) * 0.5;
	toner = clamp(toner + speck, 0.0, 1.0);
	float streak = smoothstep(0.55, 0.0, abs(fract(q.x * 0.002 + seed) - 0.5)) * 0.10;
	vec3 paper = vec3(0.95, 0.95, 0.92) * (0.97 + 0.05 * vnoise(q * 0.5));
	vec3 ink = vec3(0.06, 0.06, 0.07) * (0.8 + 0.3 * grain);
	vec3 col = mix(paper, ink, toner);
	col = mix(col, vec3(0.35), streak * (1.0 - toner));
	col *= 0.96 + 0.06 * sin(q.y * 0.03 + seed);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Dot matrix printer: ink dots on tractor-feed paper.
vec3 gdp_dotmatrix(vec3 base, vec2 p, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 0.42, 4.0, 12.0);
	vec2 q = p + vec2(seed * 3.7, seed * 6.3);
	vec2 g = q / cell;
	vec2 f = fract(g) - 0.5;
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	float rad = 0.13 + (1.0 - l) * 0.38;
	float dotm = 1.0 - smoothstep(rad - 0.08, rad + 0.05, length(f));
	vec3 paper = vec3(0.94, 0.93, 0.88) * (0.96 + 0.06 * fbm2(q * 0.05));
	float stripe = step(0.97, fract(q.x * 0.02 + 0.5)) * 0.2;
	paper *= 1.0 - stripe;
	vec3 ink = vec3(0.07, 0.06, 0.09);
	vec3 col = mix(paper, ink, dotm);
	col = mix(col, paper * 0.9, smoothstep(0.06, 0.0, abs(length(f) - rad - 0.10)) * 0.15);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Etching / engraving: curved burin lines cross-hatched in the shadows.
vec3 gdp_etching(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.9, seed * 1.7);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	float dark = 1.0 - l;
	float k = max(hatch_scale, 6.0) / 16.0;
	vec2 s = q / k;
	float warp = fbm2(s * 0.03 + seed) * 5.0;
	float lines1 = abs(sin((s.x * 0.65 + s.y * 0.35 + warp) * 1.6));
	float lines2 = abs(sin((s.x * -0.35 + s.y * 0.65 + warp * 1.3 + 2.0) * 1.6));
	float hatch = smoothstep(0.35, 0.75, lines1) * smoothstep(0.20, 0.65, dark);
	hatch = max(hatch, smoothstep(0.35, 0.75, lines2) * smoothstep(0.55, 0.90, dark));
	float ink = clamp(hatch * 0.9 + smoothstep(0.55, 0.95, dark) * 0.35, 0.0, 1.0);
	float th = 0.15 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.95;
	ink = clamp(max(ink, line), 0.0, 1.0);
	vec3 paper = vec3(0.94, 0.92, 0.86) * (0.95 + 0.08 * fbm2(q * 0.05));
	vec3 ink_col = vec3(0.09, 0.08, 0.09);
	vec3 col = mix(paper, ink_col, ink);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Claymation: matte plasticine with fingerprints and soft rim light.
vec3 gdp_clay(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 4.3, seed * 8.7);
	vec3 c = clamp((base - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 hsv = rgb2hsv(c);
	hsv.y = clamp(hsv.y * 1.05, 0.0, 1.0);
	hsv.z = clamp(0.30 + hsv.z * 0.62, 0.0, 0.95);
	c = hsv2rgb(hsv);
	vec2 fc = q - vec2(180.0 + seed * 20.0, 150.0 + seed * 7.0);
	float fr = length(fc);
	float fa = atan(fc.y, fc.x);
	float print = abs(sin(fr * 0.10 + fa * 2.0 + fbm2(q * 0.02) * 3.0));
	print = smoothstep(0.82, 0.98, print);
	c *= 1.0 - print * 0.16 * (0.5 + rnd);
	c = mix(c, floor(c * 6.0 + 0.5) / 6.0, 0.45);
	c *= 0.86 + 0.20 * fbm2(q * 0.06 + 3.0);
	c *= 1.0 - smoothstep(0.15, 0.65, edge) * 0.22;
	c += vec3(0.10, 0.08, 0.05) * smoothstep(0.45, 0.85, edge) * 0.45;
	if (mono > 0.5) c = vec3(luminance(c));
	return clamp(c, 0.0, 1.0);
}

// Felt: fuzzy wool fibers and lint.
vec3 gdp_felt(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 6.7, seed * 3.9);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.05 + 0.04, 0.0, 1.0);
	hsv.z = clamp((hsv.z - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 wool = hsv2rgb(hsv);
	float f1 = vnoise(vec2(q.x * 0.90, q.y * 0.16) + seed);
	float f2 = vnoise(vec2(q.x * 0.16 + 5.0, q.y * 0.90 + seed));
	float fuzz = f1 * 0.5 + f2 * 0.5;
	wool *= 0.74 + 0.44 * fuzz;
	wool = mix(wool, wool * 0.75 + vec3(0.06), smoothstep(0.55, 0.85, fuzz) * 0.4);
	float lint = smoothstep(0.94, 1.0, vnoise(q * 0.9 + 3.0));
	wool = mix(wool, vec3(0.95, 0.93, 0.88), lint * 0.35);
	wool *= 1.0 - smoothstep(0.2, 0.8, edge) * 0.10;
	if (mono > 0.5) wool = vec3(luminance(wool));
	return clamp(wool, 0.0, 1.0);
}

// Paper cutout: stacked torn-paper layers.
vec3 gdp_papercut(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.3, seed * 2.1);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	float torn = (vnoise(q * 0.15 + seed) - 0.5) * 0.10;
	float t = l + torn;
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	float layer = t > 0.70 ? 3.0 : (t > 0.45 ? 2.0 : (t > 0.22 ? 1.0 : 0.0));
	vec3 c0 = hsv2rgb(vec3(hsv.x, hsv.y * 0.7, 0.16));
	vec3 c1 = hsv2rgb(vec3(hsv.x, hsv.y * 0.6, 0.32));
	vec3 c2 = hsv2rgb(vec3(hsv.x, hsv.y * 0.5, 0.55));
	vec3 c3 = hsv2rgb(vec3(hsv.x, hsv.y * 0.35, 0.85));
	vec3 col = layer < 0.5 ? c0 : (layer < 1.5 ? c1 : (layer < 2.5 ? c2 : c3));
	col *= 0.92 + 0.10 * fbm2(q * 0.08);
	float cut = smoothstep(0.40, 0.46, abs(fract(t * 8.0) - 0.5));
	col *= 1.0 - cut * 0.06;
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.5;
	col = mix(col, col * 0.45, line);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Low poly: flat triangular facets with per-facet shade and edges.
vec3 gdp_lowpoly(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 2.20, 18.0, 72.0);
	vec2 q = p + vec2(seed * 3.3, seed * 7.7);
	vec2 g = q / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	bool upper = f.x + f.y > 1.0;
	vec2 tri = upper ? vec2(1.0 - f.x, 1.0 - f.y) : f;
	vec2 tid = id + (upper ? vec2(3.1, 7.7) : vec2(0.0));
	float h = hash21(tid + seed * 2.1);
	float h2 = hash21(tid * 1.7 + seed + 4.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.z = clamp((hsv.z - 0.5) * contrast + 0.5 + (h - 0.5) * 0.30, 0.05, 1.0);
	hsv.x = fract(hsv.x + (h2 - 0.5) * 0.04 * rnd);
	vec3 facet = hsv2rgb(hsv);
	facet *= 0.78 + 0.40 * h;
	float e = min(min(tri.x, 1.0 - tri.x), min(tri.y, 1.0 - tri.y));
	float border = smoothstep(0.03, 0.008, min(e, abs(tri.x - tri.y) * 0.7071));
	vec3 col = mix(facet, facet * 0.55, border * 0.7);
	float th = 0.16 + clamp(edge_threshold, 0.0, 1.0) * 0.44;
	float line = smoothstep(th, th + 0.1, edge) * clamp(outline, 0.0, 1.8) * 0.4;
	col = mix(col, facet * 0.35, line);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// De Stijl: Mondrian rectangles with thick black lines.
vec3 gdp_mondrian(vec3 base, vec2 p, float hatch_scale, float rnd, float seed, float mono) {
	float cell = clamp(hatch_scale * 2.2, 20.0, 72.0);
	vec2 q = p + vec2(seed * 7.1, seed * 3.7);
	vec2 g = q / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h = hash21(id + seed * 3.3);
	float divx = step(0.55, fract(h * 5.3)) * step(0.5, f.x);
	float divy = step(0.55, fract(h * 9.1)) * step(0.5, f.y);
	vec2 sid = id + vec2(divx, divy * 2.0) * 3.0;
	float s = hash21(sid + seed * 1.7);
	vec3 col = vec3(0.95, 0.94, 0.90);
	if (s > 0.78) col = vec3(0.78, 0.12, 0.10);
	else if (s > 0.62) col = vec3(0.98, 0.80, 0.10);
	else if (s > 0.48) col = vec3(0.10, 0.20, 0.55);
	else if (s > 0.34) col = vec3(0.07, 0.07, 0.08);
	float bw = 0.035;
	float border = max(smoothstep(0.5 - bw, 0.5 - bw * 0.4, abs(f.x - 0.5)), smoothstep(0.5 - bw, 0.5 - bw * 0.4, abs(f.y - 0.5)));
	col = mix(col, vec3(0.05, 0.05, 0.06), border);
	col *= 0.95 + 0.06 * vnoise(q * 0.4);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Die-cut sticker: vivid color, white border and gloss.
vec3 gdp_sticker(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 5.7, seed * 2.3);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.25 + 0.08, 0.0, 1.0);
	hsv.z = clamp((hsv.z - 0.5) * contrast + 0.52, 0.0, 1.0);
	vec3 col = hsv2rgb(hsv);
	float border = smoothstep(0.14, 0.30, edge) * (1.0 - smoothstep(0.60, 0.90, edge));
	col = mix(col, vec3(0.99, 0.98, 0.95), border * 0.95);
	col = mix(col, col * 0.45, smoothstep(0.60, 0.95, edge) * 0.35);
	vec2 gl = fract(q / 90.0) - 0.5;
	float gloss = smoothstep(0.5, 0.0, abs(gl.x + gl.y)) * 0.10;
	col += gloss;
	col *= 1.0 - smoothstep(0.5, 0.9, edge) * 0.10;
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Spray paint: graffiti overspray, speckle and drips on a wall.
vec3 gdp_spray(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 4.1, seed * 7.3);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.2 + 0.05, 0.0, 1.0);
	hsv.z = clamp((hsv.z - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 col = hsv2rgb(hsv);
	float sp = vnoise(q * 1.15 + seed);
	col = mix(col, col * 0.40, smoothstep(0.52, 0.78, sp) * 0.5);
	float dots = smoothstep(0.72, 0.95, hash21(floor(q * 1.6) + seed));
	col = mix(col, col * 1.3 + 0.06, dots * 0.45);
	float mist = smoothstep(0.45, 0.0, abs(vnoise(q * 0.35 + 9.0) - 0.5));
	col += vec3(0.05) * mist;
	col = mix(col, vec3(0.08), smoothstep(0.86, 0.96, sp) * 0.30);
	float drip = smoothstep(0.75, 0.95, vnoise(vec2(q.x * 0.10, q.y * 0.008 + seed)));
	col = mix(col, col * 0.6, drip * 0.35);
	col *= 0.90 + 0.14 * vnoise(q * 0.25);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Datamosh glitch: blocky band corruption, channel swaps and noise squares.
vec3 gdp_glitch(vec3 base, float edge, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 3.1, seed * 6.7);
	float block_h = 8.0 + floor(hash21(vec2(seed, 1.0)) * 24.0);
	float block_y = floor(q.y / block_h);
	float r = hash21(vec2(block_y, seed + 2.0));
	vec3 col = base;
	if (r > 0.82) {
		col = 1.0 - col;
	} else if (r > 0.66) {
		col = col.gbr;
	} else if (r > 0.52) {
		vec3 hsv = rgb2hsv(col);
		hsv.x = fract(hsv.x + 0.5);
		col = hsv2rgb(hsv);
	}
	float off = (hash21(vec2(block_y * 1.7, seed)) - 0.5) * 0.25 * rnd;
	col.r = clamp(col.r + off, 0.0, 1.0);
	col.b = clamp(col.b - off, 0.0, 1.0);
	vec2 blk = floor(q / 16.0);
	float n = hash21(blk + seed);
	if (n > 0.93) col = mix(col, vec3(0.9, 0.1, 0.55), 0.5);
	else if (n > 0.88) col = mix(col, vec3(0.1, 0.9, 0.9), 0.4);
	col += (hash21(q) - 0.5) * 0.08;
	col *= 0.92 + 0.10 * sin(q.y * 0.5);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Punch card: manila card with data holes punched from the picture.
vec3 gdp_punchcard(vec3 base, vec2 p, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 2.7, seed * 5.1);
	float cell_w = 7.0;
	float cell_h = 11.0;
	vec2 g = vec2(q.x / cell_w, q.y / cell_h);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float l = luminance(base);
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	float hole = step(l, 0.48 + (hash21(id + seed) - 0.5) * 0.10);
	vec2 hf = abs(f - 0.5);
	float hr = length(hf * vec2(1.0, 0.8));
	float hole_mask = (1.0 - smoothstep(0.24, 0.32, hr)) * hole;
	hole_mask *= 0.82 + 0.18 * smoothstep(0.08, 0.24, hr);
	vec3 card = vec3(0.93, 0.86, 0.66) * (0.94 + 0.10 * vnoise(q * 0.4));
	float print_row = step(0.85, fract(g.y * 0.5)) * step(0.5, fract(g.x * 0.25)) * 0.06;
	card -= print_row;
	vec3 hole_col = vec3(0.05, 0.035, 0.02);
	vec3 col = mix(card, hole_col, hole_mask);
	float border = step(0.965, fract(q.x / 480.0)) + step(0.965, fract(q.y / 270.0));
	col = mix(col, vec3(0.35, 0.28, 0.20), clamp(border, 0.0, 1.0) * 0.4);
	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}


// Cardboard: kraft liner with corrugated flutes showing through, a torn
// corner exposing the inner flutes, packing tape, fold creases, scuffs, pulp
// flecks and worn/frayed contour edges. `vp` is the nominal viewport size in
// the same space as `p`, so large features scale with the screen.
// Cardboard cutout helper: classifies a pixel as a separate foreground piece
// (bright or strongly coloured/inked) versus the dark backing board.
float gdp_cut_mask(vec3 c) {
	vec3 hsv = rgb2hsv(c);
	float m = smoothstep(0.45, 0.80, hsv.z);
	m = max(m, smoothstep(0.14, 0.46, hsv.z) * smoothstep(0.32, 0.68, hsv.y));
	m = max(m, smoothstep(0.45, 0.90, hsv.y) * smoothstep(0.05, 0.22, hsv.z) * 0.85);
	return smoothstep(0.32, 0.60, m);
}

float cardb_rainbow_coord(vec2 p, vec2 vps, vec2 q, float seed) {
	return p.x / max(vps.x, 1.0) + p.y / max(vps.y, 1.0) * 0.35 + vnoise(q * 0.003) * 0.18 + seed * 0.13;
}

struct CardboardPalette {
	vec3 base;
	vec3 piece;
	vec3 tape;
	vec3 ink_tint;
	vec3 single_ink;
	vec3 stamp;
	vec3 label;
	float rainbow;
	float pastel;
};

CardboardPalette gdp_cardboard_palette(int id, vec3 base, vec3 piece, vec3 tape, vec3 ink_tint, vec3 single_ink, vec3 stamp, vec3 label) {
	CardboardPalette pal;
	pal.base = base;
	pal.piece = piece;
	pal.tape = tape;
	pal.ink_tint = ink_tint;
	pal.single_ink = single_ink;
	pal.stamp = stamp;
	pal.label = label;
	pal.rainbow = 0.0;
	pal.pastel = 0.0;
	if (id == 1) { // Kraft Classic
		pal.base = vec3(0.795, 0.625, 0.405); pal.piece = vec3(0.90, 0.77, 0.55);
		pal.tape = vec3(0.98, 0.94, 0.78); pal.ink_tint = vec3(1.0, 1.0, 1.0);
		pal.single_ink = vec3(0.16, 0.09, 0.055); pal.stamp = vec3(0.20, 0.12, 0.08); pal.label = vec3(0.96, 0.93, 0.84);
	} else if (id == 2) { // Dark Kraft
		pal.base = vec3(0.50, 0.36, 0.22); pal.piece = vec3(0.68, 0.52, 0.34);
		pal.tape = vec3(0.94, 0.87, 0.68); pal.ink_tint = vec3(1.02, 0.98, 0.90);
		pal.single_ink = vec3(0.10, 0.06, 0.035); pal.stamp = vec3(0.13, 0.08, 0.05); pal.label = vec3(0.94, 0.90, 0.80);
	} else if (id == 3) { // White / Ivory
		pal.base = vec3(0.89, 0.87, 0.81); pal.piece = vec3(0.97, 0.96, 0.91);
		pal.tape = vec3(0.99, 0.97, 0.88); pal.ink_tint = vec3(0.98, 0.98, 1.0);
		pal.single_ink = vec3(0.12, 0.13, 0.16); pal.stamp = vec3(0.16, 0.17, 0.20); pal.label = vec3(0.99, 0.97, 0.92);
	} else if (id == 4) { // Charcoal
		pal.base = vec3(0.21, 0.20, 0.19); pal.piece = vec3(0.36, 0.34, 0.31);
		pal.tape = vec3(0.78, 0.76, 0.70); pal.ink_tint = vec3(1.05, 1.05, 1.05);
		pal.single_ink = vec3(0.94, 0.92, 0.85); pal.stamp = vec3(0.92, 0.89, 0.80); pal.label = vec3(0.90, 0.88, 0.82);
	} else if (id == 5) { // Fire Red
		pal.base = vec3(0.74, 0.22, 0.17); pal.piece = vec3(0.88, 0.38, 0.30);
		pal.tape = vec3(0.98, 0.92, 0.78); pal.ink_tint = vec3(1.04, 0.96, 0.92);
		pal.single_ink = vec3(0.16, 0.035, 0.03); pal.stamp = vec3(0.22, 0.05, 0.04); pal.label = vec3(0.97, 0.93, 0.84);
	} else if (id == 6) { // Cobalt Blue
		pal.base = vec3(0.19, 0.37, 0.64); pal.piece = vec3(0.34, 0.55, 0.82);
		pal.tape = vec3(0.95, 0.94, 0.85); pal.ink_tint = vec3(0.97, 1.02, 1.06);
		pal.single_ink = vec3(0.035, 0.07, 0.17); pal.stamp = vec3(0.045, 0.09, 0.20); pal.label = vec3(0.94, 0.94, 0.88);
	} else if (id == 7) { // Forest Green
		pal.base = vec3(0.23, 0.45, 0.27); pal.piece = vec3(0.38, 0.62, 0.40);
		pal.tape = vec3(0.95, 0.93, 0.80); pal.ink_tint = vec3(0.98, 1.04, 0.96);
		pal.single_ink = vec3(0.035, 0.12, 0.05); pal.stamp = vec3(0.05, 0.15, 0.06); pal.label = vec3(0.94, 0.94, 0.86);
	} else if (id == 8) { // Sunflower Yellow
		pal.base = vec3(0.89, 0.70, 0.24); pal.piece = vec3(0.97, 0.84, 0.44);
		pal.tape = vec3(0.99, 0.96, 0.82); pal.ink_tint = vec3(1.02, 1.0, 0.94);
		pal.single_ink = vec3(0.17, 0.10, 0.02); pal.stamp = vec3(0.20, 0.12, 0.03); pal.label = vec3(0.98, 0.96, 0.88);
	} else if (id == 9) { // Tangerine Orange
		pal.base = vec3(0.89, 0.48, 0.19); pal.piece = vec3(0.97, 0.65, 0.34);
		pal.tape = vec3(0.99, 0.95, 0.82); pal.ink_tint = vec3(1.04, 0.98, 0.92);
		pal.single_ink = vec3(0.19, 0.055, 0.015); pal.stamp = vec3(0.22, 0.07, 0.02); pal.label = vec3(0.98, 0.95, 0.86);
	} else if (id == 10) { // Grape Purple
		pal.base = vec3(0.43, 0.27, 0.62); pal.piece = vec3(0.61, 0.44, 0.80);
		pal.tape = vec3(0.96, 0.93, 0.83); pal.ink_tint = vec3(1.02, 0.96, 1.07);
		pal.single_ink = vec3(0.10, 0.035, 0.17); pal.stamp = vec3(0.13, 0.05, 0.21); pal.label = vec3(0.94, 0.93, 0.88);
	} else if (id == 11) { // Bubblegum Pink
		pal.base = vec3(0.88, 0.52, 0.62); pal.piece = vec3(0.96, 0.69, 0.77);
		pal.tape = vec3(0.99, 0.95, 0.88); pal.ink_tint = vec3(1.04, 0.96, 1.0);
		pal.single_ink = vec3(0.22, 0.04, 0.10); pal.stamp = vec3(0.25, 0.05, 0.12); pal.label = vec3(0.99, 0.95, 0.93);
	} else if (id == 12) { // Ocean Teal
		pal.base = vec3(0.16, 0.53, 0.53); pal.piece = vec3(0.33, 0.70, 0.69);
		pal.tape = vec3(0.95, 0.95, 0.85); pal.ink_tint = vec3(0.97, 1.04, 1.04);
		pal.single_ink = vec3(0.02, 0.13, 0.14); pal.stamp = vec3(0.03, 0.16, 0.17); pal.label = vec3(0.93, 0.95, 0.90);
	} else if (id == 13) { // Recycled Grey
		pal.base = vec3(0.61, 0.60, 0.56); pal.piece = vec3(0.78, 0.77, 0.72);
		pal.tape = vec3(0.94, 0.93, 0.86); pal.ink_tint = vec3(1.0, 1.0, 0.97);
		pal.single_ink = vec3(0.08, 0.08, 0.075); pal.stamp = vec3(0.10, 0.10, 0.095); pal.label = vec3(0.95, 0.94, 0.89);
	} else if (id == 14) { // Vintage Sepia
		pal.base = vec3(0.68, 0.54, 0.36); pal.piece = vec3(0.85, 0.73, 0.53);
		pal.tape = vec3(0.95, 0.89, 0.72); pal.ink_tint = vec3(1.04, 0.98, 0.86);
		pal.single_ink = vec3(0.13, 0.07, 0.035); pal.stamp = vec3(0.16, 0.09, 0.05); pal.label = vec3(0.95, 0.91, 0.80);
	} else if (id == 15) { // Midnight Navy
		pal.base = vec3(0.14, 0.19, 0.34); pal.piece = vec3(0.27, 0.35, 0.55);
		pal.tape = vec3(0.86, 0.86, 0.78); pal.ink_tint = vec3(1.04, 1.04, 1.10);
		pal.single_ink = vec3(0.92, 0.90, 0.82); pal.stamp = vec3(0.88, 0.86, 0.78); pal.label = vec3(0.90, 0.89, 0.84);
	} else if (id == 16) { // Rainbow Board
		pal.base = vec3(0.795, 0.625, 0.405); pal.piece = vec3(0.90, 0.77, 0.55);
		pal.tape = vec3(0.98, 0.94, 0.78); pal.ink_tint = vec3(1.0, 1.0, 1.0);
		pal.single_ink = vec3(0.14, 0.08, 0.05); pal.stamp = vec3(0.20, 0.12, 0.08); pal.label = vec3(0.96, 0.93, 0.84);
		pal.rainbow = 1.0;
	} else if (id == 17) { // Pastel Rainbow
		pal.base = vec3(0.82, 0.74, 0.64); pal.piece = vec3(0.94, 0.88, 0.80);
		pal.tape = vec3(0.99, 0.96, 0.88); pal.ink_tint = vec3(1.02, 1.0, 1.02);
		pal.single_ink = vec3(0.20, 0.14, 0.22); pal.stamp = vec3(0.23, 0.16, 0.25); pal.label = vec3(0.98, 0.96, 0.92);
		pal.rainbow = 0.8; pal.pastel = 1.0;
	}
	return pal;
}

vec3 gdp_cardboard(vec3 base, float edge, vec2 p, vec2 vp, float outline, float edge_threshold, float hatch_scale, float contrast, float rnd, float seed, float mono, vec4 cut) {
	// Bounded seed-shifted coordinates so noise stays precise for any seed.
	vec2 q = p + vec2(fract(seed * 0.131) * 97.0, fract(seed * 0.217) * 89.0);
	vec2 vps = max(vp, vec2(1.0));
	float minv = min(vps.x, vps.y);

	// Foreground cutout layer: x = piece mask, y = cast shadow on backing
	// board, z = lit top-left cut edge, w = shaded bottom-right cut edge.
	float ca = clamp(cardboard_cutout, 0.0, 1.5);
	float cut_boost = min(ca, 1.7);
	float cmask = clamp(cut.x * min(ca, 1.0), 0.0, 1.0);
	float shadow = clamp(cut.y, 0.0, 1.0) * min(ca, 1.5) * clamp(cardboard_shadow, 0.0, 1.5);
	float ehi = clamp(cut.z, 0.0, 1.0) * cut_boost;
	float elo = clamp(cut.w, 0.0, 1.0) * cut_boost;
	float bmask = 1.0 - cmask * 0.96;

	// Cardboard option values.
	float cb_flutes = max(cardboard_flutes, 0.0);
	float cb_fscale = clamp(cardboard_flute_scale, 0.2, 4.0);
	float cb_creases = clamp(cardboard_creases, 0.0, 1.5);
	float cb_tape = clamp(cardboard_tape, 0.0, 1.5);
	float cb_tear = clamp(cardboard_tear, 0.0, 1.5);
	float cb_wear = clamp(cardboard_wear, 0.0, 2.0);
	float cb_inkstr = max(cardboard_ink_strength, 0.0);
	int cb_inkmode = cardboard_ink_mode;
	float cb_tapew = clamp(cardboard_tape_width, 0.2, 2.5);
	float cb_label = clamp(cardboard_label, 0.0, 1.0);
	int cb_stamp = cardboard_stamp;
	float cb_stamps = clamp(cardboard_stamp_scale, 0.3, 3.0);
	float cb_tare = clamp(cardboard_tear, 0.0, 1.5);

	// Palette presets override the colour pickers; 0 = Custom Colors.
	CardboardPalette pal = gdp_cardboard_palette(cardboard_palette,
		max(cardboard_base_color.rgb, vec3(0.0)), max(cardboard_piece_color.rgb, vec3(0.0)),
		max(cardboard_tape_color.rgb, vec3(0.0)), max(cardboard_ink_color.rgb, vec3(0.0)),
		max(cardboard_single_ink_color.rgb, vec3(0.0)), max(cardboard_stamp_color.rgb, vec3(0.0)),
		max(cardboard_label_color.rgb, vec3(0.0)));
	vec3 base_c = pal.base;
	vec3 piece_c = pal.piece;
	vec3 tape_c = pal.tape;
	vec3 single_ink = pal.single_ink;
	vec3 stamp_c = pal.stamp;
	vec3 label_c = pal.label;
	float rb_amt = clamp(max(cardboard_rainbow, pal.rainbow), 0.0, 1.0);
	float rb_sat = mix(0.42, 0.26, pal.pastel);
	if (rb_amt > 0.001) {
		float rb_t = cardb_rainbow_coord(p, vps, q, seed);
		vec3 rb_col = hsv2rgb(vec3(fract(rb_t * 1.15 + 0.02), rb_sat, 0.98));
		base_c = mix(base_c, rb_col, rb_amt);
	}
	vec3 art = clamp((base - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 hsv = rgb2hsv(art);
	float val = hsv.z;
	float paper_tone = 0.5 + 0.5 * vnoise(q * 0.0022 + seed * 0.73 + 4.0);
	float tone_f = 0.92 + 0.16 * paper_tone;
	vec3 paper = base_c * tone_f;
	// Separate cutout pieces are fresher, lighter cardboard glued on top.
	if (rb_amt > 0.001) {
		float rb_t2 = cardb_rainbow_coord(p, vps, q, seed) + 0.14;
		vec3 rb_piece = hsv2rgb(vec3(fract(rb_t2 * 1.15 + 0.02), rb_sat * 0.72, 1.0));
		piece_c = mix(piece_c, rb_piece, rb_amt);
	}
	vec3 piece_paper = piece_c * tone_f;
	paper = mix(paper, piece_paper, cmask);
	// Ink coverage: how much pigment sits on the board.
	float cov = smoothstep(0.50, 0.88, val);
	// Mid-tone colours print with their hue; neutral greys stay bare board.
	cov = max(cov, smoothstep(0.14, 0.46, val) * smoothstep(0.32, 0.68, hsv.y));
	// Saturated deep colours still print (e.g. dark purple button panels).
	cov = max(cov, smoothstep(0.45, 0.90, hsv.y) * smoothstep(0.05, 0.22, val) * 0.62);
	// Dark neutral lineart on contours keeps its ink instead of vanishing.
	float dark_line = smoothstep(0.16, 0.52, edge) * (1.0 - smoothstep(0.10, 0.35, val)) * (1.0 - smoothstep(0.35, 0.70, hsv.y));
	cov = max(cov, dark_line * 0.85);
	// Pieces hold a denser print so their artwork reads clearly on the cutout.
	cov = mix(cov, clamp(cov * 1.35 + 0.08, 0.0, 1.0), cmask);

	// Printed ink variants.
	vec3 ink_tint = pal.ink_tint;
	vec3 ink = clamp(art * 1.08 + vec3(0.02, 0.016, 0.008), 0.0, 1.0);
	if (cb_inkmode == 1) {
		// Vivid colour print: punchier chroma and denser ink.
		float l = luminance(ink);
		ink = clamp(mix(vec3(l), ink, 1.42) * 1.06, 0.0, 1.0) * ink_tint;
		cov = max(cov, smoothstep(0.10, 0.42, val) * smoothstep(0.22, 0.58, hsv.y));
		cov = clamp(cov * 1.18, 0.0, 1.0);
	} else if (cb_inkmode == 2) {
		// Pastel print: softer, creamier pigments.
		float l = luminance(ink);
		ink = mix(vec3(l), ink, 0.78);
		ink = mix(ink, paper + vec3(0.10, 0.09, 0.07), 0.34) * ink_tint;
		cov *= 0.86;
	} else if (cb_inkmode == 3) {
		// Single-colour ink print using the dedicated single ink colour.
		ink = single_ink * (0.68 + 0.36 * val);
		cov = clamp(cov * 1.08, 0.0, 1.0);
	} else {
		// Full colour print: slightly livelier hues on the warm board.
		float l = luminance(ink);
		ink = clamp(mix(vec3(l), ink, 1.12), 0.0, 1.0) * ink_tint;
	}
	if (cb_inkmode != 3) {
		ink = clamp(ink, 0.0, 1.0);
		ink = mix(ink, ink * vec3(1.02, 0.96, 0.86), 0.30);
		// Light inks become creamy on kraft instead of pure white.
		ink = mix(ink, ink * vec3(1.0, 0.96, 0.86), smoothstep(0.72, 1.0, val) * 0.35);
	}
	cov = clamp(cov * cb_inkstr, 0.0, 1.0);
	vec3 col = mix(paper, ink, cov * 0.96);

	// --- Shared noise fields ----------------------------------------------
	float grain = vnoise(q * 0.62);
	float fine = vnoise(q * 2.05 + 5.0);
	float mott = vnoise(q * 0.004 + 11.0);
	float warp = (vnoise(vec2(q.x * 0.004, q.y * 0.006) + seed * 0.37) - 0.5) * 0.022 * minv;

	// --- Corrugated flutes: parallel ribs of the inner layer ---------------
	float fang = (hash21(vec2(seed, 4.1)) - 0.5) * 0.52;
	if (cardboard_flute_dir == 1) fang = 0.0;
	else if (cardboard_flute_dir == 2) fang = 1.5708;
	else if (cardboard_flute_dir == 3) fang = 0.7854;
	float fc = cos(fang);
	float fs = sin(fang);
	vec2 fq = vec2(p.x * fc + p.y * fs, -p.x * fs + p.y * fc);
	// Pressed ribs: fixed pitch with a slight wobble along the flutes.
	float phase = (fq.y + warp) * 0.66 * cb_fscale + sin(fq.x * 0.011 + seed * 0.7) * 1.0;
	float rib = sin(phase);
	// Some areas show the flutes strongly, others are glued flatter.
	float rib_gain = 0.40 + 0.60 * smoothstep(0.22, 0.78, vnoise(vec2(fq.x * 0.0028, fq.y * 0.0032) + seed * 0.71));
	col *= 1.0 + rib * 0.060 * rib_gain * cb_flutes;
	col += vec3(0.070, 0.058, 0.036) * smoothstep(0.40, 0.95, rib) * rib_gain * cb_flutes;
	col *= 1.0 - smoothstep(0.40, 0.95, -rib) * 0.090 * rib_gain * cb_flutes;

	// --- Paper fibres, pulp flecks and mottling -----------------------------
	col *= 0.94 + 0.12 * mott;
	col *= 0.95 + 0.10 * grain;
	col *= 0.975 + 0.05 * fine;
	float fibre = vnoise(vec2(fq.x * 0.045, fq.y * 0.42) + seed * 0.13);
	col *= 0.94 + 0.12 * fibre;
	// Recycled pulp flecks (organic specks, kept sparse so text stays clean).
	float wf = min(cb_wear, 1.6);
	float fleck = vnoise(q * 0.58 + 23.0);
	col = mix(col, vec3(0.30, 0.19, 0.09), smoothstep(0.82, 0.91, fleck) * 0.34 * wf);
	float fleck_l = vnoise(q * 0.50 + 71.0);
	col = mix(col, vec3(0.97, 0.90, 0.74), smoothstep(0.85, 0.94, fleck_l) * 0.26 * wf);

	// --- Scuffs, stains and sparse wear lines -------------------------------
	float grime = smoothstep(0.55, 0.86, vnoise(q * 0.006 + 3.0));
	col = mix(col, col * vec3(0.80, 0.74, 0.66), grime * 0.38 * (1.0 - cmask * 0.55) * wf);
	float wear = smoothstep(0.60, 0.88, vnoise(q * 0.009 + 31.0));
	col = mix(col, col + vec3(0.11, 0.095, 0.065), wear * 0.34 * (1.0 - cmask * 0.45) * wf);
	float sa = 0.25 + hash21(vec2(seed, 5.7)) * 2.4;
	float sc_c = cos(sa);
	float sc_s = sin(sa);
	vec2 sr = vec2(p.x * sc_c + p.y * sc_s, -p.x * sc_s + p.y * sc_c);
	float s_line = abs(vnoise(vec2(sr.x * 0.030, sr.y * 1.15) + seed * 0.53) - 0.5);
	float s_len = smoothstep(0.60, 0.86, vnoise(vec2(sr.x * 0.0035, sr.y * 0.018) + seed * 0.97)) * (1.0 - cmask * 0.5) * wf;
	col = mix(col, vec3(0.34, 0.24, 0.13), smoothstep(0.038, 0.0, s_line) * s_len * 0.32);
	col += vec3(0.12, 0.10, 0.07) * smoothstep(0.028, 0.0, abs(vnoise(vec2(sr.x * 0.05 + 13.0, sr.y * 1.05) + seed * 1.31) - 0.5)) * s_len * 0.55;

	// --- Big fold creases: bent board faces, dark grooves, pale fibers ------
	if (cb_creases > 0.001) {
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			// i = 0 vertical fold, i = 1 horizontal fold.
			vec2 pc = (i == 0) ? vec2(p.x, p.y) : vec2(p.y, p.x);
			vec2 vc = (i == 0) ? vec2(vps.x, vps.y) : vec2(vps.y, vps.x);
			float pos = mix(0.34, 0.66, hash21(vec2(seed + fi * 2.3, 7.1))) * vc.x;
			float other = pc.y;
			float wob = sin(other * 0.007 + seed * 0.91 + fi * 2.3) * 0.010 * minv
				+ (vnoise(vec2(other * 0.012, fi * 9.0) + seed * 0.41) - 0.5) * 0.016 * minv;
			float d = pc.x - pos + wob;
			float broken = 0.55 + 0.45 * vnoise(vec2(other * 0.022 + fi * 5.0, seed * 0.63));
			// Gentle bend shading: one face slightly lit, the other slightly darker.
			float bend = smoothstep(0.10 * minv, 0.0, abs(d)) * ((d > 0.0) ? 1.0 : -1.0);
			col *= 1.0 + bend * 0.055 * broken * bmask * cb_creases;
			// Dark pressed groove.
			col *= 1.0 - smoothstep(2.4, 0.0, abs(d)) * 0.34 * broken * bmask * cb_creases;
			// Whitened/broken fibers right beside the groove.
			float fib_wave = 0.45 + 0.55 * vnoise(vec2(other * 0.085, fi * 3.0) + seed * 1.7);
			col += vec3(0.22, 0.18, 0.115) * smoothstep(2.2, 0.25, abs(d - 2.7)) * broken * fib_wave * bmask * cb_creases;
			// Short hairline cracks branching off the fold.
			float crack = abs(vnoise(vec2(other * 0.12 + fi * 7.0, d * 0.28) + seed * 2.1) - 0.5);
			float crack_zone = smoothstep(0.16 * minv, 30.0, abs(d)) * (1.0 - smoothstep(0.16 * minv, 0.22 * minv, abs(d)));
			col *= 1.0 - smoothstep(0.030, 0.0, crack) * crack_zone * broken * 0.30 * bmask * cb_creases;
		}
	}

	// --- Packing tape: wide strip along the bottom seam ---------------------
	if (cb_tape > 0.001) {
		vec3 tape_hi = mix(vec3(1.0), tape_c, 0.45);
		float ty_rel = mix(0.885, 0.928, hash21(vec2(seed, 1.3)));
		float ta = (hash21(vec2(seed, 6.3)) - 0.5) * 0.07;
		float tc = cos(ta);
		float ts = sin(ta);
		vec2 tr = vec2(p.x * tc + p.y * ts, -p.x * ts + p.y * tc);
		float tape_half = 0.043 * vps.y * cb_tapew;
		float tape_y = ty_rel * vps.y;
		float dy = abs(tr.y - tape_y);
		if (dy < tape_half + 8.0) {
			float tape = (1.0 - smoothstep(tape_half - 1.2, tape_half + 1.0, dy)) * bmask;
			if (tape * cb_tape > 0.001) {
				vec3 under = col;
				float ul = luminance(under);
				// Hazy translucent film: lifts, desaturates and tints the board.
				vec3 film = mix(under, vec3(ul) * tape_c * 1.06, 0.42);
				film *= tape_c * 1.07;
				film += vec3(0.055, 0.048, 0.020) * mix(vec3(1.0), tape_c, 0.35);
				// Long wrinkles / trapped air streaks along the strip.
				float wr = vnoise(vec2(tr.x * 0.013, tr.y * 0.50) + seed * 1.7) - 0.5;
				film *= 1.0 + wr * 0.20;
				film += vec3(0.075, 0.070, 0.045) * smoothstep(0.06, 0.26, wr);
				// A few soft air bubbles.
				float bub = smoothstep(0.70, 0.86, vnoise(vec2(tr.x * 0.030, tr.y * 0.22) + seed * 4.3));
				film += vec3(0.085, 0.078, 0.050) * bub * 0.7;
				col = mix(col, film, clamp(tape * 0.64 * cb_tape, 0.0, 0.95));
				// Diagonal glossy reflection band.
				float gloss = pow(max(0.0, sin(tr.x * 0.012 + tr.y * 0.10 + seed * 2.0)), 12.0);
				col += tape_hi * vec3(0.16, 0.15, 0.11) * clamp(tape * cb_tape, 0.0, 1.5) * gloss * 0.85;
				// Second thinner specular line near the strip edge.
				float gloss2 = smoothstep(2.2, 0.0, abs(dy - tape_half * 0.55)) * smoothstep(0.35, 0.65, vnoise(vec2(tr.x * 0.02, 2.0)));
				col += tape_hi * vec3(0.12, 0.11, 0.08) * clamp(tape * cb_tape, 0.0, 1.5) * gloss2 * 0.55;
			}
			// Crisp tape edges: contact shadow outside, bright rim inside.
			float rim_dark = smoothstep(tape_half - 0.5, tape_half + 1.0, dy) * (1.0 - smoothstep(tape_half + 2.6, tape_half + 4.8, dy));
			float rim_lite = smoothstep(tape_half - 3.6, tape_half - 1.4, dy) * (1.0 - smoothstep(tape_half - 1.0, tape_half + 0.6, dy));
			float rim_amt = min(cb_tape, 1.5) * bmask;
			col *= 1.0 - rim_dark * 0.30 * rim_amt;
			col += tape_hi * vec3(0.25, 0.22, 0.15) * rim_lite * 0.60 * rim_amt;
		}
	}

	// --- Torn corner exposing the corrugated core ---------------------------
	if (cb_tear > 0.001) {
		float corner = floor(hash21(vec2(seed, 9.7)) * 4.0);
		vec2 cp = p;
		if (corner == 1.0 || corner == 3.0) cp.x = vps.x - cp.x;
		if (corner >= 2.0) cp.y = vps.y - cp.y;
		float tear_sz = mix(0.20, 0.29, hash21(vec2(seed, 5.1))) * minv * cb_tare;
		float along = cp.x - cp.y;
		float wob2 = (vnoise(vec2(along * 0.022, seed * 3.1)) - 0.5) * tear_sz * 0.42
			+ (vnoise(vec2(along * 0.090, seed * 7.7)) - 0.5) * tear_sz * 0.11
			+ sin(along * 0.040 + seed * 4.0) * tear_sz * 0.045;
		float inside = tear_sz + wob2 - (cp.x + cp.y);
		if (inside > -22.0) {
			float core_mask = smoothstep(0.0, 2.0, inside);
			// Inner corrugated medium: rows of flutes with rounded highlights.
			float ribc = 0.5 + 0.5 * sin(phase * 1.04 + 0.6);
			vec3 core_dark = base_c * vec3(0.40, 0.33, 0.24);
			vec3 core_light = mix(base_c * 1.20 + vec3(0.08), vec3(0.98, 0.88, 0.66), 0.25);
			vec3 core = mix(core_dark, core_light, ribc);
			core = mix(core, core_light + vec3(0.06, 0.04, 0.02), pow(ribc, 6.0) * 0.55);
			core *= 0.93 + 0.11 * grain;
			core *= 0.94 + 0.10 * vnoise(q * 0.30 + 4.0);
			// Shadow cast by the lifted liner onto the flutes near the rip.
			float sh = smoothstep(0.0, 2.0, inside) * (1.0 - smoothstep(2.0, 0.075 * minv, inside));
			core *= 1.0 - sh * 0.45;
			// Frayed pale paper rim just outside the rip, with ragged width.
			float fray_n = vnoise(vec2(along * 0.16, seed * 5.3)) * 0.65 + vnoise(vec2(along * 0.55, inside * 0.10) + seed * 2.2) * 0.35;
			float rim_w = 2.5 + 8.0 * fray_n;
			float rim = smoothstep(-rim_w - 1.5, -rim_w * 0.35, inside) * (1.0 - smoothstep(-0.2, 1.6, inside));
			// Contact shadow on the liner just outside the frayed rim.
			float outer_sh = smoothstep(-rim_w - 9.0, -rim_w - 3.0, inside) * (1.0 - smoothstep(-rim_w - 2.0, -rim_w, inside));
			col *= 1.0 - outer_sh * 0.26 * bmask;
			vec3 fray_col = mix(base_c * 1.10 + vec3(0.06), vec3(1.0, 0.94, 0.82), 0.42 + 0.30 * vnoise(vec2(along * 0.14, seed) * 7.0));
			col = mix(col, fray_col, rim * 0.72 * bmask);
			// Exposed flutes.
			col = mix(col, core, core_mask * bmask);
			// Loose pale fibers crossing the torn edge.
			float thread = smoothstep(0.70, 0.90, vnoise(vec2(along * 0.09, inside * 0.22) + seed * 3.7));
			float tband = smoothstep(-7.0, -1.0, inside) * (1.0 - smoothstep(1.5, 8.0, inside));
			col = mix(col, mix(fray_col, vec3(1.0, 0.94, 0.82), 0.5), thread * tband * 0.40 * bmask);
		}
	}

	// --- Frayed contour edges: worn print exposing pale fibers --------------
	float rag = (vnoise(q * 0.30) - 0.5) * 0.10 + (vnoise(q * 0.07 + 3.0) - 0.5) * 0.16;
	float e = edge + rag;
	float th = 0.20 + clamp(edge_threshold, 0.0, 1.0) * 0.35;
	float gate = smoothstep(0.50, 0.74, vnoise(q * 0.032 + 7.0));
	float tear = smoothstep(th, th + 0.08, e) * gate * clamp(outline, 0.0, 2.0) * 0.8;
	if (tear > 0.001) {
		float rib_e = 0.5 + 0.5 * sin(phase * 1.08);
		vec3 core_e = mix(base_c * vec3(0.54, 0.46, 0.36), base_c * 1.20 + vec3(0.04, 0.04, 0.03), rib_e);
		col = mix(col, core_e, clamp(tear, 0.0, 0.66));
	}

	// --- Optional shipping label sticker ------------------------------------
	if (cb_label > 0.001) {
		float lc = floor(hash21(vec2(seed, 2.7)) * 3.999);
		vec2 lsize = vec2(0.125 * minv, 0.072 * minv);
		vec2 lpos = vec2(0.13 * vps.x + lsize.x, 0.14 * vps.y + lsize.y);
		if (mod(lc, 2.0) >= 0.5) lpos.x = vps.x - 0.13 * vps.x - lsize.x;
		if (lc >= 2.0) lpos.y = vps.y - 0.14 * vps.y - lsize.y;
		float la = (hash21(vec2(seed, 8.1)) - 0.5) * 0.26;
		float lca = cos(la);
		float lsa = sin(la);
		vec2 lr = p - lpos;
		lr = vec2(lr.x * lca + lr.y * lsa, -lr.x * lsa + lr.y * lca);
		vec2 lq = abs(lr) - lsize;
		float lsd = max(lq.x, lq.y);
		float lmask = (1.0 - smoothstep(-1.5, 0.7, lsd)) * bmask;
		float lsh_mask = (1.0 - smoothstep(-1.0, 1.0, max(lq.x - 2.8, lq.y - 2.8))) * bmask * (1.0 - lmask);
		col *= 1.0 - lsh_mask * 0.30 * cb_label;
		if (lmask > 0.001) {
			vec2 lu = lr / max(lsize, vec2(1.0));
			vec3 lbl = label_c * (0.90 + 0.10 * vnoise(lr * 0.22 + seed * 1.3));
			// Printed header strip.
			float header = smoothstep(0.46, 0.50, lu.y) * (1.0 - smoothstep(0.76, 0.80, lu.y)) * (1.0 - smoothstep(0.86, 0.90, abs(lu.x)));
			lbl = mix(lbl, stamp_c * 0.82 + label_c * 0.12, header * 0.55);
			// Address text rows on the left.
			float rows = floor((0.34 - lu.y) / 0.20);
			float rowf = fract((0.34 - lu.y) / 0.20);
			float tlen = 0.30 + 0.48 * hash21(vec2(rows + 2.0, seed + 1.7));
			float text_px = step(0.30, rowf) * step(rowf, 0.68) * step(lu.y, 0.36) * step(-0.42, lu.y)
				* step(-0.78, lu.x) * step(lu.x, -0.78 + tlen * 1.55);
			lbl = mix(lbl, stamp_c, text_px * 0.70);
			// Barcode along the bottom.
			float barzone = step(-0.84, lu.y) * step(lu.y, -0.52) * step(abs(lu.x), 0.80);
			float bxs = lu.x + 0.80;
			float bi = floor(bxs * 22.0);
			float bf = fract(bxs * 22.0);
			float bw = 0.25 + 0.5 * hash21(vec2(bi, seed * 1.9 + 3.0));
			float bars = step(bf, bw) * step(0.18, hash21(vec2(bi + 11.0, seed + 4.4)));
			lbl = mix(lbl, stamp_c, barzone * bars * 0.86);
			// Border and adhesive edge highlight.
			float lborder = smoothstep(0.88, 0.92, max(abs(lu.x), abs(lu.y))) * (1.0 - smoothstep(0.955, 0.985, max(abs(lu.x), abs(lu.y))));
			lbl = mix(lbl, stamp_c, lborder * 0.55);
			lbl += vec3(0.05, 0.045, 0.035) * (1.0 - smoothstep(0.84, 0.93, max(abs(lu.x), abs(lu.y))));
			lbl *= 0.94 + 0.10 * vnoise(lr * 0.55 + 8.0);
			col = mix(col, clamp(lbl, 0.0, 1.0), lmask * cb_label);
		}
	}

	// --- Optional shipping stamps -------------------------------------------
	if (cb_stamp > 0) {
		float sc_corner = floor(hash21(vec2(seed, 11.3)) * 3.999);
		float lc_lab = floor(hash21(vec2(seed, 2.7)) * 3.999);
		if (abs(sc_corner - lc_lab) < 0.5) sc_corner = mod(sc_corner + 1.0, 4.0);
		vec2 spos = vec2(0.185 * vps.x, 0.22 * vps.y);
		if (mod(sc_corner, 2.0) >= 0.5) spos.x = vps.x - spos.x;
		if (sc_corner >= 2.0) spos.y = vps.y - spos.y;
		float s_ang = (hash21(vec2(seed, 17.1)) - 0.5) * 0.32;
		float scos = cos(s_ang);
		float ssin = sin(s_ang);
		float ssize = minv * 0.105 * cb_stamps;
		vec2 sd = p - spos;
		vec2 sp = vec2(sd.x * scos + sd.y * ssin, -sd.x * ssin + sd.y * scos) / max(ssize, 1.0);
		sp.y = -sp.y; // local Y+ points up on screen for readable stamp icons
		float ink_shape = 0.0;
		if (cb_stamp == 1) {
			// "This way up": two up arrows over a bar.
			for (int i = 0; i < 2; i++) {
				float ox = (i == 0) ? -0.58 : 0.58;
				vec2 ap = vec2(sp.x - ox, sp.y);
				float shaft = step(abs(ap.x), 0.16) * step(-0.52, ap.y) * step(ap.y, 0.34);
				float hw = 0.50 * clamp((0.88 - ap.y) / 0.54, 0.0, 1.0);
				float head = step(abs(ap.x), hw) * step(0.34, ap.y) * step(ap.y, 0.88);
				ink_shape = max(ink_shape, max(shaft, head));
			}
			float under = step(abs(sp.x), 1.16) * step(abs(sp.y + 0.74), 0.080);
			ink_shape = max(ink_shape, under);
		} else if (cb_stamp == 2) {
			// Fragile: a cracked wine glass.
			float rim = step(abs(sp.x), 0.52) * step(abs(sp.y - 0.72), 0.075);
			float bowl_hw = 0.46 * clamp((sp.y - 0.08) / 0.64, 0.0, 1.0);
			float bowl = step(abs(sp.x), bowl_hw) * step(0.08, sp.y) * step(sp.y, 0.72);
			float stem = step(abs(sp.x), 0.075) * step(-0.56, sp.y) * step(sp.y, 0.10);
			float foot = step(abs(sp.x), 0.44) * step(abs(sp.y + 0.62), 0.085);
			ink_shape = max(max(rim, bowl), max(stem, foot));
			float crack = step(abs((sp.x - 0.10) * 0.82 + (sp.y - 0.40) * 0.57), 0.048) * step(0.10, sp.y) * step(sp.y, 0.68) * step(-0.22, sp.x);
			ink_shape *= 1.0 - crack;
		} else {
			// Recycle: broken triangle loop with three dots.
			vec2 tp = vec2(sp.x, sp.y - 0.10);
			float td = max(abs(tp.x) * 0.866025 + tp.y * 0.5, -tp.y) * 0.92;
			float ringm = step(abs(td - 0.46), 0.078);
			float g1 = length(tp - vec2(0.0, 0.92));
			float g2 = length(tp - vec2(-0.80, -0.46));
			float g3 = length(tp - vec2(0.80, -0.46));
			float gaps = min(g1, min(g2, g3));
			ink_shape = ringm * step(0.14, gaps);
			float d1 = length(tp - vec2(0.0, -0.02));
			float d2 = length(tp - vec2(-0.22, -0.26));
			float d3 = length(tp - vec2(0.22, -0.26));
			ink_shape = max(ink_shape, step(min(d1, min(d2, d3)), 0.085));
		}
		float wear_s = vnoise(q * 0.46 + seed * 2.3);
		float age_s = smoothstep(0.20, 0.62, vnoise(q * 0.14 + seed * 0.8 + 5.0));
		float stamp_a = ink_shape * bmask * (0.42 + 0.42 * smoothstep(0.25, 0.58, wear_s)) * (0.62 + 0.38 * age_s);
		col = mix(col, stamp_c * (0.82 + 0.24 * wear_s), clamp(stamp_a, 0.0, 0.82));
	}

	// --- Cutout layer: drop shadow on the backing board, raised cut edges ---
	if (shadow > 0.001) {
		vec3 shadow_mul = mix(vec3(0.50, 0.42, 0.34), base_c * vec3(0.68, 0.66, 0.64), 0.55);
		col = mix(col, col * shadow_mul, clamp(shadow * 0.72, 0.0, 0.92));
	}
	if (cmask > 0.001 || ehi > 0.001 || elo > 0.001) {
		float rim = clamp(ehi + elo, 0.0, 1.0);
		vec3 core_c = clamp(piece_c * 1.05 + vec3(0.05, 0.045, 0.035), 0.0, 1.0) * (0.86 + 0.14 * min(ehi, 1.0));
		col = mix(col, core_c, clamp(rim * 0.60, 0.0, 0.85));
		col *= 1.0 + 0.13 * ehi - 0.16 * elo;
	}

	if (mono > 0.5) col = vec3(luminance(col));
	return clamp(col, 0.0, 1.0);
}

// Unified dispatch for every drawn/print style used by all three shaders.
vec3 gdp_drawn_style(int mode, vec3 base, float edge, vec2 p, vec2 vp,
	float outline, float hatch, float hatch_scale, float edge_threshold,
	float ink_amt, float paper, float contrast, float bands, float detail,
	float strength, float mono, float rnd, float seed, vec4 cut) {
	if (mode == 2) {
		float cboost = 1.0 + (contrast - 1.0) * 1.1 + 0.10 * clamp(strength, 0.0, 2.0);
		float sboost = 1.08 + 0.08 * clamp(strength, 0.0, 2.0);
		return gdp_comic(base, edge, bands, sboost, cboost, outline, edge_threshold, detail, mono);
	} else if (mode == 1) {
		return gdp_ink(base, edge, p, outline, hatch, hatch_scale, edge_threshold, ink_amt, paper, contrast, mono);
	} else if (mode == 0) {
		return gdp_sketch(base, edge, p, outline, hatch, hatch_scale, edge_threshold, ink_amt, paper, contrast, mono);
	} else if (mode == 3) {
		return gdp_woodcut(base, edge, p, outline, edge_threshold, contrast, rnd, seed, mono);
	} else if (mode == 4) {
		return gdp_chalk(base, edge, p, outline, edge_threshold, contrast, rnd, seed, mono);
	} else if (mode == 5) {
		return gdp_mosaic(base, edge, p, outline, edge_threshold, hatch_scale, rnd, seed, mono);
	} else if (mode == 6) {
		return gdp_glass_style(base, edge, p, outline, edge_threshold, hatch_scale, rnd, seed, mono);
	} else if (mode == 7) {
		return gdp_pointillism(base, edge, p, outline, edge_threshold, hatch_scale, rnd, seed, mono);
	} else if (mode == 8) {
		return gdp_crayon(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 9) {
		return gdp_blueprint(base, edge, p, outline, edge_threshold, rnd, seed, mono);
	} else if (mode == 10) {
		return gdp_risograph(base, p, contrast, rnd, seed, mono);
	} else if (mode == 11) {
		return gdp_stained(base, edge, p, outline, edge_threshold, hatch_scale, rnd, seed, mono);
	} else if (mode == 12) {
		return gdp_halftone(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 13) {
		return gdp_vhs(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 14) {
		return gdp_thermal(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 15) {
		return gdp_nightvision(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 16) {
		return gdp_gameboy(base, p, contrast, rnd, seed, mono);
	} else if (mode == 17) {
		return gdp_sepia(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 18) {
		return gdp_neon(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 19) {
		return gdp_popart(base, p, bands, rnd, seed, mono);
	} else if (mode == 20) {
		return gdp_crossstitch(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 21) {
		return gdp_knit(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 22) {
		return gdp_beads(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 23) {
		return gdp_quilt(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 24) {
		return gdp_ascii(base, p, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 25) {
		return gdp_jigsaw(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 26) {
		return gdp_lego(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 27) {
		return gdp_camo(base, p, contrast, rnd, seed, mono);
	} else if (mode == 28) {
		return gdp_tiedye(base, p, contrast, rnd, seed, mono);
	} else if (mode == 29) {
		return gdp_holographic(base, p, contrast, rnd, seed, mono);
	} else if (mode == 30) {
		return gdp_marble(base, p, contrast, rnd, seed, mono);
	} else if (mode == 31) {
		return gdp_woodgrain(base, p, contrast, rnd, seed, mono);
	} else if (mode == 32) {
		return gdp_rust(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 33) {
		return gdp_photocopy(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 34) {
		return gdp_dotmatrix(base, p, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 35) {
		return gdp_etching(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 36) {
		return gdp_clay(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 37) {
		return gdp_felt(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 38) {
		return gdp_papercut(base, edge, p, outline, edge_threshold, contrast, rnd, seed, mono);
	} else if (mode == 39) {
		return gdp_lowpoly(base, edge, p, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono);
	} else if (mode == 40) {
		return gdp_mondrian(base, p, hatch_scale, rnd, seed, mono);
	} else if (mode == 41) {
		return gdp_sticker(base, edge, p, outline, edge_threshold, contrast, rnd, seed, mono);
	} else if (mode == 42) {
		return gdp_spray(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 43) {
		return gdp_glitch(base, edge, p, contrast, rnd, seed, mono);
	} else if (mode == 44) {
		return gdp_punchcard(base, p, contrast, rnd, seed, mono);
	} else {
		return gdp_cardboard(base, edge, p, vp, outline, edge_threshold, hatch_scale, contrast, rnd, seed, mono, cut);
	}
}
