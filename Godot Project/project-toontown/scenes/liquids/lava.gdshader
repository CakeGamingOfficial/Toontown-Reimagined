shader_type spatial;
render_mode unshaded;

// Slow plates of red crust, with the bright melt showing in the cracks between them.

uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 crust : source_color = vec3(0.62, 0.11, 0.03);
uniform vec3 melt : source_color = vec3(1.0, 0.42, 0.04);
uniform vec3 hot : source_color = vec3(1.0, 0.93, 0.4);
uniform float span = 34.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = spot.xz / span;
	float cloud = texture(ripples, at * 0.6 + vec2(TIME * 0.004, TIME * 0.007)).g;
	float swirl = texture(ripples, at * 0.9 - vec2(TIME * 0.006, TIME * 0.003)).g;
	vec2 bend = vec2(cloud, swirl) * 0.3;
	float web = texture(ripples, at + bend + vec2(TIME * 0.006, 0.0)).r;
	float pulse = 0.5 + 0.5 * sin(TIME * 1.1 + cloud * 9.0);
	float heat = web * 0.85 + (swirl - 0.4) * 0.75 + pulse * 0.1;
	vec3 color = mix(crust, melt, smoothstep(0.08, 0.42, heat));
	color = mix(color, hot, smoothstep(0.5, 0.85, heat));
	// Bubbles swell up in the hottest places.
	float drop = texture(ripples, at * 1.9 + bend * 0.5 + vec2(0.0, TIME * 0.008)).b;
	float size = 0.62 - 0.14 * pulse;
	color = mix(color, hot, (smoothstep(size - 0.07, size, drop) - 0.6 * smoothstep(size + 0.05, size + 0.14, drop)) * smoothstep(0.45, 0.65, swirl));
	ALBEDO = color;
}
