shader_type spatial;
render_mode unshaded, cull_disabled;

// One thrown drop. INSTANCE_CUSTOM is its speed and when it left. The color's alpha is its size.
// It falls back to the surface it came from and is gone there.
uniform float now;
uniform float gravity = 42.0;
varying flat vec4 tint;

void vertex() {
	float age = now - INSTANCE_CUSTOM.w;
	vec3 moved = INSTANCE_CUSTOM.xyz * age - vec3(0.0, 0.5 * gravity * age * age, 0.0);
	float there = step(0.0, age) * step(-0.15, moved.y) * step(age, 3.0);
	vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + moved;
	vec3 seen = (VIEW_MATRIX * vec4(middle, 1.0)).xyz;
	// Fast drops stretch along the way they fly.
	vec2 way = (VIEW_MATRIX * vec4(INSTANCE_CUSTOM.xyz - vec3(0.0, gravity * age, 0.0), 0.0)).xy;
	float quick = clamp(length(way) / 26.0, 0.0, 0.8);
	vec2 along = normalize(way + vec2(0.0001, 0.0));
	vec2 corner = VERTEX.xy * COLOR.a * there * vec2(1.0 - quick * 0.35, 1.0 + quick);
	seen.xy += corner.x * vec2(along.y, -along.x) + corner.y * along;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	tint = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p);
	if (away > 1.0) {
		discard;
	}
	vec3 color = mix(tint.rgb, tint.rgb * 0.62, smoothstep(0.55, 0.95, away));
	ALBEDO = mix(color, vec3(1.0), 1.0 - smoothstep(0.2, 0.32, length(p - vec2(-0.3, -0.32))));
}
