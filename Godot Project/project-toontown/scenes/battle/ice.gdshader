shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// The Freeze Ray's ice: clear in the middle, white at the edges, with cracks
// inside, frost near the floor and a glint now and then. COLOR holds each cut
// side's own shade, and its alpha is how frosty that corner is.

uniform float clear_part = 0.3;

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * 0.3183 + vec3(0.11, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float cloud(vec3 p) {
	vec3 cell = floor(p);
	vec3 in_cell = fract(p);
	in_cell = in_cell * in_cell * (3.0 - 2.0 * in_cell);
	return mix(
		mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), in_cell.x), mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), in_cell.x), in_cell.y),
		mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), in_cell.x), mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), in_cell.x), in_cell.y),
		in_cell.z);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float veins = cloud(spot * 1.15) * 0.65 + cloud(spot * 2.9) * 0.35;
	float crack = smoothstep(0.022, 0.0, abs(veins - 0.5));
	float frost = clamp(COLOR.a * 1.3 - 0.35 + (cloud(spot * 4.0) - 0.5) * 0.7, 0.0, 1.0);
	float white = clamp(rim * 0.8 + crack * 0.55 + frost, 0.0, 1.0);
	float glint = smoothstep(0.93, 1.0, cloud(spot * 5.0 + VIEW * 3.0)) * (0.5 + 0.5 * sin(TIME * 2.5 + spot.y * 3.0 + spot.x * 5.0));
	ALBEDO = mix(vec3(0.34, 0.72, 0.96) * COLOR.rgb, vec3(0.93, 0.98, 1.0), white);
	EMISSION = ALBEDO * 0.22 + vec3(glint * 0.8);
	ROUGHNESS = mix(0.06, 0.6, frost);
	SPECULAR = 0.8;
	ALPHA = clamp(clear_part + white * 0.6 + glint, 0.0, 0.96);
}
