shader_type spatial;
render_mode unshaded, cull_disabled;

// A lake cut open and seen from the side, for Treasure Dive. It is brighter near the
// top, with beams of light, and the waterline rolls. The same picture is used twice: behind
// the swimmers it is solid, and in front of them it is only a thin tint.

uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.45, 0.85, 0.98);
uniform vec3 deep : source_color = vec3(0.06, 0.34, 0.76);
uniform vec3 glow : source_color = vec3(0.92, 1.0, 1.0);
uniform float surface = 0.0;
uniform float floor_y = -70.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float down = clamp((surface - spot.y) / (surface - floor_y), 0.0, 1.0);
	vec3 color = mix(shallow, deep, smoothstep(0.0, 1.0, down) * 0.85);
	vec2 at = vec2(spot.x, spot.y * 1.6) / 34.0;
	float a = texture(ripples, at + vec2(TIME * 0.013, TIME * 0.008)).r;
	float b = texture(ripples, at * 1.27 - vec2(TIME * 0.011, -TIME * 0.012)).r;
	float web = smoothstep(0.1, 0.5, min(a, b) + a * b * 0.5) * (1.0 - down);
	// Beams lean a little and get wider and weaker on the way down.
	float lean = (spot.x + (surface - spot.y) * 0.28) / (60.0 + down * 26.0);
	float beam = texture(ripples, vec2(lean + TIME * 0.004, 0.31)).g * texture(ripples, vec2(lean * 2.1 - TIME * 0.006, 0.73)).g;
	beam = smoothstep(0.22, 0.5, beam) * (1.0 - down * 0.85);
	float under = surface - spot.y + sin(spot.x * 0.35 + TIME * 1.6) * 0.18 + sin(spot.x * 0.13 - TIME) * 0.22;
	float line = smoothstep(0.75, 0.35, under);
	color = mix(color, glow, clamp(web * 0.16 + beam * 0.32 + line * 0.8, 0.0, 1.0));
	ALBEDO = color;
	//FRONT
}
