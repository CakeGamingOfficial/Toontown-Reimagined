shader_type spatial;
render_mode unshaded, cull_disabled, specular_disabled, ambient_light_disabled;

#include "res://scenes/battle/gag_paint.gdshaderinc"

void vertex() {
	if (bends > 0.5) {
		gag_bend(UV2, VERTEX, NORMAL);
	}
}

void fragment() {
	vec3 paint = COLOR.rgb;
	float finish = COLOR.a;
	if (use_picture > 0.5) {
		vec4 print = texture(picture, UV);
		if (print.a < 0.5) {
			discard;
		}
		paint = print.rgb;
		finish = 0.35;
	}
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = gag_light(paint * tint.rgb, finish, normalize(NORMAL), normalize(VIEW), up);
}
