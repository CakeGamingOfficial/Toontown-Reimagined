shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Lit window glass and lamp bulbs, laid over the wall after the night has turned it dark. The
// picture is clear everywhere else.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform float glow = 0.0;
uniform bool both_sides = true;

void fragment() {
	if (!both_sides && !FRONT_FACING) {
		discard;
	}
	vec4 paint = texture(picture, UV);
	ALBEDO = paint.rgb;
	ALPHA = paint.a * glow;
}
