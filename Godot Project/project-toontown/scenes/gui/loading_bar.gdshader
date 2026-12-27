shader_type canvas_item;
// A fat rounded bar that fills with moving stripes in the logo's yellow and orange.
render_mode unshaded;

uniform float ratio = 0.0;
uniform float shape = 16.0;
uniform float age = 0.0;

float pill(vec2 at, vec2 half_size) {
	vec2 gap = abs(at) - half_size + half_size.y;
	return length(max(gap, vec2(0.0))) + min(max(gap.x, gap.y), 0.0) - half_size.y;
}

void fragment() {
	// One unit is half the bar's height.
	vec2 at = (UV * 2.0 - 1.0) * vec2(shape, 1.0);
	float soft = max(fwidth(at.y), 0.01);
	float rim = pill(at, vec2(shape, 1.0));
	float inside = pill(at, vec2(shape - 0.24, 0.76));
	vec3 paint = mix(vec3(1.0, 0.86, 0.3), vec3(0.95, 0.6, 0.1), UV.y);
	paint = mix(paint, vec3(0.3, 0.14, 0.02), smoothstep(-0.12 - soft, -0.12 + soft, rim));
	vec3 empty = mix(vec3(0.1, 0.13, 0.3), vec3(0.2, 0.26, 0.5), UV.y);
	float stripe = sin((at.x + at.y * 0.9 - age * 1.6) * 2.4);
	vec3 candy = mix(vec3(1.0, 0.52, 0.08), vec3(1.0, 0.85, 0.16), smoothstep(-0.12, 0.12, stripe));
	candy = mix(candy, vec3(1.0), smoothstep(0.32, 0.0, abs(at.y + 0.38)) * 0.45);
	candy *= 1.0 - smoothstep(0.2, 0.8, at.y) * 0.25;
	float tip = mix(-shape + 0.24, shape - 0.24, ratio);
	vec3 fill = mix(candy, empty, smoothstep(-soft, soft, at.x - tip));
	// A dark line keeps the yellow stripes apart from the gold rim.
	fill = mix(fill, vec3(0.3, 0.14, 0.02), smoothstep(-0.1 - soft, -0.1 + soft, inside));
	paint = mix(fill, paint, smoothstep(-soft, soft, inside));
	COLOR = vec4(paint, 1.0 - smoothstep(-soft, 0.0, rim));
}
