// A Pokémon's battle shadow: every visible pixel of the sprite in one flat shadow tone, keeping
// the node's fades (modulate) in the alpha.
shader_type canvas_item;

uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.45);

void fragment() {
	COLOR = vec4(shadow_color.rgb, shadow_color.a * COLOR.a);
}
