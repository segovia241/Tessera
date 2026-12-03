shader_type canvas_item;
render_mode blend_add;
// Sun rays falling through the canopy from `source` (0 to 1 over the rect, may be outside it),
// towards `aim` (radians, screen y down), slowly changing as the leaves move.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 source = vec2(0.92, -0.12);
uniform float aim = 2.25;
uniform float spread = 0.6;
uniform vec4 ray_color : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform float strength = 0.6;
uniform float falloff = 1.5;
uniform float speed = 0.035;
uniform float aspect = 1.778;

void fragment() {
	vec2 p = (UV - source) * vec2(aspect, 1.0);
	float dist = length(p);
	float angle = atan(p.y, p.x);
	float cone = 1.0 - smoothstep(0.0, spread, abs(angle - aim));
	float rays = texture(noise, vec2(angle * 2.5, TIME * speed)).r;
	rays = smoothstep(0.3, 0.8, rays);
	float breathing = 0.85 + 0.15 * sin(TIME * 0.7);
	float a = cone * rays * exp(-dist * falloff) * strength * breathing;
	COLOR = vec4(ray_color.rgb, a);
}
