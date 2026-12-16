shader_type canvas_item;
// 붓 획이 그어지듯 (시험 12-16 안 가, StrokeReveal): 한 장 그림을 '커지며 옅어지는 정지 그림' 대신
// 획 방향(UV 축)을 따라 먹이 칠해지고(draw-on) → 머문 뒤 → 마른 붓처럼 얇은 곳부터 갉아져 사라진다(erode).
// 진행은 노드마다 uniform (StrokeReveal.update가 매 프레임). 그림·잡음은 있는 것 (InkNoise).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.06, 0.08, 0.11, 1.0);
// 0~1: 획 앞머리가 간 몫 (1 = 다 칠함).
uniform float reveal = 1.0;
// 0~1: 마름 (1 = 다 갉아짐).
uniform float erode = 0.0;
// 획 방향 (UV): (1,0) = 왼→오른. 앞머리 가장자리 폭·잡음 흔들림.
uniform vec2 axis = vec2(1.0, 0.0);
uniform float soft = 0.12;
uniform float jitter = 0.18;
// 앞머리의 젖은 먹 (앞머리 띠가 먹빛으로 짙다).
uniform float front_ink = 0.45;
uniform float noise_uv = 2.3;
// 띠 꼬리 쪽(UV 축 작은 쪽)이 먼저 마르는 몫 (용 몸처럼 길 따라 흐르는 띠).
uniform float tail_dry = 0.0;
// 마름 세기: 1이면 잡음 높은 곳만, 2면 끝에 거의 다 갉아진다 (그림이 대부분 불투명이라 1보다 커야 보인다).
uniform float erode_gain = 2.0;
// 그리는 차례 (사임당 12-16): 0 = 모두 함께. 0보다 크면 짙은 먹 선(윤곽) 먼저, 색(날개·몸) 다음, 밝은 빛 마지막 — 픽셀마다 앞머리가 늦게 온다.
uniform float paint = 0.0;

void fragment() {
	vec4 c = COLOR;  // 그림 × 정점 색 (modulate)
	float n = texture(noise_tex, UV * noise_uv).r;
	float u = clamp(dot(UV - vec2(0.5), normalize(axis)) + 0.5, 0.0, 1.0);
	float rv = reveal;
	if (paint > 0.0) {
		float rank = smoothstep(0.08, 0.75, dot(c.rgb, vec3(0.299, 0.587, 0.114)));
		rv = clamp((reveal - rank * paint) / max(1.0 - paint, 0.001), 0.0, 1.0);
	}
	float front = rv * (1.0 + soft) + (n - 0.5) * jitter;
	float shown = 1.0 - smoothstep(front - soft, front, u);
	float wet = smoothstep(front - soft * 2.5, front - soft * 0.3, u) * shown * (1.0 - step(0.999, rv));
	c.rgb = mix(c.rgb, ink.rgb, wet * front_ink);
	// 마름: 반투명(얇은 붓)과 잡음 낮은 곳부터. 꼬리 쪽은 tail_dry만큼 먼저.
	float thr = clamp(erode * erode_gain + tail_dry * (1.0 - u), 0.0, erode_gain + 0.2);
	float keep = smoothstep(thr * n, thr * n + 0.08, c.a);
	c.a *= shown * keep;
	COLOR = c;
}
