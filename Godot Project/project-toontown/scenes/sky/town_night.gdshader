shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The light of the hour over the whole town. Most of Toontown is painted without lights, so
// this one sheet over the picture turns the colors instead, and leaves the sky alone. It works
// out where every point is, so the streetlamps can give the color back around themselves.

const int LAMPS = 24;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 tint = vec3(1.0);
// The sky, where it has to go along with clouds that are part of the town.
uniform vec3 heaven = vec3(1.0);
uniform vec3 warm = vec3(1.0, 0.93, 0.74);
uniform int lamp_count = 0;
// Where each lamp is, and how brightly it burns.
uniform vec4 lamps[LAMPS];
uniform float reach = 17.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
	vec3 light = tint;
	if (depth < 0.0000001) {
		// Nothing but sky.
		light = heaven;
	} else if (lamp_count > 0) {
		vec3 at = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
		float lit = 0.0;
		for (int i = 0; i < lamp_count; i++) {
			// The light falls down more than it goes up.
			vec3 way = at - lamps[i].xyz;
			way.y *= way.y < 0.0 ? 0.62 : 1.5;
			float near = 1.0 - clamp(length(way) / reach, 0.0, 1.0);
			lit = max(lit, near * near * (3.0 - 2.0 * near) * lamps[i].w) + 0.25 * min(lit, near * near * lamps[i].w);
		}
		light = mix(tint, max(warm, tint), clamp(lit * 1.25, 0.0, 1.0));
	}
	ALBEDO = light;
}
