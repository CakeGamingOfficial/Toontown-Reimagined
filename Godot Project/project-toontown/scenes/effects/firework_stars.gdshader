shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Night stars behind a firework show. VERTEX is the way to a star, COLOR.r a random number
// and COLOR.g its size. They stay with the camera, so nobody can walk up to one.
uniform float shown = 0.0;

varying float glow;

void vertex() {
	vec3 at = (VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + VERTEX * 1500.0, 1.0)).xyz;
	at.xy += (UV * 2.0 - 1.0) * mix(3.0, 8.0, COLOR.g);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
	glow = shown * mix(0.35, 0.9, COLOR.g) * (0.8 + 0.2 * sin(TIME * (0.8 + COLOR.r * 2.0) + COLOR.r * 40.0));
}

void fragment() {
	float body = pow(max(1.0 - length(UV * 2.0 - 1.0), 0.0), 1.6);
	ALBEDO = vec3(0.86, 0.92, 1.0);
	ALPHA = body * glow;
}
