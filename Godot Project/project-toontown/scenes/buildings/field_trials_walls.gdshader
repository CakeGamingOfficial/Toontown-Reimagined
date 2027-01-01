shader_type spatial;
// Trial and Error's walls. They thin out where one hides a shrunken Toon.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
// The Toon's place in the world, and how far the walls give way, 0 to 1.
uniform vec3 peek = vec3(0.0, -999.0, 0.0);
uniform float give = 0.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 to_linear(vec3 ink) {
	return mix(pow((ink + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), ink * (1.0 / 12.92), lessThan(ink, vec3(0.04045)));
}

void fragment() {
	vec3 away = spot - peek;
	float near = (1.0 - smoothstep(1.6, 2.8, abs(away.x))) * step(0.0, away.z) * (1.0 - smoothstep(3.0, 4.0, away.z)) * step(0.5, away.y);
	float grain = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y) * 2.0, 4.0) / 4.0;
	if (near * give * 0.9 > grain + 0.05) {
		discard;
	}
	ALBEDO = texture(sheet, UV).rgb * to_linear(COLOR.rgb);
}
