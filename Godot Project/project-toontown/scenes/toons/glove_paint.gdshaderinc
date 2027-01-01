// Custom gloves. Every shader of the Toon's body includes this, and glove is 0 for all the
// other parts and for Classic gloves, which are drawn the way they always were.
uniform float glove = 0.0;
uniform vec4 glove_trim : source_color = vec4(1.0);
// Red takes the main color, green the trim, and blue the effect. Black keeps the picture's own.
uniform sampler2D glove_mask : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D glove_emblem : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float glove_has_emblem = 0.0;
// 0 none, 1 shine, 2 sparkle, 3 glow.
uniform float glove_effect = 0.0;

float glove_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

// One glint in each little square of the picture. It comes and goes, and it moves on as the hand turns.
float glove_sparkle(vec2 uv, vec2 wide, vec3 n) {
	vec2 at = uv * vec2(14.0, 28.0);
	vec2 cell = floor(at);
	float own = glove_hash(cell);
	vec2 middle = vec2(0.3) + 0.4 * vec2(glove_hash(cell + 17.0), glove_hash(cell + 43.0));
	vec2 off = abs(at - cell - middle);
	float star = clamp(1.0 - length(off) * 3.2, 0.0, 1.0) + 0.6 * clamp(1.0 - (off.x * off.y * 220.0 + max(off.x, off.y) * 2.6), 0.0, 1.0);
	float lit = smoothstep(0.62, 1.0, sin(TAU * (own + TIME * 0.3 + dot(n, vec3(1.1, 1.7, 0.9)))));
	// From far off the squares are smaller than a pixel and would only flicker.
	float tiny = smoothstep(0.5, 1.1, max(wide.x * 14.0, wide.y * 28.0));
	return mix(star * lit, 0.05, tiny);
}

// main is the main color, tint is effect_tint, and point, n and v are VERTEX, NORMAL and VIEW.
vec3 glove_fill(vec3 paint, vec3 main, vec4 tint, vec2 uv, vec3 point, vec3 n, vec3 v) {
	vec3 mask = texture(glove_mask, uv).rgb;
	vec3 color = paint * (vec3(1.0) + mask.r * (main - 1.0) + mask.g * (glove_trim.rgb - 1.0));
	vec2 across = dFdx(uv);
	vec2 down = dFdy(uv);
	if (glove_has_emblem > 0.5) {
		// One picture covers both hands, so it lies mirrored on half of what shows. The emblem is
		// turned over there. Its palm and back halves turn about the middles of their own boxes.
		float turned = (across.x * down.y - across.y * down.x) * dot(cross(dFdx(point), dFdy(point)), v);
		float over = step(0.0, turned);
		float fold = uv.y < 0.5 ? 0.6484375 : 1.6875;
		vec2 at = vec2(uv.x, mix(uv.y, fold - uv.y, over));
		vec2 way = vec2(1.0, 1.0 - 2.0 * over);
		vec4 badge = textureGrad(glove_emblem, at, across * way, down * way);
		color = mix(color, badge.rgb, badge.a);
	}
	if (glove_effect > 2.5) {
		// As bright as this color gets.
		float most = max(max(color.r, color.g), color.b);
		vec3 bright = min(color / max(most, 0.2), vec3(1.0));
		color = mix(color, mix(bright, vec3(1.0), 0.12), mask.b * (0.85 + 0.15 * sin(TIME * 2.2)));
	} else if (glove_effect > 1.5) {
		color += vec3(mask.b * glove_sparkle(uv, abs(across) + abs(down), n));
	} else if (glove_effect > 0.5) {
		// A highlight that slides as the hand turns, a light edge, and now and then a gleam across.
		float toward = dot(n, normalize(vec3(-0.30, 0.50, 0.81)));
		float spot = 0.22 * smoothstep(0.70, 1.0, toward) + 0.40 * smoothstep(0.93, 1.0, toward);
		float rim = 0.18 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
		float gleam = 0.35 * smoothstep(0.10, 0.0, abs(uv.x + 0.6 * fract(uv.y * 2.0) + 0.3 * toward - fract(TIME * 0.22) * 5.0 + 0.4));
		color += mask.b * (spot + rim + gleam) * mix(vec3(1.0), color, 0.5);
	}
	// A cheesy effect or a dye takes all of it: only the light and dark of the picture stay.
	return mix(min(color, vec3(1.0)), tint.rgb * dot(paint, vec3(0.2126, 0.7152, 0.0722)), tint.a);
}
