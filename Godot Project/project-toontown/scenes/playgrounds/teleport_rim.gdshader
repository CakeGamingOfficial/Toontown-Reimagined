shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The swirling ring around the teleport hole. The hole itself fills the middle.

const float REACH = 1.34;

void fragment() {
	vec2 spot = (UV - vec2(0.5)) * 2.0 * REACH;
	float away = length(spot);
	float turn = atan(spot.y, spot.x);
	float stripe = smoothstep(-0.25, 0.25, sin(turn * 6.0 + TIME * 7.0 - away * 9.0));
	vec3 paint = mix(vec3(0.36, 0.2, 0.86), vec3(0.24, 0.72, 1.0), stripe);
	float edge = 1.2 + 0.05 * sin(turn * 9.0 - TIME * 9.0);
	paint = mix(paint, vec3(1.0), smoothstep(edge - 0.07, edge - 0.03, away));
	ALBEDO = paint;
	ALPHA = smoothstep(0.9, 0.94, away) * (1.0 - smoothstep(edge - 0.01, edge + 0.02, away));
}
