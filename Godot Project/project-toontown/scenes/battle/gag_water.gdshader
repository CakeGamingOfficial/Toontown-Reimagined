shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque, specular_disabled, ambient_light_disabled, shadows_disabled;

#include "res://scenes/battle/gag_paint.gdshaderinc"

// Water wobbles and streaks of foam run along it.
uniform float flow = 6.0;
varying vec3 inside;

void vertex() {
	inside = VERTEX;
	float along = VERTEX.y + VERTEX.z;
	VERTEX += NORMAL * sin(along * 11.0 - TIME * flow * 2.2) * 0.035 * min(length(VERTEX.xz), 0.4);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 1.7);
	float turn = atan(inside.x, inside.z) * 3.0;
	float along = inside.y + inside.z;
	float foam = smoothstep(0.55, 0.95, sin(along * 13.0 - TIME * flow * 1.6 + sin(turn) * 1.7) * 0.5 + sin(turn * 2.0 + along * 5.0 - TIME * flow) * 0.5 + 0.35);
	float glint = pow(max(dot(n, normalize(normalize(up * 0.85 + vec3(-0.45, 0.1, 0.62)) + v)), 0.0), 40.0);
	vec3 paint = COLOR.rgb * mix(0.72, 1.1, smoothstep(-0.6, 0.8, dot(n, up)));
	ALBEDO = mix(paint, vec3(1.0), clamp(foam * 0.6 + edge * 0.45 + glint, 0.0, 1.0));
	ALPHA = clamp(0.72 + edge * 0.28 + foam * 0.2, 0.0, 1.0);
}
