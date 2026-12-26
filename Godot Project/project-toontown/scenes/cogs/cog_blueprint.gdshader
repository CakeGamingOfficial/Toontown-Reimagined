shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, specular_disabled, ambient_light_disabled;

// The last life of a v3.0 Cog: a Skelecog drawn as a blueprint made of light.
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float use_albedo_texture = 0.0;
uniform float use_vertex_color = 0.0;
uniform float cutout = 0.0;
uniform float pose_blend = 0.0;
// How far up from the feet it has been drawn so far.
uniform float drawn = 1000.0;
// 1 is all there, 0 is gone. The pieces fade after it falls apart.
uniform float shown = 1.0;
varying vec3 world;
varying float up;

void vertex() {
	if (pose_blend > 0.001) {
		VERTEX = mix(VERTEX, CUSTOM0.xyz, pose_blend);
		NORMAL = normalize(mix(NORMAL, TANGENT.xyz, pose_blend));
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = world.y - NODE_POSITION_WORLD.y;
}

void fragment() {
	if (up > drawn) {
		discard;
	}
	float grey = 0.6;
	if (use_albedo_texture > 0.5) {
		vec4 sampled = texture(albedo_texture, UV);
		if (cutout > 0.0 && sampled.a < cutout) {
			discard;
		}
		grey = dot(sampled.rgb, vec3(0.333));
	}
	// One hand is mirrored, so its normals point the other way.
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float lines = smoothstep(0.3, 0.5, abs(fract(world.y * 5.0 - TIME * 0.6) - 0.5));
	float rim = pow(1.0 - face, 1.6);
	vec3 color = mix(vec3(0.06, 0.3, 0.82), vec3(0.2, 0.62, 1.0), face * 0.6 + grey * 0.4);
	color = mix(color, vec3(0.8, 0.96, 1.0), lines * 0.6);
	color = mix(color, vec3(0.95, 0.99, 1.0), smoothstep(0.4, 0.7, rim));
	color = mix(color, vec3(1.0), smoothstep(0.35, 0.0, drawn - up));
	ALBEDO = pow(clamp(color, 0.0, 1.0), vec3(2.2));
	ALPHA = clamp(0.62 + rim * 0.5 + lines * 0.15, 0.0, 1.0) * shown;
}
