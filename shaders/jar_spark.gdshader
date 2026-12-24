shader_type canvas_item;
render_mode blend_premul_alpha;
// 심지의 타는 끝 (PowderJarFx, 30): 네모 하나에 번지는 빛 · 틱마다 자리와 길이가 바뀌는 불똥 줄기 · 흰 심. UV = 가운데에서 -1·1.

uniform float t = 0.0;      // 튐 번호 (정수로 바뀜) — 줄기가 다시 뽑힌다
uniform float beat = 1.0;   // 빛의 떨림
uniform vec4 hot : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.68, 0.26, 1.0);
uniform vec4 body : source_color = vec4(0.89, 0.33, 0.10, 1.0);

varying vec2 q;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	q = UV;
}

void fragment() {
	float r = length(q);
	float a = atan(q.y, q.x) / TAU + 0.5;
	float ray = 0.0;
	for (int k = 0; k < 2; k++) {  // 줄기 두 벌 (굵은 일곱, 가는 열하나)
		float n = k == 0 ? 7.0 : 11.0;
		float c = floor(a * n);
		float o = h(vec2(c, t + float(k) * 31.0));
		float far = mix(0.25, k == 0 ? 0.95 : 0.7, o);
		float off = abs(fract(a * n) - 0.3 - 0.4 * h(vec2(t, c + 5.0))) / n * TAU * r;
		float wide = max((k == 0 ? 0.045 : 0.028) * (1.0 - r / far), 0.001);
		ray = max(ray, step(r, far) * (1.0 - smoothstep(wide * 0.35, wide, off)));
	}
	float seed = 1.0 - smoothstep(0.10, 0.17, r);
	float glow = pow(max(1.0 - r, 0.0), 2.6) * 0.75 * beat;
	vec3 c = mix(body.rgb, core.rgb, 1.0 - smoothstep(0.1, 0.55, r));
	vec4 o = vec4(c * glow, glow * 0.55);
	float s = max(ray, seed);
	vec3 sc = mix(core.rgb, hot.rgb, 1.0 - smoothstep(0.12, 0.55, r));
	COLOR = vec4(mix(o.rgb, sc, s), mix(o.a, 1.0, s));
}
