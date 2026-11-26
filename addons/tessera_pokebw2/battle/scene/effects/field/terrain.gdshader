shader_type canvas_item;

uniform int mode = 0;
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(1.0);
uniform float amount = 0.0;
uniform float pulse = 0.0;
uniform float wave = 0.0;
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

void fragment() {
	float depth = UV.y;
	float z = 1.0 / (0.12 + depth);
	vec2 ground = vec2((UV.x - 0.5) * z * 5.0, z * 3.0);
	float value = 0.0;
	if (mode == 0) {
		vec2 q = ground + vec2(0.0, clock * 0.7);
		vec2 cell = abs(fract(q) - 0.5);
		float lines = smoothstep(0.07, 0.0, min(cell.x, cell.y));
		float arc = smoothstep(0.09, 0.0, abs(fract(q.y * 0.5 + noise(vec2(q.x * 3.0, clock * 7.0)) * 0.7) - 0.5));
		float spark = step(0.8, hash(floor(q) + floor(clock * 10.0)));
		value = lines * (0.55 + 0.45 * spark) + arc * 0.6 * noise(q * 0.7 + clock);
	} else if (mode == 1) {
		float sway = sin(clock * 2.2 + ground.y * 2.0) * 0.18;
		float column = (ground.x + sway) * 3.0 + hash(vec2(floor(ground.y * 4.0), 3.0)) * 3.0;
		float blade = smoothstep(0.4, 0.0, abs(fract(column) - 0.5)) * step(0.35, hash(floor(vec2(column, ground.y * 4.0))));
		value = 0.3 + blade * 0.6 + 0.18 * sin(ground.y * 2.0 - clock * 2.0);
	} else if (mode == 2) {
		float fog = fbm(ground * 0.55 + vec2(clock * 0.3, clock * 0.12));
		value = smoothstep(0.22, 0.8, fog) * 1.1 + 0.12;
	} else {
		float radius = length(vec2(ground.x, ground.y - 5.0));
		float ripple = pow(0.5 + 0.5 * sin(radius * 3.5 - clock * 4.5), 5.0);
		value = 0.22 + ripple * 0.7 + 0.22 * noise(ground * 1.7 + clock * 0.6);
	}
	value = clamp(value, 0.0, 1.2);
	float ring = smoothstep(0.1, 0.0, abs(length(vec2((UV.x - 0.5) * 2.2, (depth - 0.5) * 2.6)) - wave * 1.8));
	float far = smoothstep(0.0, 0.22, depth);
	float sides = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x) * smoothstep(1.0, 0.9, depth);
	vec3 tone = mix(color_a.rgb, color_b.rgb, clamp(value, 0.0, 1.0));
	float light = (value * (amount + pulse * 0.8) + ring * pulse * 1.4) * far * sides;
	vec3 lit = mix(tone, vec3(1.0), clamp(ring * pulse * 0.6, 0.0, 1.0));
	COLOR = vec4(lit, clamp(light, 0.0, 0.9));
}
