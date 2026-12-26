shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

// The Chief Research Director's shield: a colored bubble with a blueprint grid.
// It splits along the edges of its panes as the cracks add up.
uniform vec3 ink : source_color = vec3(1.0, 0.2, 0.15);
uniform float cracked : hint_range(0.0, 1.0) = 0.0;
uniform float shown : hint_range(0.0, 1.0) = 1.0;
uniform float flash = 0.0;
varying vec3 at;

vec3 scatter(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	vec3 spot = normalize(at);
	vec3 p = spot * 2.6;
	vec3 cell = floor(p);
	float one = 9.0;
	float two = 9.0;
	float dice = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 near = cell + vec3(float(x), float(y), float(z));
				vec3 seed = scatter(near);
				float far = distance(p, near + seed);
				if (far < one) {
					two = one;
					one = far;
					dice = seed.x;
				} else if (far < two) {
					two = far;
				}
			}
		}
	}
	float split = (1.0 - smoothstep(0.02, 0.09, two - one)) * smoothstep(0.0, 0.12, cracked - dice * 0.8);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	vec2 turn = vec2(atan(spot.x, spot.z) / 6.2831853 * 24.0, asin(clamp(spot.y, -1.0, 1.0)) / 3.14159265 * 14.0);
	vec2 line = abs(fract(turn) - 0.5);
	float grid = smoothstep(0.455, 0.49, max(line.x, line.y));
	ALBEDO = mix(ink, vec3(1.0), clamp(split + flash * 0.7 + rim * 0.25, 0.0, 1.0));
	ALPHA = clamp(0.2 + rim * 0.55 + grid * 0.2 + split * 0.8 + flash * 0.4, 0.0, 0.95) * shown;
}
