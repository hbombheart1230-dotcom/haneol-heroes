shader_type canvas_item;
// 아군 지원 몸 칸 붓 칠함·마름 (시험 12-16 안 가, AllyLook): 아틀라스 한 장에서 몸 칸(body_uv) 안만 —
// 칸 UV 축을 따라 먹이 칠해지고(reveal 0 → 1, 앞머리는 젖은 먹) 사라질 땐 마른 붓처럼 얇은 곳부터 갉아진다(erode 0 → 1).
// 다른 칸(포탄·연기·자취)은 그대로. 한 노드 한 재질이라 그리기 묶음은 그대로다. 잡음은 있는 것 (InkNoise).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 body_uv = vec4(0.0, 0.0, 0.5, 0.34);
uniform vec4 ink : source_color = vec4(0.06, 0.08, 0.14, 1.0);
uniform float reveal = 1.0;
uniform float erode = 0.0;
uniform vec2 axis = vec2(0.0, 1.0);
uniform float soft = 0.1;
uniform float jitter = 0.22;
uniform float wet_ink = 0.55;

void fragment() {
	vec4 c = COLOR;
	vec2 l = (UV - body_uv.xy) / body_uv.zw;
	if (l.x >= 0.0 && l.y >= 0.0 && l.x <= 1.0 && l.y <= 1.0 && (reveal < 0.999 || erode > 0.001)) {
		float n = texture(noise_tex, l * 2.7).r;
		vec2 ax = normalize(axis);
		float u = clamp(dot(l - vec2(0.5), ax) / (abs(ax.x) + abs(ax.y)) + 0.5, 0.0, 1.0);
		float front = reveal * (1.0 + soft * 2.0) - soft + (n - 0.5) * jitter;
		float shown = 1.0 - smoothstep(front - soft, front, u);
		float wet = smoothstep(front - soft * 3.0, front - soft * 0.4, u) * shown * step(reveal, 0.999);
		c.rgb = mix(c.rgb, ink.rgb, wet * wet_ink);
		float thr = erode * 1.25;
		float keep = smoothstep(thr * n, thr * n + 0.08, c.a * (0.55 + 0.45 * n));
		c.a *= shown * mix(1.0, keep, step(0.001, erode));
	}
	COLOR = c;
}
