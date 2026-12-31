shader_type sky;

#include "res://scenes/sky/day_sky.gdshaderinc"

uniform sampler2D gradient_tex : source_color, repeat_disable, filter_linear;
uniform sampler2D cloud_tex : source_color, repeat_enable, filter_linear;
uniform float night = 1.0;
uniform bool farm_horizon = false;

// Lod 0 on purpose. The longitude wraps once around the sky, and a mipmap
// sample at that wrap turns into the vertical seam.
vec4 sample_cloud(float u, float v) {
	return textureLod(cloud_tex, vec2(u, v), 0.0);
}

vec4 cloud_tile(float u, float v) {
	vec4 primary = sample_cloud(u, v);
	vec4 offset = sample_cloud(u + 0.5, v);
	float edge = abs(fract(u) - 0.5) * 2.0;
	float blend = smoothstep(0.35, 0.95, edge);
	float primary_weight = (1.0 - blend) * primary.a;
	float offset_weight = blend * offset.a;
	float alpha = primary_weight + offset_weight;
	vec3 rgb = (primary.rgb * primary_weight + offset.rgb * offset_weight) / max(alpha, 0.0001);
	return vec4(rgb, alpha);
}

vec3 farm_field(vec3 sky_color, float height, float ridge, vec3 low, vec3 high, float depth) {
	vec3 field_color = mix(low, high, smoothstep(ridge - depth, ridge, height));
	return mix(sky_color, field_color, 1.0 - smoothstep(ridge - 0.002, ridge + 0.002, height));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float height = dir.y;
	float lift = pow(clamp(height, 0.0, 1.0), 0.65);
	vec3 color = texture(gradient_tex, vec2(0.5, 1.0 - lift)).rgb;
	// The source gradient is a pale sky blue. Pull red and green down so the
	// same horizon-to-zenith fade reads as a deeper blue.
	color = mix(color, vec3(color.r * 0.62, color.g * 0.82, min(color.b * 1.06 + 0.03, 1.0)), 0.7);
	if (farm_horizon) {
		color = mix(color, vec3(0.98, 0.84, 0.62), 0.53 * (1.0 - smoothstep(-0.025, 0.29, height)));
		color = mix(color, vec3(0.22, 0.65, 0.77), 0.19 * smoothstep(0.14, 0.72, height));
	}

	color = mix(color, hour_gradient(height), hour_mix);
	color = hour_heavens(color, dir);

	// The sheet pinches into rays well before straight up, so that cap stays gradient.
	float horiz = length(dir.xz);
	if (horiz > 0.7) {
		float around = atan(dir.z, dir.x) / TAU;
		// A quarter degree per second. TIME keeps the scroll off the material,
		// so the radiance map is not rebuilt on every street frame.
		float turns = TIME * 0.25 / 360.0;
		float down = clamp(1.0 - height, 0.04, 0.96);
		// 3 and 2 copies around the sky, down from 4 and 3.
		vec4 first = cloud_tile(around * 3.0 + turns, down);
		vec4 second = cloud_tile(around * 2.0 - turns * 0.8 + 0.37, clamp(down * 0.9 + 0.05, 0.04, 0.96));
		float cover = smoothstep(0.7, 0.92, horiz) * smoothstep(-0.02, 0.06, height);
		if (farm_horizon) {
			float warmth = 0.30 * (1.0 - smoothstep(0.03, 0.44, height));
			first.rgb = mix(first.rgb, vec3(1.0, 0.95, 0.82), warmth);
			second.rgb = mix(second.rgb, vec3(1.0, 0.95, 0.82), warmth);
		}
		first.rgb *= hour_cloud;
		second.rgb *= hour_cloud;
		color = mix(color, first.rgb, first.a * cover);
		color = mix(color, second.rgb, second.a * cover);
	}
	if (farm_horizon && height < 0.06) {
		// Whole-number harmonics join at the longitude wrap. The fields stay
		// still while the original cloud layers drift in opposite directions.
		float azimuth = horiz > 0.001 ? atan(dir.z, dir.x) : 0.0;
		float far_ridge = 0.010 + 0.020 * sin(3.0 * azimuth + 0.2) + 0.012 * sin(7.0 * azimuth + 0.9) + 0.005 * sin(11.0 * azimuth);
		float mid_ridge = -0.035 + 0.018 * sin(4.0 * azimuth - 0.4) + 0.010 * sin(9.0 * azimuth + 0.6);
		float near_ridge = -0.088 + 0.022 * sin(5.0 * azimuth + 1.7) + 0.013 * sin(8.0 * azimuth);
		color = farm_field(color, height, far_ridge, vec3(0.79, 0.69, 0.32), vec3(0.91, 0.83, 0.44), 0.18);
		color = farm_field(color, height, mid_ridge, vec3(0.75, 0.63, 0.24), vec3(0.88, 0.78, 0.34), 0.14);
		color = farm_field(color, height, near_ridge, vec3(0.69, 0.55, 0.17), vec3(0.83, 0.71, 0.27), 0.10);
		color = mix(color, color * hour_land, 1.0 - smoothstep(far_ridge - 0.002, far_ridge + 0.002, height));
	}
	COLOR = color * night;
}
