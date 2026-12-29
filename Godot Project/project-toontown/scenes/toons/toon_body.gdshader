shader_type spatial;
render_mode unshaded, cull_disabled, specular_disabled, ambient_light_disabled;

// Clothes pass a shell push so the body underneath cannot show through.
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float use_albedo_texture = 0.0;
uniform float shell = 0.0;
// TeleportOut clips the body on a plane at the toon's feet. The mesh is still
// in Panda's Z-up space; the actor basis has already turned that into world Y.
uniform float hole_clip = 0.0;
uniform float hole_floor = 0.0;
// 0 shows this frame. In a battle, CUSTOM0 is the next position and TANGENT
// is the next normal, so the pose moves at the display rate.
uniform float pose_blend = 0.0;
// Changing clips. fade_from holds where each corner was drawn in the old clip,
// 64 to a row, and fade_blend falls from 1 to 0 as the new clip takes over.
uniform sampler2D fade_from : filter_nearest, repeat_disable;
uniform float fade_blend = 0.0;
varying vec3 hole_world;

void vertex() {
	vec3 pos = VERTEX;
	vec3 nrm = NORMAL;
	if (pose_blend > 0.001) {
		pos = mix(VERTEX, CUSTOM0.xyz, pose_blend);
		nrm = normalize(mix(NORMAL, TANGENT.xyz, pose_blend));
	}
	if (fade_blend > 0.001) {
		pos = mix(pos, texelFetch(fade_from, ivec2(VERTEX_ID % 64, VERTEX_ID / 64), 0).xyz, fade_blend);
	}
	pos += nrm * shell;
	VERTEX = pos;
	NORMAL = nrm;
	hole_world = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	if (hole_clip > 0.5 && hole_world.y < hole_floor) {
		discard;
	}
	vec3 color = albedo_color.rgb;
	if (use_albedo_texture > 0.5) {
		color *= texture(albedo_texture, UV).rgb;
	}
	// No lamps, like the original. The soft shading is painted on the pictures.
	color *= COLOR.rgb;
	ALBEDO = color;
}
