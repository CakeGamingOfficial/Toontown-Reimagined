shader_type canvas_item;
// The painted ground, sky and water under the map. Every area washes its own color into the land around it.
render_mode unshaded;

uniform vec4 areas[32];
uniform vec4 grounds[32];
uniform int area_count = 0;
uniform vec4 waters[32];
uniform float depths[32];
uniform int water_count = 0;
uniform vec2 sheet = vec2(1600.0, 1200.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15; }
float meet(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25;
}
float shore(vec2 p) {
	float d = 9999.0;
	for (int i = 0; i < water_count; i++) {
		vec2 a = waters[i].xy; vec2 along = waters[i].zw - a;
		d = meet(d, length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0)) - depths[i], 22.0);
	}
	return d + (noise(p / 34.0) - 0.5) * 16.0 + (noise(p / 13.0) - 0.5) * 5.0;
}
void fragment() {
	vec2 p = UV * sheet;
	vec3 ink = vec3(0.11, 0.07, 0.14);
	// Soft washes that run into each other.
	vec2 q = p + (vec2(cloud(p / 90.0), cloud(p / 90.0 + 9.0)) - 0.5) * 190.0;
	vec3 sum = vec3(0.0); float all = 0.0; float gloom = 0.0; float haze = 0.0;
	for (int i = 0; i < area_count; i++) {
		float d = max(length((q - areas[i].xy) * vec2(1.0, 1.15)) / areas[i].z, 0.35);
		float w = pow(d, -4.5); sum += grounds[i].rgb * w; all += w;
		if (areas[i].w > 0.5) { gloom = max(gloom, 1.0 - smoothstep(0.7, 1.45, d)); }
	}
	vec3 paint = sum / max(all, 1e-9);
	// Meadow green shows through wherever no area is close.
	paint = mix(mix(paint, vec3(0.5, 0.79, 0.34), 0.45), paint, smoothstep(0.35, 1.6, all));
	float wash = cloud(p / 75.0 + 20.0);
	paint *= 0.88 + 0.26 * smoothstep(0.25, 0.75, wash);
	paint = mix(paint, paint * vec3(0.72, 0.7, 0.86), smoothstep(0.56, 0.72, cloud(p / 120.0 + 60.0)) * 0.5);
	paint = mix(paint, paint * vec3(0.5, 0.47, 0.58), gloom * (0.55 + 0.45 * cloud(p / 40.0)));
	// The sky along the top: night over Dreamland, a bright morning over The Brrrgh.
	float day = smoothstep(560.0, 900.0, p.x + (cloud(p / 80.0) - 0.5) * 160.0);
	float horizon = 150.0 + 26.0 * sin(p.x / 97.0) + 18.0 * sin(p.x / 41.0 + 2.0) + (noise(vec2(p.x / 26.0, 3.0)) - 0.5) * 12.0;
	vec3 night = mix(vec3(0.2, 0.13, 0.42), vec3(0.52, 0.38, 0.78), smoothstep(0.0, 170.0, p.y));
	night = mix(night, vec3(0.66, 0.52, 0.9), smoothstep(0.5, 0.56, cloud(p / vec2(95.0, 52.0))) * 0.6);
	vec3 morning = mix(vec3(0.12, 0.62, 0.93), vec3(0.62, 0.9, 1.0), smoothstep(0.0, 170.0, p.y));
	vec2 sun = p - vec2(1302.0, 92.0); float turn = atan(sun.y, sun.x); float far = length(sun);
	float rays = smoothstep(0.1, 0.5, sin(turn * 14.0 + noise(vec2(turn * 3.0, 1.0)) * 2.0)) * (1.0 - smoothstep(60.0, 260.0, far));
	morning = mix(morning, vec3(1.0, 0.97, 0.72), rays * 0.55 + (1.0 - smoothstep(30.0, 130.0, far)) * 0.75);
	morning = mix(morning, vec3(1.0), smoothstep(0.55, 0.62, cloud(p / vec2(120.0, 50.0) + 33.0)) * 0.75);
	vec3 sky = mix(night, morning, day);
	vec2 cell = floor(p / 46.0); vec2 star = p - (cell + 0.2 + 0.6 * vec2(hash(cell), hash(cell + 5.0))) * 46.0;
	sky = mix(sky, vec3(1.0, 0.95, 0.6), step(0.6, hash(cell + 11.0)) * (1.0 - smoothstep(1.5, 3.5, abs(star.x) + abs(star.y))) * (1.0 - day));
	float disc = far + 2.5 * sin(turn * 3.0);
	sky = mix(vec3(1.0, 0.8, 0.16) + vec3(0.0, 0.14, 0.2) * smoothstep(10.0, -20.0, sun.x + sun.y), sky, smoothstep(33.0, 34.0, disc));
	sky = mix(ink, sky, smoothstep(1.4, 2.6, abs(disc - 34.0)));
	paint = mix(paint, mix(paint, vec3(0.93, 0.97, 1.0), 0.45), 1.0 - smoothstep(horizon, horizon + 70.0, p.y));
	paint = mix(sky, paint, smoothstep(horizon - 1.0, horizon + 1.0, p.y));
	paint = mix(ink, paint, smoothstep(1.2, 2.6, abs(p.y - horizon)));
	// Water with a sandy lip and a few wave marks.
	float d = shore(p);
	vec3 sea = mix(vec3(0.13, 0.5, 0.83), vec3(0.42, 0.8, 0.95), smoothstep(-42.0, -4.0, d + (noise(p / 22.0) - 0.5) * 14.0));
	sea *= 0.94 + 0.12 * noise(vec2(p.x / 60.0, p.y / 9.0));
	vec2 grid = vec2(70.0, 34.0); vec2 box = floor(p / grid); vec2 o = p - (box + 0.5) * grid - (vec2(hash(box + 3.0), hash(box + 7.0)) - 0.5) * vec2(26.0, 12.0);
	float arc = abs(length(vec2(abs(o.x) - 8.0, o.y)) - 8.0);
	sea = mix(sea, vec3(0.9, 0.98, 1.0), step(o.y, 0.0) * step(0.4, hash(box)) * (1.0 - smoothstep(1.0, 2.2, arc)) * smoothstep(-14.0, -24.0, d));
	paint = mix(mix(paint, vec3(0.95, 0.85, 0.58), 0.75), paint, smoothstep(6.0, 12.0, d + (noise(p / 11.0) - 0.5) * 5.0));
	paint = mix(sea, paint, smoothstep(-1.0, 1.0, d));
	paint = mix(ink, paint, smoothstep(1.2, 2.6, abs(d)));
	// Brush strokes and paper.
	vec2 lean = vec2(p.x * 0.94 + p.y * 0.34, p.y * 0.94 - p.x * 0.34);
	paint *= 0.955 + 0.09 * noise(vec2(lean.x / 34.0, lean.y / 3.6)) * 1.0;
	paint *= 0.975 + 0.05 * hash(floor(p * 1.0));
	COLOR = vec4(clamp(paint, 0.0, 1.0), 1.0);
}
