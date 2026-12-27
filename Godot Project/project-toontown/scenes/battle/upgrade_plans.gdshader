shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// The blueprint that climbs up a Cog while it is being upgraded.
uniform float tall = 6.0;
uniform float reach = 0.0;
uniform float flash = 0.0;
varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

float line(float at, float gap, float thick) {
	float off = abs(fract(at / gap + 0.5) - 0.5) * gap;
	return 1.0 - smoothstep(thick, thick + fwidth(at) * 1.5, off);
}

void fragment() {
	float high = spot.y + tall * 0.5;
	float round = atan(spot.x, spot.z) / TAU * 16.0;
	float top = reach * tall;
	if (high > top) {
		discard;
	}
	float step_up = tall / 14.0;
	float grid = max(line(high, step_up, step_up * 0.035), line(round, 1.0, 0.03) * step(0.35, fract(high / step_up * 1.5 - TIME * 1.2)));
	float edge = 1.0 - smoothstep(0.0, tall * 0.03, top - high);
	float glow = (1.0 - smoothstep(0.0, tall * 0.25, top - high)) * 0.25;
	ALBEDO = mix(vec3(0.25, 0.78, 1.0), vec3(1.0), max(edge * 0.8, flash));
	ALPHA = clamp(max(max(grid * 0.85, edge), glow + 0.08) + flash * 0.6, 0.0, 1.0);
}
