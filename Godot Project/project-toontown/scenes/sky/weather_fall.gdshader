shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

// Raindrops or snowflakes in a box around the camera. Every one has a place of its own in a box
// that repeats forever, so walking through them works and nothing has to be moved by the game.

uniform vec3 box = vec3(40.0, 24.0, 40.0);
uniform vec3 fall = vec3(1.6, -30.0, 0.8);
uniform vec4 tint : source_color = vec4(0.84, 0.92, 1.0, 0.55);
// How wide and long one is.
uniform vec2 size = vec2(0.02, 0.9);
uniform bool flake = false;
uniform float much = 1.0;

varying float seen;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec3 way = fall * (0.8 + 0.4 * dice.w);
	vec3 at = dice.xyz * box + way * TIME;
	if (flake) {
		at.x += sin(TIME * (0.6 + dice.y) + dice.w * 40.0) * 0.9;
		at.z += cos(TIME * (0.5 + dice.x) + dice.w * 70.0) * 0.9;
	}
	vec3 off = mod(at - CAMERA_POSITION_WORLD, box) - box * 0.5;
	vec3 spot = CAMERA_POSITION_WORLD + off;
	float far = length(off.xz) / (box.x * 0.5);
	seen = smoothstep(1.0, 0.7, far) * smoothstep(0.6, 2.2, length(off)) * step(fract(dice.w * 37.0), much);
	vec4 view = VIEW_MATRIX * vec4(spot, 1.0);
	if (flake) {
		float big = size.x * (0.6 + 0.8 * dice.z);
		view.xy += VERTEX.xy * big;
	} else {
		vec3 along = normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz);
		vec3 side = normalize(cross(along, normalize(view.xyz)));
		view.xyz += along * VERTEX.y * size.y + side * VERTEX.x * size.x * (1.0 + 0.08 * length(off));
	}
	if (seen < 0.01) {
		view = vec4(0.0, 0.0, 10.0, 1.0);
	}
	VERTEX = view.xyz;
}

void fragment() {
	float shape = flake ? smoothstep(0.5, 0.12, length(UV - 0.5)) : (1.0 - abs(UV.x - 0.5) * 2.0) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.8, UV.y);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * shape * seen;
}
