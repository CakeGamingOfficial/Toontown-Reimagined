shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Water and acid. Shallow water is clear, deep water is colored, and foam gathers
// where the surface really meets the shore, a post or a toon. liquids.gd also makes
// a copy of this without "unshaded" for the places that light their models.

uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.35, 0.8, 0.95);
uniform vec3 deep : source_color = vec3(0.05, 0.35, 0.75);
uniform vec3 glow : source_color = vec3(0.85, 0.98, 1.0);
// How much of the bottom shows through deep water.
uniform float clear = 0.2;
// How many feet down the deep color starts.
uniform float fathom = 7.0;
// Feet across one repeat of the picture.
uniform float span = 36.0;
uniform float speed = 1.0;
// How much color even shallow water has.
uniform float body = 0.47;
// Round bubbles on top, for acid.
uniform float bubbles = 0.0;
// 1 for a pond that is only painted on the ground. Its UV says how far in the shore is.
uniform float painted = 0.0;
// For a place that moves past the camera, like the Ring Game: how far it has come.
uniform vec2 drift_by = vec2(0.0);
// How much foam gathers at the edges. A stream an inch deep would be all foam.
uniform float surf = 1.0;
// What floats on it: a row of the charms picture, or less than 0 for nothing.
uniform sampler2D charms : source_color, filter_linear_mipmap, repeat_disable;
uniform float charm_row = -1.0;
// How far apart they are, and how many of the places have one.
uniform float charm_gap = 9.0;
uniform float charm_share = 0.4;
// 1 paints them in bright colors that change from one to the next.
uniform float charm_paint = 0.0;
// 1 rolling whitecaps, 2 lines of music, 3 broken ice, 4 a night sky.
uniform int pattern = 0;
varying vec3 spot;
varying vec2 afloat;

float chance(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 43.7);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	afloat = spot.xz + drift_by;
}

void fragment() {
	float t = TIME * speed;
	vec2 at = afloat / span;
	float cloud = texture(ripples, at * 0.37 + vec2(t * 0.006, -t * 0.004)).g;
	vec2 bend = vec2(cloud - 0.5, 0.5 - cloud) * 0.22;
	float web = texture(ripples, at + bend + vec2(t * 0.012, t * 0.008)).r;
	float cross_web = texture(ripples, at * 1.31 - bend + vec2(-t * 0.009, t * 0.013)).r;
	float light = smoothstep(0.1, 0.5, min(web, cross_web) + web * cross_web * 0.5);

	float raw = textureLod(depths, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, raw) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw);
#endif
	vec4 behind = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 floor_spot = (INV_VIEW_MATRIX * vec4(behind.xyz / behind.w, 1.0)).xyz;
	float down = abs(spot.y - floor_spot.y);
	down = mix(down, UV.x * 0.32, painted);
	float depth = smoothstep(0.0, fathom, down);

	vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float flat_look = pow(1.0 - clamp(abs(look.y), 0.0, 1.0), 3.0);
	vec3 color = mix(shallow, deep, clamp(depth * 0.85 + (cloud - 0.5) * 0.25, 0.0, 1.0));
	color = mix(color, glow, light * (0.17 - 0.06 * depth));
	color = mix(color, mix(shallow, glow, 0.35), flat_look * 0.45);
	// Little stars that wink on the ripples.
	float wink = texture(ripples, at * 2.3 + vec2(t * 0.01, 0.0)).b * texture(ripples, at * 1.7 - vec2(0.0, t * 0.014)).b;
	color = mix(color, vec3(1.0), smoothstep(0.52, 0.64, wink) * 0.4);

	float here = 1.0;
	if (pattern == 1) {
		float roll = sin(dot(spot.xz, vec2(0.16, 0.1)) + cloud * 7.0 - t * 0.9);
		float crest = smoothstep(0.94, 0.99, roll) * smoothstep(0.47, 0.58, texture(ripples, at * 0.9 + vec2(t * 0.006, 0.0)).g + web * 0.2);
		color = mix(color, glow, crest * 0.4);
		color = mix(color, shallow, smoothstep(0.2, 0.9, roll) * 0.12);
	} else if (pattern == 2) {
		float along = spot.z + sin(spot.x * 0.09 + t * 0.5) * 2.6 + sin(spot.x * 0.031 - t * 0.2) * 3.0;
		float staff = mod(along, 24.0);
		float wide = fwidth(along);
		float line = 1.0 - smoothstep(0.07, 0.1 + wide, abs(fract(staff / 1.7) - 0.5) * 1.7);
		line *= step(staff, 8.5) * (1.0 - smoothstep(0.35, 0.9, wide));
		color = mix(color, 0.62 + 0.38 * cos(floor(along / 24.0) * 2.1 + spot.x * 0.03 + vec3(0.0, 2.1, 4.2)), step(staff, 8.5) * 0.08);
		color = mix(color, glow, line * 0.34);
	} else if (pattern == 3) {
		// Sheets of ice with cold water in the cracks. They hug the shore and hardly move.
		vec2 still = spot.xz / span;
		float sheet = texture(ripples, still * 0.31 + vec2(TIME * 0.0012, 0.0)).g;
		float crack = texture(ripples, still * 0.62).r;
		float thin = texture(ripples, still * 1.9 + 0.37).r;
		here = max(smoothstep(0.24, 0.27, sheet), 1.0 - smoothstep(0.5, 1.6, down + sheet));
		float plate = here * (1.0 - smoothstep(0.62, 0.7, crack));
		float rim = here * smoothstep(0.5, 0.62, crack);
		vec3 ice = mix(vec3(0.63, 0.86, 0.97), vec3(0.93, 0.98, 1.0), smoothstep(0.3, 0.75, texture(ripples, still * 1.3).g));
		ice = mix(ice, vec3(0.5, 0.78, 0.93), smoothstep(0.35, 0.6, thin) * 0.16);
		color = mix(color, mix(ice, vec3(1.0), rim * 0.55), plate * 0.85);
		here = plate;
	} else if (pattern == 4) {
		float swirl = texture(ripples, at * 0.5 + bend + vec2(t * 0.004, 0.0)).g;
		color = mix(color, vec3(0.62, 0.48, 0.9), smoothstep(0.48, 0.72, swirl) * 0.28);
		float far_star = texture(ripples, spot.xz / span * 3.6).b;
		color = mix(color, vec3(1.0, 0.97, 0.85), 0.6 * smoothstep(0.68, 0.8, far_star) * smoothstep(0.42, 0.6, cloud) * (0.5 + 0.5 * sin(t * 2.0 + cloud * 40.0)));
	}

	float charm_here = 0.0;
	if (charm_row >= 0.0) {
		vec2 drift = pattern == 3 ? vec2(0.0) : vec2(t * 0.045, sin(t * 0.13) * 0.25);
		vec2 grid = spot.xz / charm_gap + drift;
		vec2 cell = floor(grid);
		float pick = chance(cell);
		vec2 off = vec2(chance(cell + 17.0), chance(cell + 41.0)) - 0.5;
		float size = mix(0.3, 0.46, chance(cell + 7.0));
		float turn = pattern == 2 ? sin(t * 0.7 + pick * 50.0) * 0.3 : pick * 60.0 + sin(t * 0.35 + pick * 50.0) * (pattern == 3 ? 0.0 : 0.5);
		vec2 q = (fract(grid) - 0.5 - off * 0.26) / size;
		q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
		float step_wide = max(length(dFdx(spot.xz)), length(dFdy(spot.xz))) / (charm_gap * size);
		if (pick < charm_share && max(abs(q.x), abs(q.y)) < 0.47) {
			vec2 slot = vec2(floor(chance(cell + 29.0) * 3.999), charm_row);
			vec4 charm = textureLod(charms, (slot + q + 0.5) / vec2(4.0, 8.0), clamp(log2(step_wide * 128.0) - 0.6, 0.0, 4.0));
			vec3 dye = 0.68 + 0.32 * cos(pick * 90.0 + vec3(0.0, 2.1, 4.2));
			charm.rgb *= mix(vec3(1.0), dye * 1.15, charm_paint);
			if (pattern == 4) {
				charm.rgb *= 0.85 + 0.25 * sin(t * 1.6 + pick * 60.0);
			}
			charm_here = charm.a * smoothstep(0.25, 0.7, down) * smoothstep(0.4, 0.8, here);
			color = mix(color, charm.rgb, charm_here * 0.9);
			if (pattern == 4) {
				// These shine on their own in the dark.
				EMISSION = charm.rgb * charm_here * 0.6;
			}
		}
	}

	if (bubbles > 0.0) {
		float drop = texture(ripples, at * 1.6 + bend * 0.4 + vec2(0.0, t * 0.01)).b;
		float ring = smoothstep(0.34, 0.42, drop) - smoothstep(0.5, 0.62, drop) * 0.75;
		color = mix(color, glow, ring * bubbles * smoothstep(0.42, 0.62, cloud));
	}

	// Two bands of foam: one hugging the edge and one washing in and out.
	float rough = (cross_web * 0.6 + cloud) * 0.45;
	float wash = 0.55 + 0.25 * sin(t * 0.9 + cloud * 7.0);
	float foam = 1.0 - smoothstep(0.16, 0.26, down - rough * 0.35);
	foam = max(foam, 0.28 * (1.0 - smoothstep(0.05, 0.13, abs(down - wash - rough * 0.5))));
	foam *= surf;
	color = mix(color, glow, foam * 0.75);

	// From under the water the surface is a bright, rippling ceiling.
	float cover = mix(body, 1.0 - clear, depth) + light * 0.08 + flat_look * 0.16 + foam * 0.5 + charm_here + (pattern == 3 ? here * 0.45 : 0.0);
	if (CAMERA_POSITION_WORLD.y < spot.y) {
		color = mix(mix(deep, shallow, 0.35 + 0.6 * (1.0 - flat_look)), glow, light * 0.42);
		color = mix(color, deep, charm_here * 0.6);
		cover = 0.6 + light * 0.2;
	}
	ALBEDO = color;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	ALPHA = clamp(mix(1.0, cover, step(0.001, clear)), 0.0, 1.0);
}
