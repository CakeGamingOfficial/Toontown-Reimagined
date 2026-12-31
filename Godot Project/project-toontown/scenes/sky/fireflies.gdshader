shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Fireflies over the grass on a warm night. They fill a box that goes along with the Toon,
// but each one keeps its own spot in the world until the Toon has left it behind.
uniform vec3 middle;
uniform float glow = 0.0;
const float WIDE = 56.0;

varying float bright;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	float t = TIME * (0.25 + seed.x * 0.3) + seed.y * 60.0;
	vec3 spot = seed * WIDE + vec3(sin(t) + sin(t * 0.43 + 2.0), 0.0, cos(t * 0.8) + sin(t * 0.37)) * 2.2;
	spot.xz = middle.xz + mod(spot.xz - middle.xz, vec2(WIDE)) - WIDE * 0.5;
	spot.y = middle.y + 0.8 + seed.y * 5.5 + sin(t * 1.3) * 0.7;
	float away = distance(spot.xz, middle.xz) / (WIDE * 0.5);
	vec4 at = VIEW_MATRIX * vec4(spot, 1.0);
	at.xy += VERTEX.xy * 1.15;
	POSITION = PROJECTION_MATRIX * at;
	float blink = smoothstep(0.1, 0.8, sin(TIME * (0.9 + seed.z) + seed.x * 50.0));
	bright = glow * blink * (1.0 - smoothstep(0.7, 1.0, away)) * smoothstep(6.0, 15.0, -at.z);
}

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	float body = pow(max(1.0 - away, 0.0), 3.0) + 0.9 * smoothstep(0.24, 0.12, away);
	ALBEDO = vec3(0.86, 1.0, 0.36) * body * bright;
}
