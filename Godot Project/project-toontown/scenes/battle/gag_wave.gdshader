shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_opaque, specular_disabled, ambient_light_disabled, shadows_disabled;

// A wave or a pool in one see-through color. White paint, such as foam, stays white.
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float foam = smoothstep(0.86, 0.97, min(COLOR.r, min(COLOR.g, COLOR.b)));
	vec3 sea = tint.rgb * mix(0.62, 1.12, smoothstep(-0.7, 0.8, dot(n, up))) + vec3(0.25) * pow(1.0 - facing, 2.5);
	ALBEDO = mix(sea, vec3(1.0), foam * 0.8);
	ALPHA = clamp(tint.a * 1.25 + foam * 0.25, 0.0, 1.0);
}
