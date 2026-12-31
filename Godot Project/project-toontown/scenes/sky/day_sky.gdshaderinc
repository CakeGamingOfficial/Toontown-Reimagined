// What the time of day adds to a painted sky: sunrise and sunset colors, stars, the sun and
// the moon. day_cycle.gd sends the colors a few times a second. Shared by both sky shaders.

// How much of the painted sky gives way to these colors. 0 is the sky as it was painted.
uniform float hour_mix = 0.0;
uniform vec3 hour_top : source_color = vec3(0.1, 0.2, 0.6);
uniform vec3 hour_low : source_color = vec3(0.6, 0.8, 1.0);
uniform vec3 hour_cloud : source_color = vec3(1.0);
uniform vec3 hour_land : source_color = vec3(1.0);
uniform float star_glow = 0.0;
uniform sampler2D sun_tex : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D moon_tex : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 sun_way = vec3(0.0, -1.0, 0.0);
uniform vec3 moon_way = vec3(0.0, -1.0, 0.0);
uniform float sun_glow = 0.0;
uniform float moon_glow = 0.0;
uniform vec3 sun_shine : source_color = vec3(1.0, 0.8, 0.4);

vec2 star_dice(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

// One star in some of the squares: a round dot, and four soft points on the big ones.
float star_field(vec2 at, float squares, float share, float big) {
	vec2 cell = floor(at * squares);
	vec2 dice = star_dice(cell);
	if (dice.x > share) {
		return 0.0;
	}
	vec2 more = star_dice(cell + 57.0);
	vec2 off = fract(at * squares) - (0.25 + 0.5 * more);
	float size = mix(0.5, 1.0, dice.y) * big;
	float dot_glow = smoothstep(0.075 * size, 0.02 * size, length(off));
	vec2 thin = abs(off) / size;
	float points = max(0.0, 1.0 - (thin.x * 5.0 + thin.y * 42.0)) + max(0.0, 1.0 - (thin.y * 5.0 + thin.x * 42.0));
	float blink = 0.72 + 0.28 * sin(TIME * (0.7 + more.x * 2.2) + more.y * 40.0);
	return clamp(dot_glow + points * step(1.2, big), 0.0, 1.0) * blink * mix(0.55, 1.0, dice.y);
}

vec3 hour_gradient(float height) {
	float lift = pow(clamp(height, 0.0, 1.0), 0.6);
	return mix(hour_low, hour_top, smoothstep(0.0, 0.82, lift));
}

// A picture facing us in the sky. Bigger near the ground, as the sun and moon look there.
vec4 sky_disc(sampler2D art, vec3 dir, vec3 way, float size) {
	if (dot(dir, way) < 0.8) {
		return vec4(0.0);
	}
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way));
	vec3 up = cross(way, side);
	vec2 at = vec2(-dot(dir, side), -dot(dir, up)) / size;
	if (max(abs(at.x), abs(at.y)) > 1.0) {
		return vec4(0.0);
	}
	return textureLod(art, at * 0.5 + 0.5, 0.0);
}

// Everything behind the clouds.
vec3 hour_heavens(vec3 color, vec3 dir) {
	if (star_glow > 0.001 && dir.y > -0.02) {
		vec2 at = dir.xz / (1.0 + dir.y);
		float stars = star_field(at, 26.0, 0.42, 1.0) + star_field(at + 3.7, 11.0, 0.3, 1.5);
		color += vec3(0.86, 0.91, 1.0) * stars * star_glow * smoothstep(-0.02, 0.22, dir.y);
	}
	if (sun_glow > 0.001) {
		float near = max(dot(dir, sun_way), 0.0);
		color = mix(color, sun_shine, sun_glow * (0.55 * pow(near, 60.0) + 0.28 * pow(near, 7.0)));
		vec4 sun = sky_disc(sun_tex, dir, sun_way, 0.115);
		color = mix(color, sun.rgb, sun.a * sun_glow);
	}
	if (moon_glow > 0.001) {
		float near = max(dot(dir, moon_way), 0.0);
		color += vec3(0.5, 0.6, 0.95) * moon_glow * (0.42 * pow(near, 110.0) + 0.16 * pow(near, 12.0));
		vec4 moon = sky_disc(moon_tex, dir, moon_way, 0.1);
		color = mix(color, moon.rgb, moon.a * moon_glow);
	}
	return color;
}
