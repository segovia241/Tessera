shader_type canvas_item;
// Leaves falling from the tree now and then: `count` leaves, each starting at its own place inside
// `from_rect` (UV: left, top, right, bottom) where the canopy is thick (`canopy`, the tree's leaves
// picture, opaque at that point and around it), so it comes out from behind the leaves (this layer
// is drawn under the canopy), falling for `fall_seconds` and then waiting until its
// next fall (every `period_min` to `period_max` seconds, a different time for each leaf). On the
// way down it swings from side to side (`swing_pixels`), drifts (`drift_pixels`), turns slowly and
// flips (its width narrowing and widening, as a leaf turning over), and fades out before
// `ground` (UV from the top). The leaves are cells of `atlas`, `frames` in a row. Drawn by the shader
// with decimals, so the slow fall is smooth however the game snaps nodes to whole pixels.

uniform sampler2D atlas : filter_linear_mipmap;
uniform sampler2D canopy : filter_linear;
uniform int frames = 5;
uniform int count = 4;
uniform vec2 rect_size = vec2(640.0, 360.0);
uniform vec4 from_rect = vec4(0.06, 0.08, 0.5, 0.3);
uniform float ground = 0.82;
uniform float leaf_pixels = 17.0;
uniform float fall_seconds = 9.0;
uniform float period_min = 11.0;
uniform float period_max = 19.0;
uniform float swing_pixels = 14.0;
uniform float drift_pixels = 40.0;
uniform vec4 leaf_tint : source_color = vec4(1.15, 1.2, 1.25, 1.0);

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 px = UV * rect_size;
	vec4 total = vec4(0.0);
	for (int i = 0; i < 8; i++) {
		if (i >= count) {
			break;
		}
		float fi = float(i);
		float period = mix(period_min, period_max, hash(fi + 1.0));
		float clock = TIME + hash(fi + 2.0) * period;
		float round_index = floor(clock / period);
		float age = clock - round_index * period;
		if (age > fall_seconds) {
			continue;
		}
		float seed = fi * 13.0 + round_index * 7.0;
		vec2 start_uv = vec2(-1.0);
		for (int k = 0; k < 12; k++) {
			float fk = float(k) * 1.7;
			vec2 candidate = vec2(mix(from_rect.x, from_rect.z, hash(seed + 3.0 + fk)), mix(from_rect.y, from_rect.w, hash(seed + 4.0 + fk)));
			vec2 reach = vec2(leaf_pixels) / rect_size;
			float thick = min(min(texture(canopy, candidate).a, texture(canopy, candidate + vec2(reach.x, 0.0)).a),
				min(texture(canopy, candidate - vec2(reach.x, 0.0)).a, texture(canopy, candidate + vec2(0.0, reach.y)).a));
			if (thick > 0.9) {
				start_uv = candidate;
				break;
			}
		}
		if (start_uv.x < 0.0) {
			continue;
		}
		vec2 start = start_uv * rect_size;
		float life = age / fall_seconds;
		float bottom = ground * rect_size.y;
		float side = hash(seed + 5.0) < 0.5 ? -1.0 : 1.0;
		vec2 at = start + vec2(
			side * drift_pixels * life + sin(age * 1.3 + seed) * swing_pixels,
			(bottom - start.y) * life);
		float angle = sin(age * 1.1 + seed) * 0.9 + side * age * 0.25;
		float turn = abs(cos(age * 1.7 + seed * 0.5));
		float width = max(turn, 0.15);
		vec2 d = px - at;
		float ca = cos(angle);
		float sa = sin(angle);
		vec2 local = vec2(ca * d.x + sa * d.y, -sa * d.x + ca * d.y) / vec2(leaf_pixels * width, leaf_pixels) + 0.5;
		if (local.x < 0.0 || local.x > 1.0 || local.y < 0.0 || local.y > 1.0) {
			continue;
		}
		float frame = floor(hash(seed + 6.0) * float(frames));
		vec4 c = texture(atlas, vec2((frame + local.x) / float(frames), local.y));
		vec2 edge = min(local, 1.0 - local);
		c.a *= smoothstep(0.0, 0.08, edge.x) * smoothstep(0.0, 0.08, edge.y);
		c.a *= 1.0 - smoothstep(0.75, 1.0, life);
		total = vec4(c.rgb * c.a + total.rgb * (1.0 - c.a), c.a + total.a * (1.0 - c.a));
	}
	COLOR = vec4(total.rgb / max(total.a, 0.0001) * leaf_tint.rgb, total.a * leaf_tint.a);
}
