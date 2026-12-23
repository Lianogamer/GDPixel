// Shared helpers and style algorithms for GDPixel.
// All procedural patterns expect `p` in resolution-independent virtual pixels
// (real pixels divided by res_scale = max(1, height / 720)).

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

// Full local contrast across a 3x3 tap ring. A boundary lights up on both
// sides within the tap radius, which yields a bold centred contour of even
// thickness for the Comic style.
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
	float lmax = max(lc, max(max(ltl, lt), max(ltr, ll)));
	lmax = max(lmax, max(max(lr, lbl), max(lb, lbr)));
	float lmin = min(lc, min(min(ltl, lt), min(ltr, ll)));
	lmin = min(lmin, min(min(lr, lbl), min(lb, lbr)));
	float lspan = lmax - lmin;
	float cspan = max(max(length(tl - c), length(t - c)), max(length(tr - c), length(l - c)));
	cspan = max(cspan, max(max(length(r - c), length(bl - c)), max(length(b - c), length(br - c))));
	return max(lspan, cspan * 0.40);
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
// (about 11 px long, 2 px wide at hatch_scale 16) instead of a line grid.
// x = main strokes, y = fine tooth, z = cross strokes for deep shadow.
vec3 pencil_strokes(vec2 p, float scale) {
	float k = max(scale, 4.0) / 16.0;
	vec2 q = p / k;
	vec2 w = vec2(fbm2(q * 0.018 + vec2(3.7, 1.9)), fbm2(q * 0.018 + vec2(8.2, 6.4))) - 0.5;
	vec2 wp = q + w * 14.0;
	vec2 r = vec2(wp.x * 0.80 + wp.y * 0.60, -wp.x * 0.60 + wp.y * 0.80);
	float a = vnoise(vec2(r.x / 11.0, r.y / 1.9));
	float b = vnoise(vec2(r.x / 5.0 + 9.0, r.y / 1.25 + 3.0));
	vec2 r2 = vec2(wp.x * 0.55 - wp.y * 0.83, wp.x * 0.83 + wp.y * 0.55);
	float c = vnoise(vec2(r2.x / 13.0 + 5.0, r2.y / 2.2 + 2.0));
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
	vec3 lead_dark = mix(lead, graphite, 0.65) * 0.52;

	// Shading comes from hand-drawn strokes of graphite, not a line grid.
	float tooth2 = vnoise(p * 1.10 + vec2(5.3, 1.9));
	vec3 marks = pencil_strokes(p, hatch_scale);
	float m1 = marks.x * 0.64 + marks.y * 0.36;
	float m2 = marks.z * 0.64 + marks.y * 0.36;
	float pressure = 0.70 + 0.30 * vnoise(p * 0.035 + vec2(9.0, 4.0));
	float hm = clamp(hatch, 0.0, 2.0);
	float shade = smoothstep(0.22, 0.95, dark);
	float fill_a = shade * pressure * 0.10;
	fill_a += shade * pressure * smoothstep(0.24, 0.74, m1) * 0.60 * hm;
	fill_a += smoothstep(0.70, 0.98, dark) * smoothstep(0.30, 0.75, m2) * 0.22 * hm;
	fill_a = clamp(fill_a, 0.0, 0.80);

	// Pencil contour: solid line with pressure variation and slight breaks.
	float th = 0.15 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.12, edge);
	float lpress = 0.70 + 0.30 * vnoise(p * 0.09 + vec2(4.0, 6.0));
	line = clamp(line * clamp(outline, 0.0, 2.0) * 0.98 * lpress, 0.0, 0.97);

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
	vec3 wash_target = mix(vec3(0.17, 0.16, 0.19), base, keep);
	wash_target = mix(wash_target, wash_target * wash_target * (3.0 - 2.0 * wash_target), 0.25);
	float tone = smoothstep(0.05, 0.88, dark);
	float wash_amt = tone * 0.86;
	vec3 col = mix(paper_col, wash_target * paper_col * 1.05, wash_amt);

	// Organic pen hatching that thickens only where the ink wash is deep.
	vec3 hm = pencil_strokes(p, hatch_scale);
	float t1 = smoothstep(0.40, 0.78, hm.x * 0.62 + hm.y * 0.38);
	float t2 = smoothstep(0.46, 0.82, hm.z * 0.62 + hm.y * 0.38);
	float hatch_a = clamp((t1 * smoothstep(0.30, 0.62, dark) * 0.66 + t2 * smoothstep(0.64, 0.90, dark) * 0.48) * clamp(hatch, 0.0, 2.0), 0.0, 0.85);
	vec3 ink_col = vec3(0.055, 0.050, 0.066);
	col = mix(col, ink_col, hatch_a * 0.82);

	// Bold ink contour.
	float th = 0.14 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.12, edge);
	line = clamp(line * clamp(outline, 0.0, 1.8) * 0.95, 0.0, 0.97);
	col = mix(col, ink_col, line * 0.94);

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

	// Keep a little source detail so the picture stays readable, plus grain.
	paint = mix(clamp(paint, 0.0, 1.0), c0, clamp(detail, 0.0, 1.0) * 0.22);
	paint *= 1.0 - (vnoise(p * 1.10 + vec2(4.0, 7.0)) - 0.5) * clamp(grain_amt, 0.0, 1.0) * 0.42;
	paint += lighten;
	return clamp(paint, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Newspaper: rotated AM halftone with proper dot-area tone mapping.

vec3 gdp_newspaper(vec3 base, vec2 p, float scale, float contrast, float angle, float mono, float paper_amt, float invert, float soften, float ink_strength, float background, float color_dots) {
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
	// Old paper build-up: warm tint where paper dominates.
	printed = mix(printed, printed * paper_col * 1.08, clamp(paper_amt, 0.0, 1.0) * 0.35);
	printed *= 1.0 - clamp(background, 0.0, 1.0) * 0.18;
	printed = clamp(printed, vec3(0.0), vec3(1.0));
	return mix(base, printed, clamp(mono, 0.0, 1.0));
}
