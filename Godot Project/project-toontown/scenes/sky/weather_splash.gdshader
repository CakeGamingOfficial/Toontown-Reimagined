shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

// The little rings where raindrops land. weather_show.gd says where and when each one began.

uniform float now = 0.0;
uniform vec4 tint : source_color = vec4(0.9, 0.96, 1.0, 0.55);

varying float age;

void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / 0.38;
	VERTEX.xz *= age < 0.0 || age > 1.0 ? 0.0 : 0.3 + 0.7 * age;
}

void fragment() {
	float from = length(UV - 0.5) * 2.0;
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(0.62, 0.82, from) * smoothstep(1.0, 0.86, from) * clamp(1.0 - age, 0.0, 1.0);
}
