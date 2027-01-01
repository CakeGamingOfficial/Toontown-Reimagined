shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// The eyes are pictures on the face. They are pulled a hair towards the camera, so the
// head can't show through them in any pose.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.xyz -= normalize(seen.xyz) * 0.02;
	vec4 nearer = PROJECTION_MATRIX * seen;
	POSITION.z = nearer.z / nearer.w * POSITION.w;
}

void fragment() {
	vec4 dot_of = texture(picture, UV);
	ALBEDO = dot_of.rgb * tint.rgb;
	ALPHA = dot_of.a * tint.a;
}
