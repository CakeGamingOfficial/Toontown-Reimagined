shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A doodle's fur. The world is not lit, so the soft light from above, the cool shade
// underneath and the pale rim are all worked out here from the smooth normals.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float gloss = 0.0;

varying vec3 facing;

void vertex() {
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 see = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// Both sides of an ear or a feather are drawn.
	n = dot(n, see) < 0.0 ? -n : n;
	vec3 coat = texture(picture, UV).rgb * tint.rgb;
	float light = dot(n, normalize(vec3(0.35, 0.85, 0.4))) * 0.5 + 0.5;
	// Shade keeps its color instead of going gray.
	vec3 shade = coat * mix(vec3(0.62, 0.64, 0.8), coat, 0.3);
	vec3 lit = mix(shade, coat, smoothstep(0.02, 0.62, light));
	lit += coat * 0.07 * smoothstep(0.7, 1.0, light);
	float rim = pow(1.0 - clamp(dot(n, see), 0.0, 1.0), 3.0);
	lit += (coat * 0.5 + 0.12) * rim * smoothstep(0.35, 0.9, light) * 0.55;
	vec3 half_way = normalize(see + normalize(vec3(0.35, 0.85, 0.4)));
	lit += vec3(gloss) * pow(clamp(dot(n, half_way), 0.0, 1.0), 40.0);
	ALBEDO = clamp(lit, 0.0, 1.0);
}
