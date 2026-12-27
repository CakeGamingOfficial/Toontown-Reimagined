shader_type canvas_item;
// The loading screen's cartoon sky: turning sun rays, and hills, or a Cog
// skyline for the headquarters. Everything is in the area's own colors.
render_mode unshaded;

uniform vec3 high = vec3(0.16, 0.5, 0.95);
uniform vec3 low = vec3(0.68, 0.9, 1.0);
uniform vec3 far_hill = vec3(0.45, 0.8, 0.35);
uniform vec3 near_hill = vec3(0.3, 0.68, 0.25);
uniform float city = 0.0;
uniform float stars = 0.0;
uniform float aspect = 1.7778;
uniform float age = 0.0;

float speck(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float hills(float x, float base, float rise, float seed) {
	return base + rise * (sin(x * 2.1 + seed) * 0.6 + sin(x * 4.3 + seed * 2.7) * 0.28);
}

float towers(float x, float base, float rise, float seed) {
	float slot = floor(x * 8.0 + seed);
	float tall = speck(vec2(slot, seed));
	float top = base + rise * (tall * 1.9 - 0.45);
	// Some have a step in the roof, some an aerial.
	float across = abs(fract(x * 8.0 + seed) - 0.5);
	top -= step(0.3, across) * step(0.55, tall) * 0.028;
	return top + step(across, 0.025) * step(0.78, tall) * 0.07;
}

// Lit office windows, a few of them dark.
vec3 windows(vec3 paint, vec2 at, float top, float seed) {
	vec2 grid = vec2((at.x * 8.0 + seed) * 4.0, at.y * 34.0);
	vec2 pane = abs(fract(grid) - 0.5);
	float lit = step(0.52, speck(floor(grid) + seed)) * step(at.y, top - 0.045);
	float side = fract(at.x * 8.0 + seed);
	lit *= step(0.12, side) * step(side, 0.88) * step(pane.x, 0.22) * step(pane.y, 0.27);
	return mix(paint, vec3(1.0, 0.86, 0.45), lit * 0.62);
}

vec3 ground(vec3 sky, vec2 at, float top, vec3 paint, float soft) {
	float gap = top - at.y;
	vec3 body = mix(paint * 1.12, paint * 0.72, clamp(gap * 1.8, 0.0, 1.0));
	body = mix(paint * 0.38, body, smoothstep(0.007 - soft, 0.007 + soft, gap));
	return mix(sky, body, smoothstep(-soft, soft, gap));
}

// A puffy cloud: a few circles joined over a flat bottom.
vec2 cloud(vec2 at, vec2 spot, float size) {
	vec2 p = (at - spot) / size;
	float gap = length(p - vec2(0.0, 0.1)) - 0.42;
	gap = min(gap, length(p - vec2(-0.45, -0.05)) - 0.28);
	gap = min(gap, length(p - vec2(0.42, -0.02)) - 0.31);
	gap = min(gap, length(p - vec2(-0.78, -0.16)) - 0.17);
	gap = min(gap, length(p - vec2(0.8, -0.14)) - 0.19);
	gap = max(gap, -0.3 - p.y);
	return vec2(gap * size, p.y);
}

void fragment() {
	// x runs across with 0 in the middle, y runs up from the bottom.
	vec2 at = vec2((UV.x - 0.5) * aspect, 1.0 - UV.y);
	vec3 paint = mix(low, high, smoothstep(0.12, 1.0, at.y));
	vec2 out_from = at - vec2(0.0, 0.74);
	float far = length(out_from);
	float turn = atan(out_from.y, out_from.x) + age * 0.05;
	float wave = sin(turn * 14.0);
	float edge = max(14.0 * fwidth(at.y) / max(far, 0.01), 0.02);
	float ray = smoothstep(-edge, edge, wave) * (1.0 - smoothstep(0.75, 1.5, far) * 0.55);
	paint = mix(paint, vec3(1.0), ray * mix(0.17, 0.07, max(city, stars)));
	paint = mix(paint, vec3(1.0, 1.0, 0.9), exp(-far * far * 7.0) * mix(0.6, 0.3, max(city, stars)));
	if (stars > 0.5) {
		vec2 grid = at * 13.0;
		vec2 cell = floor(grid);
		vec2 spot = fract(grid) - 0.5 - (vec2(speck(cell), speck(cell + 7.0)) - 0.5) * 0.6;
		float size = 0.05 + speck(cell + 3.0) * 0.07;
		float blink = 0.65 + 0.35 * sin(age * 2.0 + speck(cell) * 40.0);
		float star = 1.0 - smoothstep(size * 0.4, size, abs(spot.x) + abs(spot.y) + abs(spot.x * spot.y) * 30.0);
		paint = mix(paint, vec3(1.0, 0.95, 0.6), star * blink * step(0.45, speck(cell + 11.0)));
	}
	float soft = max(fwidth(at.y), 0.0015);
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float wide = aspect + 0.8;
		float x = mod(n * 0.83 + 0.1 + age * (0.008 + 0.003 * n), wide) - wide * 0.5;
		vec2 puff = cloud(at, vec2(x, 0.86 - mod(n * 0.37, 0.42)), 0.13 + 0.035 * mod(n * 1.7, 2.0));
		vec3 fluff = mix(mix(low, vec3(1.0), 0.35), vec3(1.0), smoothstep(-0.25, 0.3, puff.y));
		fluff = mix(fluff, low * 0.62, max(city, stars) * 0.75);
		fluff = mix(fluff, mix(high, low, 0.5) * 0.75, smoothstep(-0.007 - soft, -0.007 + soft, puff.x));
		paint = mix(fluff, paint, smoothstep(-soft, soft, puff.x));
	}
	if (city > 0.5) {
		float back = towers(at.x, 0.37, 0.14, 3.0);
		float front = towers(at.x, 0.21, 0.11, 9.4);
		paint = windows(ground(paint, at, back, far_hill, soft), at, back, 3.0);
		paint = windows(ground(paint, at, front, near_hill, soft), at, front, 9.4);
	} else {
		paint = ground(paint, at, hills(at.x * 1.4, 0.34, 0.07, 1.2), far_hill, soft);
		paint = ground(paint, at, hills(at.x * 1.9, 0.2, 0.06, 4.0), near_hill, soft);
	}
	COLOR = vec4(paint, 1.0);
}
