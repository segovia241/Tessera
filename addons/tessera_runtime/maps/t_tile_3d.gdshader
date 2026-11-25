shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_nearest;
uniform int mapping = 0;
uniform float texels_per_unit = 16.0;
uniform int frames = 1;
uniform float fps = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ivec2 size = textureSize(tex, 0);
	int frame_w = max(1, size.x / max(1, frames));
	vec2 p = UV;
	if (mapping == 1) {
		p = world_pos.xz;
	} else if (mapping == 2) {
		float along = abs(world_normal.x) > abs(world_normal.z) ? world_pos.z : world_pos.x;
		p = vec2(along, -world_pos.y);
	}
	ivec2 t = ivec2(floor(p * texels_per_unit));
	t = ivec2(((t.x % frame_w) + frame_w) % frame_w, ((t.y % size.y) + size.y) % size.y);
	int f = frames > 1 ? int(floor(TIME * fps)) % frames : 0;
	vec4 c = COLOR * texelFetch(tex, ivec2(t.x + f * frame_w, t.y), 0);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
}
