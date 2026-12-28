shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Falling water: long streaks that run down and break into foam at the bottom.

uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.45, 0.85, 0.95);
uniform vec3 deep : source_color = vec3(0.1, 0.45, 0.75);
uniform vec3 glow : source_color = vec3(1.0);
uniform float low = 0.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float side = (spot.x + spot.z) / 16.0;
	float up = spot.y / 90.0 + TIME * 0.16;
	float wide = texture(ripples, vec2(side, up)).g;
	float thin = texture(ripples, vec2(side * 2.7 + wide * 0.1, up * 1.6)).g;
	vec3 color = mix(deep, shallow, smoothstep(0.25, 0.7, wide));
	color = mix(color, glow, smoothstep(0.55, 0.72, thin) * 0.75);
	float splash = 1.0 - smoothstep(0.0, 9.0, spot.y - low + thin * 6.0 - 3.0);
	ALBEDO = mix(color, glow, splash * 0.85);
	ALPHA = clamp(0.82 + thin * 0.2, 0.0, 1.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
