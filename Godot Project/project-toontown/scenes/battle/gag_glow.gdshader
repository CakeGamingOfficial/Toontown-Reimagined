shader_type spatial;
render_mode unshaded, cull_disabled, specular_disabled, ambient_light_disabled;

// Flames, lamps, lightning and spirals give their own light.
void fragment() {
	ALBEDO = COLOR.rgb;
}
