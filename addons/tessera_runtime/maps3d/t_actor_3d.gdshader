shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 region = vec4(0.0, 0.0, 32.0, 32.0);
uniform vec2 offset = vec2(0.0, 0.0);
uniform float texel = 0.0546875;
uniform float forward = 0.25;
uniform bool snap = true;
uniform bool flip = false;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec2 size = region.zw * texel;
	vec3 world = foot + INV_VIEW_MATRIX[0].xyz * (VERTEX.x * size.x + offset.x * texel)
			+ INV_VIEW_MATRIX[1].xyz * ((VERTEX.y + 0.5) * size.y + offset.y * texel);
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	if (snap) {
		vec4 anchor = PROJECTION_MATRIX * VIEW_MATRIX * vec4(foot, 1.0);
		vec2 px = (anchor.xy / anchor.w * 0.5 + 0.5) * VIEWPORT_SIZE;
		clip.xy += (round(px) - px) / VIEWPORT_SIZE * 2.0 * clip.w;
	}
	vec3 n = vec3(cam.x - foot.x, 0.0, cam.z - foot.z);
	float len = length(n);
	if (len > 0.001) {
		n /= len;
		vec3 dir = world - cam;
		float den = dot(dir, n);
		if (abs(den) > 0.0001) {
			vec3 hit = cam + dir * (dot(foot + n * forward - cam, n) / den);
			vec4 on_plane = PROJECTION_MATRIX * VIEW_MATRIX * vec4(hit, 1.0);
			clip.z = on_plane.z / on_plane.w * clip.w;
		}
	}
	POSITION = clip;
}

void fragment() {
	vec2 uv = clamp(UV, 0.0, 0.9999);
	if (flip) {
		uv.x = 0.9999 - uv.x;
	}
	vec4 c = texelFetch(sheet, ivec2(floor(region.xy + uv * region.zw)), 0);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
}
