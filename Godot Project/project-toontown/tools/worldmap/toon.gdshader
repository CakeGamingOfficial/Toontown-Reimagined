shader_type spatial;
// Paints a model three ways for ink.gdshader: in light like a cartoon, in plain color, and by which way it faces.
render_mode unshaded, cull_disabled, specular_disabled, ambient_light_disabled;

uniform int pass_kind = 0;
uniform float glow = 0.0;
varying vec3 place;

void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) { n = -n; }
	vec3 color = COLOR.rgb;
	if (pass_kind == 2) {
		float deep = clamp((-VERTEX.z - 8.0) / 4.0, 0.0, 1.0);
		ALBEDO = vec3(n.xy * 0.5 + 0.5, deep);
	} else if (pass_kind == 1) {
		ALBEDO = color;
	} else {
		vec3 world = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		float light = dot(world, normalize(vec3(-0.55, 0.62, 0.56)));
		float lit = smoothstep(0.08, 0.22, light);
		float bright = smoothstep(0.72, 0.92, light);
		// Shadows lean to violet and lights to yellow, the way the first map was airbrushed.
		vec3 shadow = color * vec3(0.62, 0.56, 0.8);
		vec3 paint = mix(shadow, color, lit);
		paint = mix(paint, min(color * 1.12 + vec3(0.09, 0.08, 0.02), vec3(1.0)), bright);
		paint *= mix(0.8, 1.04, smoothstep(0.0, 0.42, place.y + 0.1 * light));
		ALBEDO = clamp(mix(paint, color, glow), 0.0, 1.0);
	}
}
