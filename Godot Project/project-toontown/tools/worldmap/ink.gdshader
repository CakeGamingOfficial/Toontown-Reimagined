shader_type canvas_item;
// Brush strokes and thick, uneven ink lines over the pictures that toon.gdshader makes.
render_mode unshaded, blend_disabled;

uniform sampler2D lit : filter_linear;
uniform sampler2D plain : filter_linear;
uniform sampler2D facing : filter_linear;
uniform float line = 5.0;
uniform float side = 1024.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// The calmest of four corners: flat dabs of paint with firm edges.
vec4 dab(vec2 uv) {
	vec4 best = texture(lit, uv); float calm = 99.0;
	for (int corner = 0; corner < 4; corner++) {
		vec2 way = vec2(corner % 2 == 0 ? 1.0 : -1.0, corner < 2 ? 1.0 : -1.0);
		vec4 sum = vec4(0.0); vec3 squares = vec3(0.0);
		for (int i = 0; i < 4; i++) { for (int j = 0; j < 4; j++) {
			vec4 c = texture(lit, uv + way * vec2(float(i), float(j)) * 1.7 / side); sum += c; squares += c.rgb * c.rgb;
		} }
		sum /= 16.0; squares = squares / 16.0 - sum.rgb * sum.rgb; float rough = squares.r + squares.g + squares.b;
		if (rough < calm) { calm = rough; best = sum; }
	}
	return best;
}
float edge(vec2 uv, float wide) {
	float most = 0.0; vec4 f0 = texture(facing, uv); vec4 p0 = texture(plain, uv);
	for (int k = 0; k < 8; k++) {
		vec2 o = vec2(cos(float(k) * 0.7854), sin(float(k) * 0.7854)) * wide / side;
		vec4 f = texture(facing, uv + o); vec4 p = texture(plain, uv + o);
		most = max(most, smoothstep(0.022, 0.045, abs(f.b - f0.b)));
		most = max(most, smoothstep(0.30, 0.44, distance(f.xy, f0.xy)) * 0.9);
		most = max(most, smoothstep(0.20, 0.34, distance(p.rgb, p0.rgb)) * 0.9);
	}
	return most * step(0.5, p0.a);
}
void fragment() {
	vec2 uv = UV + (vec2(noise(UV * 13.0), noise(UV * 13.0 + 31.0)) - 0.5) * 0.013 + (vec2(noise(UV * 45.0), noise(UV * 45.0 + 9.0)) - 0.5) * 0.0035;
	float press = mix(0.55, 1.25, noise(UV * 17.0 + 5.0));
	vec4 paint = dab(uv);
	float solid = texture(lit, uv).a;
	float near = solid;
	for (int k = 0; k < 16; k++) {
		vec2 o = vec2(cos(float(k) * 0.3927), sin(float(k) * 0.3927)) * line * 1.35 * press / side;
		near = max(near, texture(lit, uv + o).a);
	}
	vec3 color = paint.rgb / max(paint.a, 0.001);
	float dry = noise(vec2(UV.x * 160.0 + UV.y * 60.0, UV.y * 34.0 - UV.x * 20.0));
	color *= 0.965 + 0.07 * dry;
	vec3 ink = vec3(0.11, 0.07, 0.14);
	color = mix(color, ink, edge(uv, line * 0.5 * press));
	color = mix(ink, color, smoothstep(0.35, 0.65, solid));
	COLOR = vec4(color, smoothstep(0.3, 0.7, near));
}
