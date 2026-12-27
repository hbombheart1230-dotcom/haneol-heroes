shader_type canvas_item;
// 마른 붓으로 그은 얼음 송곳 (IceSpikes.roughen, 이만주 내려찍기 33): 옆면과 끝으로 갈수록 붓털이 갈라져 바닥이 비친다. 먹은 그늘 쪽 가장자리에만 얇게.
// UV = (가로 -1..1 × 폭, 뿌리 0 → 끝 1), COLOR = (씨앗, 밝기, 폭, 옅음). 송곳 전부가 그리기 한 번.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.05, 0.16, 0.22, 1.0);
uniform vec4 deep : source_color = vec4(0.12, 0.45, 0.62, 1.0);
uniform vec4 body : source_color = vec4(0.33, 0.73, 0.88, 1.0);
uniform vec4 light : source_color = vec4(0.9, 0.97, 1.0, 1.0);

varying vec4 c;

void vertex() {
	c = COLOR;
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.3) / 0.4, 0.0, 1.0);
}

void fragment() {
	float v = UV.x / max(c.b, 0.001);
	float u = UV.y;
	float bristle = hair(vec2(v * 0.115 + c.r * 7.3, u * 0.03 + c.r * 3.1));   // 길이 따라 뻗은 털 결
	float fine = hair(vec2(v * 0.34 + c.r * 5.7, u * 0.07 - c.r * 2.3));
	float grain = bristle * 0.6 + fine * 0.4;
	float side = abs(v);
	float lim = 1.0 - 0.34 * fine * (0.35 + 0.65 * u);                           // 옆면이 들고 난다
	float a = 1.0 - smoothstep(lim - 0.10, lim, side);
	float dry = 0.55 * smoothstep(0.45, 1.0, u) + 0.35 * smoothstep(0.55, 1.0, side) + 0.10 * c.g;
	a *= smoothstep(dry - 0.10, dry + 0.10, grain + 0.16);                        // 마른 데는 털 사이가 빈다
	vec3 o = mix(deep.rgb, body.rgb, smoothstep(0.15, 0.75, grain + 0.25 - 0.35 * v + 0.2 * c.g));
	float gleam = (1.0 - smoothstep(0.05, 0.30, abs(v + 0.30 - 0.12 * u))) * smoothstep(0.30, 0.62, fine);
	o = mix(o, light.rgb, max(gleam * 0.9, 0.55 * smoothstep(0.72, 1.0, u) * bristle));
	float rim = smoothstep(lim - 0.26, lim - 0.12, side) * (v > 0.0 ? 0.85 : 0.35);
	o = mix(o, ink.rgb, rim);
	COLOR = vec4(o, a * c.a);
}
