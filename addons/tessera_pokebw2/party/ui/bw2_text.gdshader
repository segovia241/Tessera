shader_type canvas_item;

uniform vec4 letter : source_color = vec4(1.0);
uniform vec4 shadow : source_color = vec4(0.514, 0.514, 0.514, 1.0);
uniform vec4 extra : source_color = vec4(0.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) {
		discard;
	}
	vec4 picked = c.r > 0.5 ? letter : (c.g > 0.5 ? shadow : extra);
	COLOR = vec4(picked.rgb, picked.a * COLOR.a);
}
