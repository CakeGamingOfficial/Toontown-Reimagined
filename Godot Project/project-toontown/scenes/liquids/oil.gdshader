shader_type spatial;
render_mode unshaded;

// Nearly black and very shiny, with a slow rainbow sheen where the light slides off.

uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 body : source_color = vec3(0.05, 0.045, 0.075);
uniform vec3 gleam : source_color = vec3(0.8, 0.86, 1.0);
uniform float sheen = 0.4;
uniform float span = 38.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = spot.xz / span;
	float a = texture(ripples, at * 0.8 + vec2(TIME * 0.005, TIME * 0.003)).g;
	float b = texture(ripples, at * 1.1 + vec2(a, -a) * 0.35 - vec2(TIME * 0.004, 0.0)).g;
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float flat_look = 1.0 - clamp(abs(look.y), 0.0, 1.0);
	float phase = b * 11.0 + a * 5.0 + flat_look * 4.0;
	vec3 rainbow = 0.5 + 0.5 * cos(phase + vec3(0.0, 2.1, 4.2));
	float band = smoothstep(0.35, 0.75, a) * smoothstep(0.8, 0.45, b);
	vec3 color = body + rainbow * rainbow * band * sheen * (0.5 + 0.5 * flat_look);
	// Long soft highlights, the way wet paint shines.
	float shine = smoothstep(0.03, 0.0, abs(b - 0.52)) * smoothstep(0.4, 0.7, a);
	color = mix(color, gleam, shine * 0.55 + pow(flat_look, 4.0) * 0.18);
	ALBEDO = color;
	//SHAPE
}
