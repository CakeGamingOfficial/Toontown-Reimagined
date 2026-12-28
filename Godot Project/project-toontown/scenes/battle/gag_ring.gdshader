shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;

// One hoop of sound, magnet pull or impact, with a pale line inside the color.
uniform vec4 tint = vec4(1.0);
uniform float width = 0.22;
uniform float fade = 1.0;

void fragment() {
	float far = length(UV - vec2(0.5)) * 2.0;
	float soft = max(fwidth(far) * 1.5, 0.012);
	float band = smoothstep(1.0, 1.0 - soft, far) * smoothstep(1.0 - width - soft, 1.0 - width, far);
	float core = smoothstep(1.0 - width * 0.30, 1.0 - width * 0.42, far) * smoothstep(1.0 - width * 0.72, 1.0 - width * 0.60, far);
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.85);
	ALPHA = band * tint.a * fade;
}
