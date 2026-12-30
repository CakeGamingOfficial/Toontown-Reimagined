shader_type canvas_item;
// One painted place, cut out of the map with soft edges, so it can swell under the mouse.
render_mode unshaded;

uniform sampler2D map : source_color, filter_linear_mipmap;
uniform vec2 corner = vec2(0.0);
uniform vec2 span = vec2(0.2);
uniform float light = 0.0;

void fragment() {
	vec4 paint = texture(map, corner + UV * span);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.14), min(UV, 1.0 - UV));
	COLOR = vec4(paint.rgb * (1.0 + 0.14 * light), paint.a * edge.x * edge.y * clamp(light * 3.0, 0.0, 1.0));
}
