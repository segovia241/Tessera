shader_type canvas_item;

uniform vec4 flat_color : source_color = vec4(1.0);
uniform float amount = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flat_color.rgb, amount);
}
