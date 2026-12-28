shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;

// A flat star, heart, note or drop that always faces the camera and may spin.
void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	float turn = INSTANCE_CUSTOM.x;
	VERTEX.xy = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * wide, INV_VIEW_MATRIX[1] * wide, INV_VIEW_MATRIX[2] * wide, MODEL_MATRIX[3]);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
