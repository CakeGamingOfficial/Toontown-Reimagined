shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The same as night_glow, for a street whose pictures are layers of one texture. The vertices
// say which layer they use, and rows says which lit picture goes with it.
uniform sampler2DArray pictures : source_color, filter_linear_mipmap, repeat_enable;
uniform int rows[64];
uniform float glow = 0.0;
uniform bool both_sides = true;

varying flat float layer;

void vertex() {
	layer = UV2.x;
}

void fragment() {
	if (!both_sides && !FRONT_FACING) {
		discard;
	}
	int pick = int(layer + 0.5);
	int row = pick < 64 ? rows[pick] : -1;
	if (row < 0) {
		discard;
	}
	vec4 paint = texture(pictures, vec3(UV, float(row)));
	ALBEDO = paint.rgb;
	ALPHA = paint.a * glow;
}
