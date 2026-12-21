uniform sampler2D tex : source_color, filter_nearest;
uniform bool has_texture = true;
uniform vec4 color : source_color = vec4(1.0);
uniform ivec2 wrap = ivec2(1, 1);
uniform float cutoff = 0.5;

int wrap_index(int i, int n, int mode) {
	if (mode == 0) {
		return clamp(i, 0, n - 1);
	}
	if (mode == 1) {
		return ((i % n) + n) % n;
	}
	int m = ((i % (2 * n)) + 2 * n) % (2 * n);
	return m < n ? m : 2 * n - 1 - m;
}

void fragment() {
	vec4 c = color * COLOR;
	if (has_texture) {
		ivec2 size = textureSize(tex, 0);
		ivec2 t = ivec2(floor(UV * vec2(size)));
		c *= texelFetch(tex, ivec2(wrap_index(t.x, size.x, wrap.x), wrap_index(t.y, size.y, wrap.y)), 0);
	}
	if (c.a < cutoff) {
		discard;
	}
	ALBEDO = c.rgb;
#ifdef BLEND
	ALPHA = c.a;
#endif
}
