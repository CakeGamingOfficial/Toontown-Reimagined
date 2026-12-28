shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix;

// One spreading ripple. INSTANCE_CUSTOM is when it began, how wide it gets, how long it lasts and a seed.
uniform float now;
varying flat vec3 tint;
varying flat vec2 life;

void vertex() {
	float age = clamp((now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.z, 0.01), 0.0, 1.0);
	life = vec2(age, INSTANCE_CUSTOM.w);
	tint = COLOR.rgb;
	VERTEX *= INSTANCE_CUSTOM.y * step(0.0001, 1.0 - age) * step(INSTANCE_CUSTOM.x, now);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p) + sin(atan(p.y, p.x) * 5.0 + life.y * 6.0) * 0.012;
	float at = 0.12 + 0.82 * (1.0 - pow(1.0 - life.x, 2.2));
	float thick = mix(0.13, 0.035, life.x);
	float line = 1.0 - smoothstep(thick * 0.55, thick, abs(away - at));
	line = max(line, 0.55 * (1.0 - smoothstep(thick * 0.4, thick * 0.8, abs(away - at * 0.62))));
	ALBEDO = tint;
	ALPHA = line * (1.0 - life.x) * 0.9;
}
