shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled;

// What the camera sees with its nose under the water: far things fade into the water's
// color, light dances on whatever is close, and soft beams come down from the surface.
// It is a card over the whole picture. The part of it above the waterline is left out.

uniform sampler2D ripples : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.35, 0.8, 0.95);
uniform vec3 deep : source_color = vec3(0.05, 0.35, 0.75);
uniform vec3 glow : source_color = vec3(0.9, 1.0, 1.0);
uniform float surface = 0.0;
// How quickly things fade with distance.
uniform float thick = 0.0075;
// For a place that moves past the camera: how far it has come.
uniform vec2 drift_by = vec2(0.0);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float raw = textureLod(depths, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, raw) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw);
#endif
	vec4 seen = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 there = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 way = there - eye;
	float far = length(way);
	way /= max(far, 0.001);
	// The camera's own window is a little in front of it, so the waterline crosses the picture.
	float line = eye.y + way.y * 0.35 / max(dot(way, -INV_VIEW_MATRIX[2].xyz), 0.2) + sin(TIME * 2.0 + SCREEN_UV.x * 9.0) * 0.012;
	if (line > surface) {
		discard;
	}
	if (way.y > 0.001) {
		far = min(far, (surface - eye.y) / way.y);
	}
	float haze = 1.0 - exp(-far * thick);
	float up = smoothstep(-0.7, 0.8, way.y);
	vec3 color = mix(deep, shallow, 0.25 + up * 0.6);

	// Light from the surface, thrown on the sand and on toons.
	vec2 at = (there.xz + drift_by + there.y * 0.4) / 20.0;
	float a = texture(ripples, at + vec2(TIME * 0.016, TIME * 0.011)).r;
	float b = texture(ripples, at * 1.27 - vec2(TIME * 0.013, -TIME * 0.015)).r;
	float dance = smoothstep(0.08, 0.42, min(a, b) + a * b * 0.6) * exp(-far * 0.03) * step(there.y, surface - 0.1);

	// Beams, wide at the bottom, drifting slowly.
	float turn = atan(way.x, way.z);
	float beam = texture(ripples, vec2(turn * 0.8 + TIME * 0.004, 0.31)).g * texture(ripples, vec2(turn * 1.7 - TIME * 0.007, 0.73)).g;
	beam = smoothstep(0.24, 0.5, beam) * smoothstep(-0.5, 0.6, way.y) * smoothstep(4.0, 30.0, far);

	color = mix(color, glow, clamp(beam * 0.35, 0.0, 1.0));
	float cover = clamp(0.08 + haze * 0.92, 0.0, 0.94);
	float light = dance * 0.26;
	// The waterline itself.
	light = max(light, 0.85 * smoothstep(0.03, 0.0, surface - line));
	ALBEDO = mix(color, glow, light / max(light + cover, 0.001));
	ALPHA = clamp(cover + light * (1.0 - cover), 0.0, 1.0);
}
