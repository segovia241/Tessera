shader_type canvas_item;
// A Terastallized Pokémon in Kuronia: drawn over the Pokémon's own picture, it shows it in the
// colour of its Tera type, cut in facets that catch the light one after another.

uniform vec4 type_color : source_color = vec4(0.5, 0.6, 1.0, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;
// How much of the type's colour the picture takes, and how light the facets are.
uniform float tint : hint_range(0.0, 1.0) = 0.55;
uniform float facets : hint_range(0.0, 1.0) = 0.3;
// A facet's size, in the picture's pixels.
uniform float facet_size = 7.0;
uniform float shine_speed = 0.05;
uniform float shine : hint_range(0.0, 1.0) = 0.22;
// Where the frame shown starts in the picture, in pixels, so the facets stay on the Pokémon
// whatever frame of its animation is shown.
uniform vec2 frame_origin = vec2(0.0);

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin;
	float along = floor((pixel.x + pixel.y) / facet_size);
	float across = floor((pixel.x - pixel.y * 1.7) / (facet_size * 1.3));
	float chance = fract(sin(along * 12.9898 + across * 78.233) * 43758.5453);
	float lit = smoothstep(0.82, 1.0, fract(chance + TIME * shine_speed));
	vec3 shown = art.rgb * mix(vec3(1.0), type_color.rgb * 1.5, tint);
	shown = mix(shown, mix(type_color.rgb, vec3(1.0), 0.6), facets * (0.35 + 0.65 * chance));
	shown += lit * shine;
	COLOR = vec4(shown, art.a * amount);
}
