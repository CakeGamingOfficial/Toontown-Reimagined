shader_type spatial;
render_mode unshaded;

// The putting table and its balls. They carry their own light, since the courses are dark.
uniform vec4 color : source_color = vec4(1.0);
uniform float gloss = 0.5;
uniform float glow = 0.0;
uniform bool dimples = false;
uniform bool rainbow = false;
uniform bool grass = false;

varying vec3 spot;
varying vec3 out_way;
varying vec3 world_way;

void vertex() {
	spot = VERTEX;
	out_way = NORMAL;
	world_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// How far this point of a ball is from the middle of the nearest dimple, with the dimples
// spread evenly along a spiral.
float dimple(vec3 p, float count) {
	const float PHI = 1.6180339887;
	float angle = min(atan(p.y, p.x), PI);
	float k = max(2.0, floor(log(count * PI * sqrt(5.0) * max(1.0 - p.z * p.z, 0.0001)) / log(PHI * PHI)));
	float fk = pow(PHI, k) / sqrt(5.0);
	vec2 f = vec2(round(fk), round(fk * PHI));
	vec2 ka = 2.0 * f / count;
	vec2 kb = TAU * (fract((f + 1.0) * (PHI - 1.0)) - (PHI - 1.0));
	mat2 back = mat2(vec2(ka.y, -ka.x), vec2(kb.y, -kb.x)) / (ka.y * kb.x - ka.x * kb.y);
	vec2 cell = floor(back * vec2(angle, p.z - 1.0 + 1.0 / count));
	float near = 8.0;
	for (int s = 0; s < 4; s++) {
		float i = clamp(dot(f, cell + vec2(float(s % 2), float(s / 2))), 0.0, count - 1.0);
		float turn = TAU * fract(i * PHI);
		float z = 1.0 - (2.0 * i + 1.0) / count;
		float r = sqrt(max(1.0 - z * z, 0.0));
		near = min(near, distance(p, vec3(cos(turn) * r, sin(turn) * r, z)));
	}
	return near;
}

float speck(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 base = color.rgb;
	vec3 lamp = normalize(vec3(-0.35, 0.85, 0.4));
	vec3 way = normalize(world_way);
	if (rainbow) {
		vec3 p = normalize(out_way);
		float hue = fract(atan(p.x, p.z) / TAU + p.y * 0.35 + TIME * 0.15);
		base = clamp(abs(mod(hue * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0) * 0.85 + 0.15;
	}
	if (grass) {
		vec2 mown = floor(spot.xz / 2.1);
		base *= mix(0.86, 1.1, mod(mown.x + mown.y, 2.0));
		base *= 0.93 + 0.14 * speck(floor(spot.xz * vec2(26.0, 9.0)));
	}
	if (dimples) {
		float d = dimple(normalize(out_way), 120.0);
		base *= mix(0.86, 1.0, smoothstep(0.05, 0.095, d));
		base += 0.07 * smoothstep(0.085, 0.1, d) * (1.0 - smoothstep(0.1, 0.12, d));
	}
	float light = 0.5 + 0.55 * max(dot(way, lamp), 0.0);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float shine = pow(max(dot(way, normalize(lamp + eye)), 0.0), 42.0);
	float rim = pow(1.0 - max(dot(way, eye), 0.0), 3.0);
	ALBEDO = base * (grass ? 0.95 : light) + gloss * shine * vec3(1.0) + gloss * rim * base * 0.5 + color.rgb * glow;
}
