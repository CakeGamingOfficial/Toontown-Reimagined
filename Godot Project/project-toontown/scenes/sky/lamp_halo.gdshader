shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// A soft ball of light around a lamp. It always faces the camera.
uniform float glow = 0.0;

varying float bright;

void vertex() {
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float size = length(MODEL_MATRIX[0].xyz);
	// A little toward us, so the lamp's own picture does not cut it in half.
	at.xyz -= normalize(at.xyz) * min(size * 0.4, length(at.xyz) * 0.3);
	at.xy += VERTEX.xy * 2.0 * size;
	POSITION = PROJECTION_MATRIX * at;
	bright = glow * INSTANCE_CUSTOM.x;
}

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	float body = pow(max(1.0 - away, 0.0), 2.2);
	ALBEDO = vec3(1.0, 0.8, 0.42) * body * bright * 0.62;
}
