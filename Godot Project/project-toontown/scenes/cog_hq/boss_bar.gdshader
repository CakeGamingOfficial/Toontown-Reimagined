shader_type canvas_item;

// The boss's health bar: a bolted metal frame with a gear at each end and a
// shiny tube of color between them. Everything is measured in pixels.

uniform vec2 area = vec2(800.0, 100.0);
uniform vec2 bar = vec2(300.0, 20.0);
uniform float gear = 30.0;
uniform float fill = 1.0;
uniform float trail = 1.0;
uniform float spin = 0.0;
uniform float flash = 0.0;
uniform float alarm = 0.0;
uniform vec3 tone = vec3(0.3, 0.8, 0.3);
uniform vec3 metal = vec3(0.4, 0.6, 0.4);

const vec3 INK = vec3(0.09, 0.07, 0.11);

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float cover(float d) {
	return clamp(0.5 - d, 0.0, 1.0);
}

vec4 over(vec4 under, vec3 color, float a) {
	float whole = a + under.a * (1.0 - a);
	return vec4((color * a + under.rgb * under.a * (1.0 - a)) / max(whole, 0.0001), whole);
}

// y runs from -1 at the top to 1 at the bottom.
vec3 plate(float y) {
	vec3 c = mix(metal * 1.35 + 0.05, metal * 0.5, smoothstep(-1.0, 1.0, y));
	return c + 0.14 * smoothstep(0.3, 0.0, abs(y + 0.72));
}

vec4 cog(vec4 c, vec2 p, float turn) {
	float r = length(p);
	float a = atan(p.y, p.x) + turn;
	float line = gear * 0.1;
	float edge = mix(gear * 0.77, gear, smoothstep(-0.35, 0.35, cos(a * 8.0)));
	float d = (r - edge) * 0.8;
	c = over(c, INK, cover(d - line));
	c = over(c, plate(p.y / gear), cover(d));
	c = over(c, INK, cover(r - gear * 0.56) * 0.55);
	c = over(c, plate(-p.y / gear * 1.3), cover(r - gear * 0.5));
	// Four holes, so that the turning shows.
	float q = mod(a, 1.5708) - 0.7854;
	vec2 h = r * vec2(cos(q), sin(q)) - vec2(gear * 0.33, 0.0);
	c = over(c, INK, cover(length(h) - gear * 0.095));
	c = over(c, INK, cover(r - gear * 0.17));
	c = over(c, mix(vec3(0.98, 0.86, 0.45), vec3(0.72, 0.48, 0.14), smoothstep(-0.12, 0.12, p.y / gear)), cover(r - gear * 0.11));
	return c;
}

void fragment() {
	vec2 p = (UV - 0.5) * area;
	float h = bar.y;
	float line = max(h * 0.13, 1.5);
	float rim = h * 0.34;
	float d = box(p, bar, h * 0.55);
	vec4 c = vec4(0.0);

	// A soft shadow, and a red glow around it when he is nearly beaten.
	c = over(c, INK, 0.35 * smoothstep(h * 0.55, 0.0, box(p - vec2(0.0, h * 0.22), bar, h * 0.55)));
	c = over(c, vec3(1.0, 0.16, 0.1), alarm * 0.75 * smoothstep(h * 0.7, 0.0, d - line));
	c = over(c, INK, cover(d - line));
	c = over(c, plate(p.y / h), cover(d));

	// The tube.
	float well = d + rim;
	c = over(c, INK, cover(well));
	float inside = well + line * 0.8;
	float room = bar.x - gear * 0.82;
	float across = (p.x + room) / (2.0 * room);
	float px = 1.0 / (2.0 * room);
	float y = p.y / (h - rim - line * 0.8);
	c = over(c, mix(vec3(0.1, 0.09, 0.14), vec3(0.23, 0.21, 0.29), smoothstep(-1.0, 1.0, y)), cover(inside));
	float pale = clamp((trail - across) / px + 0.5, 0.0, 1.0) * step(0.0005, trail);
	c = over(c, mix(vec3(1.0, 0.97, 0.86), vec3(0.9, 0.74, 0.5), smoothstep(-0.4, 1.0, y)), cover(inside) * pale);
	float full = clamp((fill - across) / px + 0.5, 0.0, 1.0) * step(0.0005, fill);
	vec3 paint = mix(tone * 1.12 + 0.05, tone * 0.55, smoothstep(-0.25, 1.0, y));
	paint = mix(paint, vec3(1.0), 0.6 * smoothstep(0.24, 0.1, abs(y + 0.56)));
	paint += tone * 0.25 * smoothstep(0.3, 0.0, abs(y - 0.82));
	paint = mix(paint, vec3(1.0), smoothstep(h * 0.16, 0.0, (fill - across) / px) * 0.45);
	paint = mix(paint, vec3(1.0), flash * 0.65);
	c = over(c, paint, cover(inside) * full);
	// Quarter marks.
	float mark = abs(abs(p.x) - room * 0.5);
	c = over(c, INK, cover(inside) * cover(mark - h * 0.03) * 0.45);

	// Bolted straps over the quarter marks and the middle.
	float strap = min(mark, abs(p.x));
	float side = abs(p.y) - (h - rim * 0.45);
	c = over(c, INK, cover(length(vec2(strap, side)) - rim * 0.46));
	c = over(c, plate(-0.75), cover(length(vec2(strap, side)) - rim * 0.27));

	c = cog(c, p + vec2(bar.x, 0.0), spin);
	c = cog(c, p - vec2(bar.x, 0.0), -spin + 0.39);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
