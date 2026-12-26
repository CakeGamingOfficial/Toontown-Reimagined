shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, specular_disabled, ambient_light_disabled;

// The blue light round a blueprint Cog: its own shape, a little bigger, seen from behind.
uniform float pose_blend = 0.0;
uniform float drawn = 1000.0;
uniform float shown = 1.0;
uniform float grow = 0.14;
varying float up;

void vertex() {
	if (pose_blend > 0.001) {
		VERTEX = mix(VERTEX, CUSTOM0.xyz, pose_blend);
		NORMAL = normalize(mix(NORMAL, TANGENT.xyz, pose_blend));
	}
	VERTEX += NORMAL * grow;
	up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - NODE_POSITION_WORLD.y;
}

void fragment() {
	if (up > drawn) {
		discard;
	}
	ALBEDO = vec3(0.04, 0.35, 1.0) * smoothstep(0.0, 0.8, abs(dot(normalize(NORMAL), normalize(VIEW)))) * 0.6 * shown;
}
