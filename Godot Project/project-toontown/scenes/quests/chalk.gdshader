shader_type canvas_item;

// Makes plain writing look like chalk. The specks come from a picture that repeats, so the
// letters are broken in the same way as the drawings around them.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// How many pixels one picture of specks covers, and where it starts.
uniform float tile = 256.0;
uniform vec2 start = vec2(0.0);

varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	COLOR.a = min(COLOR.a * 1.3, 1.0) * texture(grain, (place + start) / tile).r;
}
