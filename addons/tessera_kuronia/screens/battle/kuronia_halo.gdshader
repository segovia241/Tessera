shader_type canvas_item;
// A halo of one colour around a Pokémon's picture, drawn over a copy of it
// (`TBattleMechanicEffect._sync_ghost` sets the frame). It is the battle's outline shader without
// its additive blending, so the colour stays itself over a light background.

uniform vec4 glow : source_color = vec4(1.0);
uniform float amount = 0.0;
uniform float width = 2.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 quad_center = vec2(0.0);
uniform float flip_x = 1.0;

float in_frame(vec2 uv) {
	return (uv.x < frame_uv.x || uv.y < frame_uv.y || uv.x > frame_uv.z || uv.y > frame_uv.w) ? 0.0 : 1.0;
}

void vertex() {
	vec2 dir = sign(VERTEX - quad_center);
	float margin = ceil(width) + 1.0;
	VERTEX += dir * margin;
	UV += vec2(dir.x * flip_x, dir.y) * margin * TEXTURE_PIXEL_SIZE;
}

void fragment() {
	float body = texture(TEXTURE, UV).a * in_frame(UV);
	vec2 px = TEXTURE_PIXEL_SIZE * width;
	float around = 0.0;
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 0.5236;
		vec2 near = UV + vec2(cos(angle), sin(angle)) * px;
		around = max(around, texture(TEXTURE, near).a * in_frame(near));
	}
	float edge = clamp(around - body, 0.0, 1.0);
	COLOR = vec4(mix(glow.rgb, tint.rgb, body), clamp(edge * amount + body * tint_amount, 0.0, 1.0));
}
