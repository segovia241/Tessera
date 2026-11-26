shader_type canvas_item;

uniform int mode = 0;
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(1.0);
uniform float horizon = 0.3;
uniform float clock = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		total += noise(p) * weight;
		p *= 2.03;
		weight *= 0.5;
	}
	return total;
}

float pattern(vec2 ground) {
	if (mode == 0) {
		vec2 cell = abs(fract(ground) - 0.5);
		float lines = smoothstep(0.06, 0.0, min(cell.x, cell.y));
		float arc = smoothstep(0.08, 0.0, abs(fract(ground.y * 0.5 + noise(vec2(ground.x * 3.0, clock * 7.0)) * 0.7) - 0.5));
		float spark = step(0.75, hash(floor(ground) + floor(clock * 10.0)));
		return lines * (0.6 + 0.4 * spark) + arc * 0.7 * noise(ground * 0.7 + clock);
	}
	if (mode == 1) {
		float sway = sin(clock * 2.2 + ground.y * 2.0) * 0.18;
		float column = (ground.x + sway) * 3.0 + hash(vec2(floor(ground.y * 3.0), 3.0)) * 3.0;
		float blade = smoothstep(0.4, 0.0, abs(fract(column) - 0.5)) * step(0.3, hash(floor(vec2(column, ground.y * 3.0))));
		return 0.2 + blade * 0.75 + 0.15 * sin(ground.y * 2.0 - clock * 2.0);
	}
	if (mode == 2) {
		float fog = fbm(ground * 0.6 + vec2(clock * 0.35, clock * 0.15));
		return smoothstep(0.2, 0.75, fog) * 1.1;
	}
	float ripple = pow(0.5 + 0.5 * sin(length(vec2(ground.x, ground.y - 6.0)) * 3.5 - clock * 4.5), 5.0);
	return 0.15 + ripple * 0.8 + 0.2 * noise(ground * 1.7 + clock * 0.6);
}

void fragment() {
	vec2 ground = vec2(0.0);
	float shade = 1.0;
	if (UV.y < horizon) {
		ground = vec2((UV.x - 0.5) * 14.0, (horizon - UV.y) * 14.0 + 0.5);
		shade = 0.55;
	} else {
		float depth = (UV.y - horizon) / (1.0 - horizon);
		float z = 1.0 / (0.1 + depth);
		ground = vec2((UV.x - 0.5) * z * 4.0, z * 2.2 + clock * 0.4);
		shade = 0.55 + 0.45 * smoothstep(0.0, 0.5, depth);
	}
	float value = clamp(pattern(ground), 0.0, 1.0);
	vec3 dark = color_a.rgb * 0.45;
	vec3 tone = mix(dark, color_b.rgb, value);
	COLOR = vec4(tone * shade, 1.0);
}
