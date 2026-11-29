// An Essentials cel as RGSS draws a sprite: its hue turned, its tone (grey, then red, green and
// blue added) and its colour blended in by the colour's alpha.
uniform vec4 tint : source_color = vec4(0.0);
uniform vec4 tone = vec4(0.0);
uniform float hue = 0.0;

vec3 turn_hue(vec3 color, float degrees) {
	float angle = radians(degrees);
	vec3 axis = vec3(0.57735);
	return color * cos(angle) + cross(axis, color) * sin(angle) + axis * dot(axis, color) * (1.0 - cos(angle));
}

void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
	if (abs(hue) > 0.001) {
		color.rgb = turn_hue(color.rgb, hue);
	}
	float grey = dot(color.rgb, vec3(0.299, 0.587, 0.114));
	color.rgb = mix(color.rgb, vec3(grey), clamp(tone.a, 0.0, 1.0));
	color.rgb = clamp(color.rgb + tone.rgb, 0.0, 1.0);
	color.rgb = mix(color.rgb, tint.rgb, clamp(tint.a, 0.0, 1.0));
	COLOR = color;
}
