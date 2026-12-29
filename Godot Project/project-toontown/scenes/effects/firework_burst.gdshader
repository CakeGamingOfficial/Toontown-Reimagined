shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// One firework burst. Every spark is a quad whose whole flight is worked out here from the
// burst's age, so a burst is one draw and costs the processor nothing.
// VERTEX is the way a spark flies. UV is the corner of its quad.
// COLOR is a random number, how long it lasts, how much second color, and its size.
uniform float age = 0.0;
uniform float radius = 40.0;
uniform float life = 2.0;
uniform float drag = 2.4;
uniform float fall = 7.0;
uniform float streak = 0.12;
uniform float size = 1.25;
uniform float twinkle = 0.5;
uniform float swirl = 0.0;
uniform vec3 first : source_color = vec3(1.0);
uniform vec3 second : source_color = vec3(1.0);

varying vec3 tint;
varying float glow;

vec3 flight(vec3 way, float seed, float t) {
	float out_far = (1.0 - exp(-drag * t)) / (1.0 - exp(-drag * life));
	vec3 at = way * radius * out_far;
	at.y -= 0.5 * fall * t * t;
	at += swirl * t * vec3(sin(t * 9.0 + seed * 40.0), cos(t * 8.0 + seed * 71.0), sin(t * 7.0 + seed * 23.0));
	return at;
}

void vertex() {
	float mine = age / (life * COLOR.g);
	float t = max(age, 0.0);
	vec3 head = (MODELVIEW_MATRIX * vec4(flight(VERTEX, COLOR.r, t), 1.0)).xyz;
	vec3 tail = (MODELVIEW_MATRIX * vec4(flight(VERTEX, COLOR.r, max(t - streak, 0.0)), 1.0)).xyz;
	vec2 along = head.xy - tail.xy;
	float len = length(along);
	along = len > 0.001 ? along / len : vec2(0.0, 1.0);
	// Far away a spark never gets thinner than about a pixel, or it would flicker.
	float wide = max(size * COLOR.a, -head.z * 0.0022) * (1.0 - 0.5 * clamp(mine, 0.0, 1.0));
	vec3 at = mix(tail, head, UV.y);
	at.xy += vec2(-along.y, along.x) * (UV.x * 2.0 - 1.0) * wide;
	at.xy += along * (UV.y * 2.0 - 1.0) * wide;
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
	float flicker = 1.0 - twinkle * smoothstep(0.35, 0.75, mine) * (0.5 + 0.5 * sin(age * (22.0 + COLOR.r * 18.0) + COLOR.r * 60.0));
	glow = (1.0 - smoothstep(0.5, 1.0, mine)) * flicker;
	tint = mix(first, second, clamp(COLOR.b + smoothstep(0.35, 0.8, mine) * 0.6, 0.0, 1.0));
	tint = mix(vec3(1.0), tint, smoothstep(0.0, 0.1, mine));
	if (age < 0.0 || mine >= 1.0) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	float side = abs(UV.x * 2.0 - 1.0);
	float body = pow(1.0 - side, 2.0) * smoothstep(0.0, 0.85, UV.y) * (1.0 - smoothstep(0.88, 1.0, UV.y));
	ALBEDO = mix(tint, vec3(1.0), body * body * 0.3);
	ALPHA = clamp(body * 1.5, 0.0, 1.0) * glow;
}
