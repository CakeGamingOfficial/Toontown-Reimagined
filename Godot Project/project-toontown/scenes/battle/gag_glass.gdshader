shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque, specular_disabled, ambient_light_disabled, shadows_disabled;

#include "res://scenes/battle/gag_paint.gdshaderinc"

// Clear glass: see-through in the middle, bright round the edge.
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 1.6);
	float glint = pow(max(dot(n, normalize(normalize(up * 0.85 + vec3(-0.45, 0.1, 0.62)) + v)), 0.0), 60.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), clamp(edge * 0.6 + glint, 0.0, 1.0));
	ALPHA = clamp(0.16 + edge * 0.62 + glint, 0.0, 1.0);
}
