// The look every gag shares: soft cartoon light from above the camera's left
// shoulder, a warm edge, and a shine that depends on what the part is made of.
// COLOR is the paint. Its alpha is the finish: 0 matte, 0.35 satin, 0.67 gloss, 1 metal.
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float use_picture = 0.0;
uniform sampler2D bend_points : filter_nearest, repeat_disable;
uniform sampler2D bend_normals : filter_nearest, repeat_disable;
uniform float bends = 0.0;
uniform float bend_frame = 0.0;

// A part that bends keeps one row of points for every frame of its clip.
void gag_bend(vec2 uv2, inout vec3 point, inout vec3 normal) {
	int column = int(uv2.x + 0.5);
	int last = textureSize(bend_points, 0).y - 1;
	float at = clamp(bend_frame, 0.0, float(last));
	int row = int(at);
	int following = min(row + 1, last);
	float part = at - float(row);
	point = mix(texelFetch(bend_points, ivec2(column, row), 0).xyz, texelFetch(bend_points, ivec2(column, following), 0).xyz, part);
	normal = mix(texelFetch(bend_normals, ivec2(column, row), 0).xyz, texelFetch(bend_normals, ivec2(column, following), 0).xyz, part) * 2.0 - 1.0;
}

vec3 gag_light(vec3 paint, float finish, vec3 n, vec3 v, vec3 up) {
	vec3 lamp = normalize(up * 0.85 + vec3(-0.45, 0.10, 0.62));
	float lit = dot(n, lamp);
	float wrap = smoothstep(-0.75, 0.85, lit);
	vec3 shade = paint * mix(vec3(0.44, 0.40, 0.58), vec3(1.08, 1.06, 1.02), wrap);
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float edge = pow(1.0 - facing, 3.0);
	shade += (paint * 0.55 + 0.06) * edge * (0.35 + 0.65 * smoothstep(-0.2, 0.9, dot(n, up)));
	vec3 half_way = normalize(lamp + v);
	float glint = max(dot(n, half_way), 0.0);
	float satin = smoothstep(0.10, 0.36, finish);
	float gloss = smoothstep(0.45, 0.68, finish);
	float metal = smoothstep(0.80, 1.0, finish);
	shade += vec3(0.10) * satin * pow(glint, 14.0);
	shade += vec3(0.75) * gloss * (1.0 - metal) * smoothstep(0.35, 0.75, pow(glint, 70.0));
	if (metal > 0.0) {
		// Metal mirrors a bright sky, a dark line and a warm floor.
		float high = dot(reflect(-v, n), up);
		float band = mix(0.62, 1.30, smoothstep(-0.05, 0.55, high)) - 0.34 * smoothstep(0.16, 0.0, abs(high + 0.05)) + 0.22 * smoothstep(-0.25, -0.8, high);
		vec3 steel = paint * band + vec3(0.65) * smoothstep(0.4, 0.85, pow(glint, 42.0));
		shade = mix(shade, steel, 0.75 * metal);
	}
	return shade;
}
