shader_type canvas_item;
// A round picture in a chunky gold frame, cut from the Shticker Book's map.
render_mode unshaded;

uniform sampler2D map : filter_linear;
uniform vec2 middle = vec2(0.5);
uniform vec2 reach = vec2(0.12);
uniform vec3 haze = vec3(0.68, 0.9, 1.0);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float soft = max(fwidth(far), 0.002);
	vec4 seen = textureLod(map, middle + at / 0.86 * reach, 0.0);
	vec3 paint = mix(haze, seen.rgb, seen.a);
	paint *= 1.0 - smoothstep(0.62, 0.88, far) * 0.3;
	float shine = 0.5 - 0.5 * dot(normalize(at + vec2(0.0001)), vec2(0.5, 0.86));
	float bevel = 1.0 - abs(far - 0.905) / 0.05;
	vec3 gold = mix(vec3(0.86, 0.5, 0.05), vec3(1.0, 0.9, 0.35), clamp(shine * 0.75 + bevel * 0.3, 0.0, 1.0));
	vec3 ink = vec3(0.25, 0.12, 0.02);
	paint = mix(paint, ink, smoothstep(0.84 - soft, 0.84 + soft, far));
	paint = mix(paint, gold, smoothstep(0.858 - soft, 0.858 + soft, far));
	paint = mix(paint, ink, smoothstep(0.958 - soft, 0.958 + soft, far));
	COLOR = vec4(paint, 1.0 - smoothstep(0.985 - soft * 2.0, 0.985, far));
}
