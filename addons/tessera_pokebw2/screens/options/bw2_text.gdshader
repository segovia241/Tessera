shader_type canvas_item;

uniform vec4 letter : source_color = vec4(1.0);
uniform vec4 shadow : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 extra : source_color = vec4(0.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (texel.a < 0.5) {
		discard;
	}
	vec4 ink = texel.r > 0.5 ? letter : (texel.g > 0.5 ? shadow : extra);
	COLOR = ink * tint;
}
