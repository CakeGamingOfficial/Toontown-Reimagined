shader_type canvas_item;

// Moves the colors that someone can't tell apart to ones they can. Works out what is lost for
// each kind of color blindness, and adds it back in the colors that are left.

uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_nearest;
// 1 is protanopia, 2 is deuteranopia, 3 is tritanopia.
uniform int kind = 2;
uniform float strength = 1.0;

void fragment() {
	vec3 c = texture(seen, SCREEN_UV).rgb;
	vec3 left;
	if (kind == 1) {
		left = vec3(dot(c, vec3(0.152, 1.053, -0.205)), dot(c, vec3(0.115, 0.786, 0.099)), dot(c, vec3(-0.004, -0.048, 1.052)));
	} else if (kind == 2) {
		left = vec3(dot(c, vec3(0.367, 0.861, -0.228)), dot(c, vec3(0.280, 0.673, 0.047)), dot(c, vec3(-0.012, 0.043, 0.969)));
	} else {
		left = vec3(dot(c, vec3(1.256, -0.077, -0.179)), dot(c, vec3(-0.078, 0.931, 0.148)), dot(c, vec3(0.005, 0.691, 0.304)));
	}
	vec3 lost = c - left;
	vec3 back = kind == 3 ? vec3(lost.r + 0.7 * lost.b, lost.g + 0.7 * lost.b, 0.0) : vec3(0.0, lost.g + 0.7 * lost.r, lost.b + 0.7 * lost.r);
	COLOR = vec4(clamp(c + back * strength, 0.0, 1.0), 1.0);
}
