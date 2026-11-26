shader_type canvas_item;

uniform int mode = 0;
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(1.0);
uniform float horizon = 0.42;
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
	for (int i = 0; i < 5; i++) {
		total += noise(p) * weight;
		p *= 2.03;
		weight *= 0.5;
	}
	return total;
}

void fragment() {
	vec2 uv = UV;
	float height = uv.y - horizon;
	vec3 sky = mix(color_a.rgb, color_b.rgb, 0.25 + 0.2 * fbm(vec2(uv.x * 3.0 + clock * 0.05, uv.y * 3.0)));
	vec3 floor_tone = mix(color_a.rgb, color_b.rgb, 0.55);
	vec3 tone = mix(sky, floor_tone, smoothstep(-0.02, 0.06, height));
	float haze = fbm(vec2(uv.x * 5.0 + clock * 0.25, uv.y * 14.0 - clock * 0.05));
	float band = exp(-pow(height / 0.085, 2.0)) * (0.55 + 0.75 * haze);
	float pool = exp(-pow((uv.x - 0.5) / 0.55, 2.0)) * smoothstep(0.0, 0.6, height) * 0.55;
	float detail = 0.0;
	vec3 detail_tone = vec3(1.0);
	vec3 light_tone = vec3(1.0);
	float depth = max(height, 0.0) / (1.0 - horizon);
	float z = 1.0 / (0.12 + depth);
	vec2 ground = vec2((uv.x - 0.5) * z * 5.0, z * 3.0);
	float on_floor = smoothstep(0.0, 0.03, height) * smoothstep(0.0, 0.25, depth);
	if (mode == 0) {
		float flicker = 0.8 + 0.2 * step(0.5, hash(vec2(floor(clock * 14.0), 2.0)));
		band = band * flicker * 1.3;
		vec2 q = ground + vec2(0.0, clock * 0.7);
		vec2 cell = abs(fract(q) - 0.5);
		float lines = smoothstep(0.07, 0.0, min(cell.x, cell.y));
		float arc = smoothstep(0.09, 0.0, abs(fract(q.y * 0.5 + noise(vec2(q.x * 3.0, clock * 7.0)) * 0.7) - 0.5));
		float spark = step(0.8, hash(floor(q) + floor(clock * 10.0)));
		detail = (lines * (0.55 + 0.45 * spark) + arc * 0.6 * noise(q * 0.7 + clock)) * on_floor;
	} else if (mode == 1) {
		float sway = sin(clock * 1.2 + uv.y * 6.0) * 0.012;
		float vines = 0.0;
		for (int i = 0; i < 5; i++) {
			float lane = (float(i) + 0.5) / 5.0 + (hash(vec2(float(i), 7.0)) - 0.5) * 0.12;
			float curve = lane + sin(uv.y * (7.0 + float(i)) + float(i) * 1.7) * 0.035 + sway;
			vines += smoothstep(0.012, 0.0, abs(uv.x - curve));
			float leaf_row = uv.y * 9.0 + float(i) * 0.37;
			vec2 leaf = vec2((uv.x - curve) * 9.0 - sign(sin(floor(leaf_row) * 3.1)) * 0.35, fract(leaf_row) - 0.5);
			vines += smoothstep(0.3, 0.22, length(leaf * vec2(1.0, 2.2)));
		}
		float wall = clamp(vines, 0.0, 1.0) * 0.22 * smoothstep(0.02, -0.1, height);
		float blade_sway = sin(clock * 2.2 + ground.y * 2.0) * 0.18;
		float column = (ground.x + blade_sway) * 3.0 + hash(vec2(floor(ground.y * 4.0), 3.0)) * 3.0;
		float blade = smoothstep(0.4, 0.0, abs(fract(column) - 0.5)) * step(0.35, hash(floor(vec2(column, ground.y * 4.0))));
		detail = (blade * 0.6 + 0.12 * sin(ground.y * 2.0 - clock * 2.0)) * on_floor - wall;
		detail_tone = color_a.rgb;
		light_tone = vec3(0.35, 0.85, 0.35);
	} else if (mode == 2) {
		float drift = fbm(vec2(uv.x * 3.0 - clock * 0.3, uv.y * 4.0 + clock * 0.08));
		detail = smoothstep(0.3, 0.75, drift) * 0.5;
		band *= 1.2;
	} else {
		float ripple = pow(0.5 + 0.5 * sin(length(vec2(uv.x - 0.5, (uv.y - 0.78) * 2.6)) * 34.0 - clock * 4.0), 6.0);
		detail = ripple * 0.3 * smoothstep(0.0, 0.25, height) + 0.25 * pow(fbm(vec2(uv.x * 4.0 + clock * 0.2, uv.y * 4.0 - clock * 0.15)), 2.0);
	}
	vec3 color = tone;
	if (detail < 0.0) {
		color = mix(color, detail_tone * 0.6, -detail);
	} else {
		color = mix(color, light_tone, clamp(detail, 0.0, 0.8));
	}
	color = mix(color, vec3(1.0), clamp(band * 0.85 + pool, 0.0, 0.95));
	COLOR = vec4(color, 1.0);
}
