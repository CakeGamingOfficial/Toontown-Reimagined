shader_type spatial;
render_mode unshaded, cull_disabled, specular_disabled, ambient_light_disabled;

#include "res://scenes/battle/gag_paint.gdshaderinc"

// Non-color texture: use its values as neutral surface grain, not a dye.
uniform sampler2D coating_grain : filter_linear_mipmap, repeat_disable;
uniform vec3 mesh_min = vec3(0.0);
uniform vec3 mesh_inv_size = vec3(1.0);
uniform float surface_profile = 0.0; // 0 office enamel, 1 cloth/leather, 2 stationery.
varying vec3 coat_coord;
varying vec3 coat_normal;

void vertex() {
	if (bends > 0.5) {
		gag_bend(UV2, VERTEX, NORMAL);
	}
	coat_coord = clamp((VERTEX - mesh_min) * mesh_inv_size, vec3(0.0), vec3(1.0));
	coat_normal = NORMAL;
}

float paint_grain(vec3 p, vec3 n) {
	vec3 blend = max(abs(n), vec3(0.001));
	blend *= blend;
	blend /= blend.x + blend.y + blend.z;
	return dot(blend, vec3(texture(coating_grain, p.yz).r, texture(coating_grain, p.xz).r, texture(coating_grain, p.xy).r));
}

void fragment() {
	vec3 paint = COLOR.rgb;
	float finish = COLOR.a;
	if (use_picture > 0.5) {
		vec4 print_sample = texture(picture, UV);
		if (print_sample.a < 0.5) {
			discard;
		}
		paint = print_sample.rgb;
		finish = 0.17;
	}

	float grain = paint_grain(coat_coord, coat_normal);
	float cloth = 1.0 - step(0.25, abs(surface_profile - 1.0));
	float paper = max(step(1.5, surface_profile), step(0.5, use_picture));
	float metallic = smoothstep(0.78, 0.98, finish);
	float texture_amount = mix(0.38 + cloth * 0.36 + paper * 0.35, 0.18, metallic);
	float microcontrast = clamp((grain - 0.62) * 1.5, -0.12, 0.12);
	vec3 coated = paint * (1.0 + microcontrast * texture_amount);
	// Calm the hard flash on paint and cloth; leave separate glow/glass materials alone.
	float satin = mix(finish * (0.84 - 0.22 * cloth), finish, metallic);
	vec3 n = normalize(NORMAL);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float lift = smoothstep(-0.6, 0.85, dot(n, up));
	vec3 base = gag_light(coated * tint.rgb, satin, n, normalize(VIEW), up);
	ALBEDO = base * mix(vec3(0.95, 0.98, 1.025), vec3(1.06, 1.035, 0.99), lift);
}
