shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The Night Auditor's room with the lights off. It is one sheet over the whole picture that
// works out where every point is in the room. The desk lamp stays on, the machine glows a
// little, and there is enough light on the floor to see who is fighting. Name tags and
// everything else that is see-through are drawn after it, so they stay bright.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 middle;
uniform float down : hint_range(0.0, 1.0) = 0.0;
uniform vec3 lamp = vec3(-24.4, 7.0, -20.8);
uniform vec3 machine = vec3(24.2, 6.0, -18.4);
uniform vec3 dark : source_color = vec3(0.17, 0.2, 0.42);
uniform vec3 floor_light : source_color = vec3(0.5, 0.56, 0.86);
uniform vec3 lamp_light : source_color = vec3(1.0, 0.93, 0.68);
uniform vec3 machine_light : source_color = vec3(0.62, 0.9, 0.7);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz - middle;
	vec3 light = mix(floor_light, dark, smoothstep(9.0, 23.0, length(at.xz)));
	light = mix(light, machine_light, (1.0 - smoothstep(3.0, 11.0, distance(at, machine))) * 0.75);
	light = mix(light, lamp_light, 1.0 - smoothstep(4.0, 13.0, distance(at, lamp)));
	ALBEDO = mix(vec3(1.0), light, down);
}
