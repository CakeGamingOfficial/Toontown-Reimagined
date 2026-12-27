shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// A see-through ball: clear in the middle and bright around the edge, like a bubble.
uniform vec4 color : source_color = vec4(1.0);
uniform float body = 0.42;

void fragment() {
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 1.6);
	ALBEDO = mix(color.rgb, vec3(1.0), 0.25 + rim * 0.35);
	ALPHA = clamp(body + rim * 0.75, 0.0, 0.95);
}
