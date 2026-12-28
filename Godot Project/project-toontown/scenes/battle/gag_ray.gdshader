shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;

// A beam in one see-through color: bright down the middle, soft at the edge, with
// light running along it. It hides nothing, so a thin beam inside a wide one shows.
uniform vec4 tint : source_color = vec4(1.0);
varying float along;

void vertex() {
	along = VERTEX.z;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float bright = max(tint.r, max(tint.g, tint.b));
	float pulse = 0.5 + 0.5 * sin(along * 26.0 - TIME * 30.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), bright * (0.6 * smoothstep(0.9, 1.0, facing) + 0.12 * pulse * facing));
	ALPHA = clamp(tint.a * 1.4 * mix(facing, 1.0, 1.0 - bright) * pow(facing, 1.0 + 1.6 * bright), 0.0, 1.0);
}
