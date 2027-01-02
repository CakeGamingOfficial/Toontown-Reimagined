shader_type spatial;
render_mode unshaded, cull_disabled, specular_disabled, ambient_light_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float use_albedo_texture = 0.0;
uniform float use_vertex_color = 0.0;
// Glasses and the medallion. 0 keeps the whole surface.
uniform float cutout = 0.0;
// The Cogs The Clean Sweep makes are gray all over. See dust_up.gd.
uniform float dusty = 0.0;
// 0 shows this frame. In between, CUSTOM0 is the next position and TANGENT
// is the next normal, so the pose moves at the display rate.
uniform float pose_blend = 0.0;

void vertex() {
	if (pose_blend > 0.001) {
		VERTEX = mix(VERTEX, CUSTOM0.xyz, pose_blend);
		NORMAL = normalize(mix(NORMAL, TANGENT.xyz, pose_blend));
	}
}

void fragment() {
	vec4 sampled = vec4(1.0);
	if (use_albedo_texture > 0.5) {
		sampled = texture(albedo_texture, UV, -0.6);
	}
	if (cutout > 0.0 && sampled.a < cutout) {
		discard;
	}
	// Fly in and out stay in the opaque pass. A real alpha blend was the frame drop.
	if (albedo_color.a < 0.99) {
		float dither = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
		if (dither > albedo_color.a) {
			discard;
		}
	}
	vec3 tint = albedo_color.rgb;
	if (use_vertex_color > 0.5) {
		tint *= COLOR.rgb;
	}
	// No lamps, like the original. The folds and shadows are in the picture.
	vec3 paint = tint * sampled.rgb;
	if (dusty > 0.0) {
		paint = mix(paint, dot(paint, vec3(0.3, 0.59, 0.11)) * vec3(0.66, 0.62, 0.57) + vec3(0.30, 0.28, 0.26), dusty);
	}
	ALBEDO = paint;
}
