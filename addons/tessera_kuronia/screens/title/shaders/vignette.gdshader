shader_type canvas_item;
// Darker corners, breathing very slowly, and a dark border around the whole screen.

uniform float strength = 0.95;
uniform float inner = 0.3;
uniform float outer = 0.9;
uniform vec3 tint = vec3(0.043, 0.063, 0.078);
// The border: how wide (part of the screen's height) and how dark at the very edge.
uniform float border = 0.11;
uniform float border_strength = 0.92;
uniform float aspect = 1.778;

void fragment() {
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	float a = smoothstep(inner, outer, d) * strength * (1.0 + 0.06 * sin(TIME * 0.5));
	float edge = min(min(UV.x, 1.0 - UV.x) * aspect, min(UV.y, 1.0 - UV.y));
	a = max(a, (1.0 - smoothstep(0.0, border, edge)) * border_strength);
	COLOR = vec4(tint, clamp(a, 0.0, 1.0));
}
