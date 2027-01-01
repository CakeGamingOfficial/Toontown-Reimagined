shader_type canvas_item;
// The dark of Lights Out: a sheet over the picture with soft holes where things glow.

// Each is a place on the screen, how far it reaches in screen heights, and how bright it is.
uniform vec4 spots[24];
uniform vec3 inks[24];
uniform int count = 0;
uniform float shape = 1.7778;
uniform float thick = 0.0;

void fragment() {
	float seen = 0.0;
	vec3 glow = vec3(0.01, 0.015, 0.06);
	for (int i = 0; i < count; i++) {
		vec2 away = (SCREEN_UV - spots[i].xy) * vec2(shape, 1.0);
		float part = (1.0 - smoothstep(0.45, 1.0, length(away) / spots[i].z)) * spots[i].w;
		seen = max(seen, part);
		glow += inks[i] * part;
	}
	COLOR = vec4(glow, (0.93 - seen * 0.93) * thick);
}
