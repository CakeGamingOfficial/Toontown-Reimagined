shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Where the fish are: a dark pool with a bright rim and three fish going round in it.
// A bob that lands a little way outside the rim still catches something.

// How wide the card is and how far the rim is from its middle. fishing_spots.gd draws the
// whole picture at 0.7 of these.
uniform float wide = 8.0;
uniform float reach = 2.5;
instance uniform float seed = 0.0;

float fish(vec2 p, float turn, float wag) {
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	p.y += sin(p.x * 3.0 - wag) * 0.09 * smoothstep(0.5, -0.9, p.x);
	float body = length(p / vec2(0.62, 0.27)) - 1.0;
	float back = -p.x - 0.5;
	float tail = max(max(abs(p.y) - back * 0.75 - 0.05, -back), back - 0.42);
	return 1.0 - smoothstep(-0.02, 0.05, min(body * 0.3, tail));
}

void fragment() {
	vec2 p = (UV - 0.5) * wide;
	float away = length(p);
	float t = TIME + seed * 30.0;
	float bumpy = away + sin(atan(p.y, p.x) * 7.0 + t * 1.3) * 0.05;
	float inside = 1.0 - smoothstep(reach - 0.12, reach, bumpy);
	vec3 color = mix(vec3(0.02, 0.10, 0.27), vec3(0.05, 0.26, 0.48), smoothstep(0.3, reach, away));
	float cover = inside * 0.72;
	for (int i = 0; i < 3; i++) {
		float way = i == 1 ? -1.0 : 1.0;
		float turn = way * t * (0.75 + 0.12 * float(i)) + float(i) * 2.2 + seed * 6.0;
		vec2 at = vec2(cos(turn), sin(turn)) * (i == 1 ? 0.75 : 1.6);
		float shape = fish((p - at) / (i == 1 ? 0.85 : 1.0), turn + way * 1.5708, t * 9.0 + float(i));
		vec3 dye = i == 0 ? vec3(1.0, 0.42, 0.08) : (i == 1 ? vec3(1.0, 0.74, 0.12) : vec3(1.0, 0.36, 0.45));
		color = mix(color, dye, shape);
		cover = max(cover, shape * inside * 0.96);
	}
	// The rim breathes, and rings roll away from it.
	float beat = 0.5 + 0.5 * sin(t * 2.6);
	float rim = 1.0 - smoothstep(0.08, 0.17 + beat * 0.07, abs(bumpy - reach));
	float roll = fract(t * 0.45);
	float ring = (1.0 - smoothstep(0.04, 0.12, abs(bumpy - reach - roll * 1.3))) * (1.0 - roll);
	float light = max(rim, ring * 0.8);
	color = mix(color, mix(vec3(1.0), vec3(1.0, 0.96, 0.62), beat), light);
	ALBEDO = color;
	ALPHA = max(cover, light * 0.95) * (1.0 - smoothstep(wide * 0.46, wide * 0.5, away));
}
