shader_type canvas_item;
// The stone of Kuronia's Mega Evolution. The art's lightest pixels are its cracks: with `cracked`
// at 0 they take the stone's colour (a whole stone); at 1 they show, lit from `crack_color` to
// `core_color` as `glow` goes up. `only_cracks` leaves the cracks alone, to add their light.

uniform float cracked : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 stone_color : source_color = vec4(0.83, 0.67, 0.67, 1.0);
uniform vec4 crack_color : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.95, 0.6, 1.0);
uniform float core_level = 0.92;
uniform float edge_level = 0.8;
uniform float edge_light = 0.3;
uniform bool only_cracks = false;
// The whole picture multiplied by `tint`, and shown as much as `opacity`.
uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float light = dot(art.rgb, vec3(0.299, 0.587, 0.114));
	float core = step(core_level, light);
	float edge = step(edge_level, light) - core;
	vec3 whole = mix(art.rgb, stone_color.rgb, core + edge);
	vec3 broken = mix(art.rgb, mix(crack_color.rgb, core_color.rgb, glow), core);
	broken = mix(broken, mix(art.rgb, crack_color.rgb, glow * edge_light), edge);
	if (only_cracks) {
		COLOR = vec4(mix(crack_color.rgb, core_color.rgb, glow), art.a * (core + edge * 0.15) * cracked * glow * opacity);
	} else {
		COLOR = vec4(mix(whole * tint.rgb, broken * mix(tint.rgb, vec3(1.0), core), cracked), art.a * opacity);
	}
}
