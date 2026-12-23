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
	vec3 lead_dark = mix(lead, graphite, 0.65) * 0.52;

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
	fill_a += shade * pressure * smoothstep(0.34, 0.86, m1) * 0.45 * hm;
	fill_a += smoothstep(0.72, 0.99, dark) * smoothstep(0.38, 0.86, m2) * 0.17 * hm;
	fill_a = clamp(fill_a, 0.0, 0.72);

	// Pencil contour: solid line with pressure variation and slight breaks.
	float th = 0.13 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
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

// ---------------------------------------------------------------------------
// Extra drawn/print styles. All of them take `rnd` (0..1 randomness) and
// `seed` so the same filter can be re-rolled for unique strokes, tiles and
// dabs.

// Woodcut / linocut block print: two-tone carved ink on warm cream paper.
vec3 gdp_woodcut(vec3 base, float edge, vec2 p, float outline, float edge_threshold, float contrast, float rnd, float seed, float mono) {
	vec2 q = p + vec2(seed * 17.3, seed * 9.1);
	float lum = luminance(base);
	lum = clamp((lum - 0.5) * contrast + 0.5, 0.0, 1.0);
	float gr = vnoise(vec2((q.x + q.y) * 0.075 + 3.0, (q.x - q.y) * 0.58) + seed);
	float bl = fbm2(q * 0.032 + 5.0);
	float d = lum + (bl - 0.5) * (0.10 + 0.22 * rnd) + (gr - 0.5) * (0.06 + 0.12 * rnd);
	float t = 1.0 - clamp(d, 0.0, 1.0);
	// Solid ink masses.
	float ink = smoothstep(0.47, 0.53, t);
	// Mid tones are carved out as diagonal gouge hatching.
	float gouge = vnoise(vec2((q.x - q.y) * 0.52 + 7.0, (q.x + q.y) * 0.065) + seed);
	float hatch = smoothstep(0.46, 0.60, gouge);
	ink = max(ink, smoothstep(0.28, 0.34, t) * (1.0 - ink) * hatch * 0.92);
	// Contour lines are cut bold and black.
	float th = 0.14 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 2.0) * 0.95;
	ink = clamp(max(ink, line), 0.0, 1.0);
	// Ink erosion: tiny paper flecks inside large black areas.
	ink *= 0.86 + 0.20 * smoothstep(0.18, 0.70, vnoise(q * 0.80 + 2.0));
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
	vec3 board = vec3(0.088, 0.118, 0.108);
	board *= 0.80 + 0.42 * fbm2(q * 0.014 + vec2(2.0, 7.0));
	// Each seed picks a slightly different chalk stroke angle.
	float ang = (hash21(vec2(seed, 3.7)) - 0.5) * 1.5;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 r = vec2(q.x * ca + q.y * sa, -q.x * sa + q.y * ca);
	float stroke = vnoise(vec2(r.x * 0.055 + seed, r.y * 0.72));
	float fine = vnoise(q * vec2(0.95, 0.55) + 4.0);
	float tooth = vnoise(q * 0.34 + 9.0);
	// Pastel chalk colour lifted from the source hue.
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 0.78, 0.0, 1.0);
	hsv.z = clamp(0.56 + pow(max(lum, 0.0001), 0.42) * 0.46, 0.0, 1.0);
	vec3 chalk = hsv2rgb(hsv);
	chalk = mix(chalk, vec3(0.93, 0.93, 0.89), 0.24);
	float cover = smoothstep(0.20, 0.80, lum + (stroke - 0.5) * (0.25 + 0.35 * rnd) + (tooth - 0.5) * 0.18);
	float dust = 0.50 + 0.50 * smoothstep(0.28, 0.78, fine);
	cover *= dust;
	// Stray chalk dust specks in the dark areas.
	float speck = smoothstep(0.955, 0.995, vnoise(q * 1.15 + 13.0)) * rnd * 0.55;
	cover = clamp(max(cover, speck * 0.4), 0.0, 1.0);
	// Bright chalk contour.
	float th = 0.15 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.12, edge) * clamp(outline, 0.0, 1.8) * 0.92;
	line *= 0.55 + 0.45 * smoothstep(0.25, 0.75, fine);
	vec3 col = board;
	col = mix(col, chalk, cover * 0.90);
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
	float flute = clamp(hatch_scale * 1.15, 8.0, 44.0);
	vec2 q = p + vec2(seed * 7.3, seed * 2.1);
	float tilt = (hash21(vec2(seed, 4.4)) - 0.5) * 0.40 * rnd;
	float ct = cos(tilt);
	float st = sin(tilt);
	vec2 r = vec2(q.x * ct + q.y * st, -q.x * st + q.y * ct);
	float wob = (fbm2(vec2(r.x * 0.020 + seed, r.y * 0.035)) - 0.5) * 2.4 * (0.5 + rnd);
	float x = r.x / flute + wob;
	float rib = sin(x * 6.2831853);
	float rib2 = sin(x * 12.5663706 + 1.3);
	// Ripple the apparent tone so the scene seems seen through glass.
	float shade = 0.78 + 0.26 * rib + 0.08 * rib2;
	vec3 col = base * shade;
	// Chromatic fringing on the two slopes of every rib.
	col.r += 0.045 * smoothstep(0.25, 0.95, rib) * (1.0 - mono);
	col.b -= 0.045 * smoothstep(0.25, 0.95, -rib) * (1.0 - mono);
	// Frosted haze and dust streaks.
	float frost = fbm2(vec2(r.x * 0.50, r.y * 0.06) + 3.0);
	col = mix(col, vec3(luminance(col)) * 1.05 + 0.06, 0.20 + 0.18 * frost);
	col *= 0.93 + 0.12 * frost;
	// Specular glints along the rib crests.
	float glint = pow(max(rib, 0.0), 9.0);
	col += vec3(0.16, 0.18, 0.20) * glint * 0.55;
	// Dark glass seams from edges.
	float th = 0.18 + clamp(edge_threshold, 0.0, 1.0) * 0.46;
	float line = smoothstep(th, th + 0.10, edge) * clamp(outline, 0.0, 1.8) * 0.55;
	col *= 1.0 - line * 0.70;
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
	vec3 paper_col = paper_base(p, 0.55);
	vec2 q = p + vec2(seed * 9.7, seed * 3.3);
	float lum = luminance(base);
	lum = clamp((lum - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec3 hsv = rgb2hsv(clamp(base, 0.0, 1.0));
	hsv.y = clamp(hsv.y * 1.18 + 0.06, 0.0, 1.0);
	hsv.z = clamp(0.30 + lum * 0.62, 0.0, 0.96);
	vec3 wax = hsv2rgb(hsv);
	// Layered directional wax scribbles.
	float k = max(hatch_scale, 6.0) / 14.0;
	vec2 s = q / k;
	float ang = (hash21(vec2(seed, 2.2)) - 0.5) * 1.4;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 r = vec2(s.x * ca + s.y * sa, -s.x * sa + s.y * ca);
	float m1 = vnoise(vec2(r.x * 0.10 + seed, r.y * 0.62));
	float m2 = vnoise(vec2(r.y * 0.09 + 4.0 + seed, r.x * 0.55 + 2.0));
	float tooth = vnoise(q * 0.85 + vec2(3.0, 9.0));
	float grain = vnoise(q * 0.32 + vec2(8.0, 1.0));
	float scribble = smoothstep(0.32, 0.72, m1 * 0.62 + m2 * 0.38);
	float tone = 1.0 - lum;
	float wax_amt = smoothstep(0.10, 0.80, tone * 0.85 + (scribble - 0.5) * (0.35 + 0.25 * rnd));
	// Paper tooth resists the wax, leaving tiny light gaps.
	float resist = smoothstep(0.30, 0.72, tooth + (grain - 0.5) * 0.3);
	wax_amt *= 0.30 + 0.70 * resist;
	wax_amt = clamp(wax_amt * 1.04, 0.0, 0.92);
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
	float shade = smoothstep(0.46, 0.96, lum + (vnoise(q * 0.25 + seed) - 0.5) * 0.10 * rnd);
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

// Unified dispatch for every drawn/print style used by all three shaders.
vec3 gdp_drawn_style(int mode, vec3 base, float edge, vec2 p,
	float outline, float hatch, float hatch_scale, float edge_threshold,
	float ink_amt, float paper, float contrast, float bands, float detail,
	float strength, float mono, float rnd, float seed) {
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
	} else {
		return gdp_stained(base, edge, p, outline, edge_threshold, hatch_scale, rnd, seed, mono);
	}
}
