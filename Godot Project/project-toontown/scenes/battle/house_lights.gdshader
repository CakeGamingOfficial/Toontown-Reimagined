shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Turns the lights down in the Critic's theater. It is one sheet over the whole picture that
// works out where every point is in the room. The floor in the middle and the
// scoreboard stay bright. Name tags are drawn after it, so they stay bright too.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 middle;
uniform float down : hint_range(0.0, 1.0) = 0.0;
// How much of the floor is lit, and one spotlight: where it points, and how wide it is.
uniform float stage = 1.0;
uniform vec4 beam = vec4(0.0);
// When he is beaten every light goes out, and each Toon gets a spotlight of its own: where the
// Toon stands, and how wide the light is there.
uniform float black : hint_range(0.0, 1.0) = 0.0;
uniform vec4 spots[4];
uniform vec3 dark : source_color = vec3(0.5, 0.44, 0.7);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float near(vec3 at, vec3 spot, float inside, float outside) {
	return 1.0 - smoothstep(inside, outside, distance(at, spot));
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz - middle;
	float lit = (1.0 - smoothstep(15.0, 21.0, length(at.xz))) * stage;
	lit = max(lit, near(at, beam.xyz, beam.w * 0.86, beam.w + 0.01));
	lit = max(lit, near(at, vec3(0.0, 22.0, -34.0), 10.0, 14.0));
	lit = max(lit, near(at, vec3(0.0, 6.0, -36.0), 8.0, 13.0));
	lit *= 1.0 - black;
	for (int i = 0; i < 4; i++) {
		if (spots[i].w > 0.0 && at.y < spots[i].y + 11.0) {
			lit = max(lit, 1.0 - smoothstep(spots[i].w * 0.8, spots[i].w, distance(at.xz, spots[i].xz)));
		}
	}
	// The front of the audience still gets a little light from the floor.
	vec3 low = dark * (1.0 + 0.25 * (1.0 - smoothstep(18.0, 36.0, length(at)))) * (1.0 - black * 0.93);
	ALBEDO = mix(vec3(1.0), mix(low, vec3(1.0), lit), down);
}
