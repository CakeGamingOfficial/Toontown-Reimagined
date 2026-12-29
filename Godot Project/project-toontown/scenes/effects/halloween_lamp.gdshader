shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Laid over a streetlight after the Halloween tint, adding back what the tint took away.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 shade : source_color = vec4(1.0);
uniform vec3 lost = vec3(0.0);

void fragment() {
	vec4 paint = texture(picture, UV) * shade;
	ALBEDO = paint.rgb * COLOR.rgb * lost;
	ALPHA = step(0.5, paint.a);
}
