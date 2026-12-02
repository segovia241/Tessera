shader_type canvas_item;
// A character's reflection on a map's water (TWaterView): the character's own frame upside down,
// shown only on water cells, tinted with the water, fading away from the feet and rippling a pixel
// to each side. Whole game pixels, stepped in time.
render_mode blend_mix;

uniform sampler2D mask : filter_nearest, repeat_disable;
// The map's first cell in the canvas, in pixels.
uniform vec2 mask_origin = vec2(0.0, 0.0);
uniform vec2 cells = vec2(1.0, 1.0);
uniform float tile = 16.0;
uniform float fps = 12.0;
uniform vec4 tint : source_color = vec4(0.25, 0.5, 0.9, 0.35);
uniform float strength : hint_range(0.0, 1.0) = 0.55;
uniform float ripple : hint_range(0.0, 2.0) = 1.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world);
	vec2 at = (floor((p - mask_origin) / tile) + 0.5) / cells;
	if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0 || texture(mask, at).b < 0.5) {
		discard;
	}
	float t = floor(TIME * fps) / fps;
	float shift = round(sin(p.y * 0.8 + t * 5.0) * ripple);
	vec2 uv = UV + vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec2 low = REGION_RECT.xy;
	vec2 high = REGION_RECT.xy + REGION_RECT.zw;
	if (uv.x < low.x || uv.x >= high.x) {
		discard;
	}
	vec4 texel = texture(TEXTURE, uv);
	float depth = clamp((high.y - UV.y) / max(REGION_RECT.w, 0.0001), 0.0, 1.0);
	COLOR = vec4(mix(texel.rgb, tint.rgb, tint.a), texel.a * strength * mix(1.0, 0.35, depth)) * vec4(COLOR.rgb, COLOR.a);
}
