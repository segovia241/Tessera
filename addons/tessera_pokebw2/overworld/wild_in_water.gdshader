shader_type canvas_item;
// A wild Pokémon in the water (`TBw2WildActor`): the rows of its frame under the waterline are not
// drawn and the row just over it is lightened, a line of water lapping at it.

uniform float rows = 4.0;
uniform float frame_height = 32.0;
uniform float waterline = 28.0;
uniform vec4 line_colour : source_color = vec4(0.86, 0.95, 1.0, 0.55);

void fragment() {
	float y = fract(UV.y * rows) * frame_height;
	vec4 colour = COLOR;
	if (y >= waterline) {
		colour.a = 0.0;
	} else if (y >= waterline - 1.0 && colour.a > 0.0) {
		colour.rgb = mix(colour.rgb, line_colour.rgb, line_colour.a);
	}
	COLOR = colour;
}
