shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded;

// The Acorn Acres geyser. The mesh is one unit wide and tall. This gives it its real height,
// so it can grow and sink without its water stretching.
// UV2.x is 0 on the column and 1 on the crown, where VERTEX already holds feet.

uniform sampler2D water : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.45, 0.85, 0.98);
uniform vec3 deep : source_color = vec3(0.14, 0.55, 0.88);
uniform float tall = 0.0;
varying float up;
varying float crown;
varying vec2 flat_at;

float girth(float y) {
	float foot = 1.5 * exp(-y * 0.55);
	return 2.5 + foot + 1.7 * smoothstep(0.55, 1.0, y / max(tall, 1.0));
}

void vertex() {
	crown = UV2.x;
	float open = smoothstep(0.0, 9.0, tall);
	float y = VERTEX.y * tall;
	float wide = girth(y);
	if (crown > 0.5) {
		y = tall + VERTEX.y * open;
		wide = mix(girth(tall) * 0.6, 1.0, open);
	}
	float turn = atan(VERTEX.z, VERTEX.x);
	float wave = sin(turn * 3.0 + y * 0.5 - TIME * 9.0) * 0.13 + sin(turn * 5.0 - y * 0.35 - TIME * 13.0) * 0.08;
	vec2 out_way = VERTEX.xz * wide;
	out_way += normalize(VERTEX.xz + vec2(0.0001)) * wave * step(0.01, length(VERTEX.xz));
	VERTEX = vec3(out_way.x, y + wave * crown, out_way.y);
	if (crown > 0.5) {
		// Lumps of foam that boil on top and hang unevenly over the edge.
		float lump = sin(turn * 4.0 + TIME * 2.3) * sin(length(VERTEX.xz) * 1.1 - TIME * 4.0);
		VERTEX.y += lump * 0.32 * open * smoothstep(0.0, 0.3, UV2.y);
		VERTEX.y -= (0.5 + 0.5 * sin(turn * 7.0 + TIME * 1.7)) * 1.1 * open * smoothstep(0.6, 1.0, UV2.y);
	}
	up = y;
	flat_at = VERTEX.xz;
}

void fragment() {
	// Rushing up the column, spilling over the crown.
	float along = crown > 0.5 ? UV.y * 0.5 - TIME * 0.9 : up / 22.0 - TIME * -1.5;
	vec3 streak = texture(water, vec2(UV.x * 3.0, along)).rgb;
	float fine = texture(water, vec2(UV.x * 5.0 + 0.3, along * 1.7)).r;
	float light = clamp((streak.r - 0.55) * 2.6, 0.0, 1.0);
	vec3 color = mix(deep, shallow, light);
	color = mix(color, vec3(1.0), smoothstep(0.80, 0.92, fine) * 0.85);
	float foot = 1.0 - smoothstep(0.0, 3.4, up + fine * 2.0 - 1.0);
	color = mix(color, vec3(0.96, 1.0, 1.0), max(foot, smoothstep(tall - 5.0, tall, up) * 0.6 * (1.0 - crown)) * (0.6 + fine * 0.4));
	if (crown > 0.5) {
		// Foam in soft cells that drift outward, thinning to streaks where it falls.
		vec2 drift = normalize(flat_at + vec2(0.001)) * fract(TIME * 0.5);
		float a = texture(ripples, (flat_at - drift * 5.0) / 13.0).g;
		float b = texture(ripples, (flat_at - normalize(flat_at + vec2(0.001)) * fract(TIME * 0.5 + 0.5) * 5.0) / 13.0 + 0.37).g;
		float cells = mix(a, b, abs(fract(TIME * 0.5) * 2.0 - 1.0));
		vec3 foam = mix(vec3(0.56, 0.84, 0.97), vec3(0.97, 1.0, 1.0), smoothstep(0.22, 0.74, cells));
		color = mix(foam, mix(color, vec3(1.0), 0.25), smoothstep(0.45, 0.85, UV2.y));
	}
	ALBEDO = color;
	// The crown's edge breaks up into drops.
	float torn = crown > 0.5 ? 1.0 - smoothstep(0.75, 1.0, UV2.y + fine * 0.35 - 0.2) : 1.0;
	float solid = crown > 0.5 ? mix(1.0, 0.93, smoothstep(0.4, 0.7, UV2.y)) : 0.93;
	// Water right in front of the view would hide the toon, so it clears.
	ALPHA = clamp(solid * torn, 0.0, 1.0) * smoothstep(0.0, 1.0, tall) * smoothstep(9.0, 17.0, length(VERTEX));
}
