shader_type canvas_item;
render_mode blend_add;

uniform vec4 glow : source_color = vec4(1.0);
uniform float amount = 0.0;
uniform float width = 2.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 quad_center = vec2(0.0);
uniform float flip_x = 1.0;

float alpha_in_frame(sampler2D tex, vec2 uv) {
	if (uv.x < frame_uv.x || uv.y < frame_uv.y || uv.x > frame_uv.z || uv.y > frame_uv.w) {
		return 0.0;
	}
	return texture(tex, uv).a;
}

void vertex() {
	vec2 dir = sign(VERTEX - quad_center);
	float margin = ceil(width) + 1.0;
	VERTEX += dir * margin;
	UV += vec2(dir.x * flip_x, dir.y) * margin * TEXTURE_PIXEL_SIZE;
}

void fragment() {
	float body = alpha_in_frame(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * width;
	float around = 0.0;
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 0.5236;
		around = max(around, alpha_in_frame(TEXTURE, UV + vec2(cos(angle), sin(angle)) * px));
	}
	float edge = clamp(around - body, 0.0, 1.0);
	COLOR = vec4(glow.rgb * edge * amount + tint.rgb * body * tint_amount, 1.0);
}
