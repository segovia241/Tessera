shader_type canvas_item;

uniform int channel = 0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float value = channel == 0 ? texel.r : texel.g;
	if (texel.a < 0.5 || value < 0.5) {
		discard;
	}
	COLOR = tint;
}
