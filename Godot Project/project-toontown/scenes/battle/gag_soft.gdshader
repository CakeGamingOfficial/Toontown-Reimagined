shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;

// The soft shadow under a gag that stands on the ground.
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = COLOR.a;
}
