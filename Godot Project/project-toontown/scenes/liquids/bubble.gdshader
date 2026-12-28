shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// One rising bubble. INSTANCE_CUSTOM is when it left, how fast it rises, how far up the surface is and a seed.
uniform float now;
varying flat float seed;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	float up = INSTANCE_CUSTOM.y * age;
	float there = step(0.0, age) * step(up, INSTANCE_CUSTOM.z);
	vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	middle += vec3(sin(age * 3.1 + INSTANCE_CUSTOM.w * 9.0) * 0.22, up, cos(age * 2.6 + INSTANCE_CUSTOM.w * 5.0) * 0.22);
	vec3 seen = (VIEW_MATRIX * vec4(middle, 1.0)).xyz;
	float grow = min(age * 5.0, 1.0) * (1.0 + 0.08 * sin(age * 9.0 + INSTANCE_CUSTOM.w * 4.0));
	seen.xy += VERTEX.xy * COLOR.a * there * grow;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	seed = INSTANCE_CUSTOM.w;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p);
	float rim = smoothstep(0.55, 0.88, away) * (1.0 - smoothstep(0.9, 1.0, away));
	float shine = 1.0 - smoothstep(0.14, 0.24, length(p - vec2(-0.36, -0.38)));
	ALBEDO = mix(vec3(0.72, 0.95, 1.0), vec3(1.0), shine);
	ALPHA = clamp(rim * 0.85 + shine + 0.14 * step(away, 0.92), 0.0, 1.0);
}
