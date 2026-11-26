shader_type canvas_item;

uniform vec4 text_color : source_color = vec4(1.0);
uniform vec4 shadow_color : source_color = vec4(0.514, 0.514, 0.514, 1.0);
uniform vec4 extra_color : source_color = vec4(0.0);

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (texel.a < 0.5) {
		discard;
	}
	COLOR = texel.r > 0.5 ? text_color : (texel.g > 0.5 ? shadow_color : extra_color);
}
