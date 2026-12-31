shader_type canvas_item;
// The cartoon circle that closes and opens on the Toon. The rect's own alpha
// says how far it has closed, so anything that fades the rect gets the circle.

uniform vec2 at = vec2(0.5, 0.5);

varying float shut;

void vertex() {
	shut = COLOR.a;
}

void fragment() {
	vec2 shape = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float away = length((SCREEN_UV - at) * shape);
	float reach = length((abs(at - vec2(0.5)) + vec2(0.5)) * shape) + 0.02;
	float hole = reach * (1.0 - shut);
	float dark = smoothstep(hole - 0.008, hole, away) * step(0.001, shut);
	COLOR = vec4(COLOR.rgb, shut > 0.995 ? 1.0 : dark);
}
