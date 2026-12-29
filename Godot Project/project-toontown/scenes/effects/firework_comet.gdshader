shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// A shell on its way up and the sparks it sheds. VERTEX is which way a shed spark drifts.
// COLOR is when it leaves the shell, whether it is the shell itself, a random number, and size.
uniform float age = 0.0;
uniform float burn = 1.5;
uniform float linger = 0.6;
uniform vec3 speed = vec3(0.0, 60.0, 0.0);
uniform float pull = 32.0;
uniform float eased = 0.0;
uniform float size = 0.8;
uniform vec3 first : source_color = vec3(1.0);
uniform vec3 second : source_color = vec3(1.0);

varying vec3 tint;
varying float glow;

vec3 path(float t) {
	float part = clamp(t / burn, 0.0, 1.0);
	vec3 thrown = speed * t - vec3(0.0, 0.5 * pull * t * t, 0.0);
	return mix(thrown, speed * burn * smoothstep(0.0, 1.0, part), eased);
}

void vertex() {
	bool shell = COLOR.g > 0.5;
	float left = shell ? age : COLOR.r * burn;
	float since = age - left;
	float mine = shell ? 0.0 : since / (linger * (0.5 + COLOR.b * 0.5));
	vec3 at = path(clamp(left, 0.0, burn)) + VERTEX * since * 3.0 - vec3(0.0, 3.0 * since * since, 0.0);
	vec3 seen = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
	float wide = max(size * COLOR.a, -seen.z * 0.0022) * (1.0 - 0.6 * clamp(mine, 0.0, 1.0));
	seen.xy += (UV * 2.0 - 1.0) * wide;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	glow = shell ? 1.0 : (1.0 - mine) * (0.65 + 0.35 * sin(age * 30.0 + COLOR.b * 50.0));
	tint = shell ? vec3(1.0) : mix(first, second, clamp(mine + COLOR.b * 0.3, 0.0, 1.0));
	if (age < left || mine >= 1.0 || (shell && age >= burn)) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float body = pow(max(1.0 - far, 0.0), 1.7);
	ALBEDO = mix(tint, vec3(1.0), body * body * 0.6);
	ALPHA = clamp(body * 1.4, 0.0, 1.0) * glow;
}
