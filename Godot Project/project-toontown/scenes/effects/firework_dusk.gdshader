shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

// Night over the whole view during a firework show. It is drawn after the world and before the
// fireworks, so they stay bright. Most of Toontown is painted without lights, so dimming the
// lights alone would leave the buildings in full daylight.
uniform vec3 tint = vec3(1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	ALBEDO = tint;
}
