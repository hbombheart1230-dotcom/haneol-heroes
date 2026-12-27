shader_type canvas_item;
// 마른 붓으로 그은 얼음 송곳 (IceSpikes.roughen, 이만주 내려찍기 33): 옆면과 끝으로 갈수록 붓털이 갈라져 바닥이 비친다. 먹은 그늘 쪽 가장자리에만 얇게.
// UV = (가로 -1..1 × 폭, 뿌리 0 → 끝 1), COLOR = (씨앗, 휨, 폭, 옅음). 송곳 전부가 그리기 한 번.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.05, 0.16, 0.22, 1.0);
uniform vec4 deep : source_color = vec4(0.10, 0.42, 0.62, 1.0);
uniform vec4 body : source_color = vec4(0.30, 0.70, 0.88, 1.0);
uniform vec4 light : source_color = vec4(1.0);

varying vec4 c;

void vertex() {
	c = COLOR;
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

void fragment() {
	float v = UV.x / max(c.b, 0.001);
	float u = UV.y;
	float bristle = hair(vec2(v * 0.42 + c.r * 7.3, u * 0.10 + c.r * 3.1));  // 길이 따라 뻗은 굵은 털 결
	float fine = hair(vec2(v * 0.95 + c.r * 5.7, u * 0.20 - c.r * 2.3));     // 잔털
	float grain = bristle * 0.55 + fine * 0.45;
	float side = abs(v);
	float lim = 1.0 - 0.45 * bristle * (0.45 + 0.55 * u);                     // 옆면이 들고 난다
	float a = 1.0 - smoothstep(lim - 0.08, lim, side);
	float dry = 0.52 * smoothstep(0.25, 1.0, u) + 0.55 * smoothstep(0.30, 1.0, side) + 0.45 * (1.0 - smoothstep(0.0, 0.16, u));
	a *= smoothstep(dry - 0.07, dry + 0.07, grain + 0.10);                    // 마른 데(끝·옆면·뿌리)는 털 사이가 빈다
	vec3 o = mix(deep.rgb, body.rgb, smoothstep(0.2, 0.7, grain + 0.16 - 0.60 * v));
	float gleam = (1.0 - smoothstep(0.05, 0.42, abs(v + 0.32 - 0.12 * u))) * smoothstep(0.45, 0.8, fine);
	float core = (1.0 - smoothstep(0.10, 0.24, abs(v + 0.14))) * smoothstep(0.02, 0.12, u) * (0.72 + 0.28 * fine);  // 가운데 밝은 심: 발밑 판과 갈린다
	o = mix(o, light.rgb, max(max(gleam * 0.6, core), 0.6 * smoothstep(0.6, 1.0, u) * bristle));
	float rim = smoothstep(lim - 0.26, lim - 0.10, side) * (v > 0.0 ? 1.0 : 0.55) * (0.6 + 0.4 * bristle);
	o = mix(o, ink.rgb, rim);
	COLOR = vec4(o, a * c.a);
}
