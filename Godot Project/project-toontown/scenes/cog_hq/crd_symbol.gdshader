shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// The mark for one paint, so nobody has to tell the colors apart: a triangle
// for red, a circle for yellow and a square for blue.
uniform int kind = 0;
uniform vec3 ink : source_color = vec3(1.0, 0.2, 0.15);
uniform float shown = 1.0;

float shape(vec2 p) {
	if (kind == 1) {
		return length(p) - 0.62;
	}
	if (kind == 2) {
		return max(abs(p.x), abs(p.y)) - 0.56;
	}
	return max(abs(p.x) * 0.866 - p.y * 0.5, p.y) - 0.4;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	if (kind == 0) {
		p.y -= 0.12;
	}
	float edge = shape(p);
	float body = 1.0 - smoothstep(-0.02, 0.02, edge);
	float ring = 1.0 - smoothstep(0.1, 0.15, edge);
	ALBEDO = mix(vec3(1.0), ink, body);
	ALPHA = ring * shown;
}
