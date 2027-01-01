shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, specular_disabled, ambient_light_disabled;

// The face cards of the Virtual cheesy effect, added to what is behind them like the body.
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float use_albedo_texture = 0.0;
// A cheesy effect that colors the Toon. Its alpha is how much of this color replaces the
// Toon's own, so 0 is the everyday look. The pictures always stay.
uniform vec4 effect_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float scissor_threshold = 0.0;
uniform float surface_push = 0.0;
// How far this card moves toward the camera. It covers the same spot on the screen.
uniform float view_pull = 0.0;
uniform float hole_clip = 0.0;
uniform float hole_floor = 0.0;
// How much of what is behind each layer it takes away. With none, a Toon in daylight is
// so bright that it is only white.
uniform float ghost_alpha = 0.45;
varying vec3 hole_world;

void vertex() {
	VERTEX += NORMAL * surface_push;
	if (view_pull > 0.0) {
		vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		// A camera without perspective looks straight down -Z everywhere.
		vec3 toward = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, 1.0) : normalize(-seen);
		seen += toward * view_pull * length(MODEL_MATRIX[0].xyz);
		VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(seen, 1.0)).xyz;
	}
	hole_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (hole_clip > 0.5 && hole_world.y < hole_floor) {
		discard;
	}
	vec4 color = vec4(mix(albedo_color.rgb, effect_tint.rgb, effect_tint.a), albedo_color.a);
	if (use_albedo_texture > 0.5) {
		color *= texture(albedo_texture, UV);
	}
	if (scissor_threshold > 0.0 && color.a < scissor_threshold) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = ghost_alpha;
}
