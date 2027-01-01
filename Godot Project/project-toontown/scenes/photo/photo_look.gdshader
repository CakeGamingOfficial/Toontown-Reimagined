shader_type canvas_item;

// The looks of Photo Mode, over everything that has been drawn so far.

uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_nearest;
uniform int look = 0;

void fragment() {
	vec3 c = texture(seen, SCREEN_UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	vec2 off = SCREEN_UV - 0.5;
	float edge = smoothstep(0.35, 0.85, length(off) * 1.15);
	if (look == 1) {
		c = mix(vec3(grey), c, 1.35);
		c = (c - 0.5) * 1.06 + 0.52;
	} else if (look == 2) {
		c = c * vec3(1.1, 1.0, 0.82) + vec3(0.04, 0.015, 0.0);
	} else if (look == 3) {
		c = c * vec3(0.84, 0.97, 1.12) + vec3(0.0, 0.01, 0.03);
	} else if (look == 4) {
		c = mix(vec3(grey), vec3(grey) * vec3(1.12, 0.93, 0.7) + vec3(0.05, 0.03, 0.0), 0.92);
		c *= 1.0 - edge * 0.4;
	} else if (look == 5) {
		c = vec3((grey - 0.5) * 1.15 + 0.5) * (1.0 - edge * 0.35);
	} else if (look == 6) {
		c = mix(vec3(grey), c, 1.4);
		c = floor(c * 6.0 + 0.5) / 6.0;
		vec2 dot_at = fract(FRAGCOORD.xy / 7.0) - 0.5;
		c *= 1.0 - step(length(dot_at), 0.36 * (1.0 - grey)) * 0.16;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
