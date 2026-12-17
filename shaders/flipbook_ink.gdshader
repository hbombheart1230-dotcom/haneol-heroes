shader_type canvas_item;
// 여러 장 효과 (FlipbookFx) 위 붓 층: ink_stroke와 같은 칠함·마름 식을 칸 안 UV로 (Sprite2D hframes면 UV가 아틀라스 전체라서
// 칸 사각 cell로 0~1에 다시 맞춘다). 칸이 넘어가며 모양이 바뀌고, 이 층은 처음 칠해짐·끝 마름만 맡는다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.06, 0.08, 0.11, 1.0);
// 지금 칸의 아틀라스 UV 사각 (x, y, w, h).
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reveal = 1.0;
uniform float erode = 0.0;
uniform vec2 axis = vec2(1.0, 0.0);
uniform float soft = 0.12;
uniform float jitter = 0.18;
uniform float front_ink = 0.45;
uniform float noise_uv = 2.3;
uniform float erode_gain = 2.0;
// 장 사이 섞기 (방법 3 가벼운 판, 12-17): 다음 칸 UV 사각·섞는 몫·바깥으로 미는 몫 (방사 흐름). mix_k 0이면 예전 그대로.
uniform vec4 next_cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float mix_k = 0.0;
uniform float flow_push = 0.0;

vec4 cell_tex(sampler2D t, vec4 r, vec2 l) {
	vec2 cl = clamp(l, vec2(0.0), vec2(1.0));
	float inside = step(abs(l.x - cl.x) + abs(l.y - cl.y), 0.0001);
	return texture(t, r.xy + cl * r.zw) * inside;
}

void fragment() {
	vec4 c = COLOR;
	vec2 luv = (UV - cell.xy) / max(cell.zw, vec2(0.0001));
	if (mix_k > 0.0) {  // 지금 칸은 조금 커지며(바깥으로 흘러) 다음 칸은 조금 작은 데서 다가오며 겹친다
		vec2 d = luv - vec2(0.5);
		vec4 a = cell_tex(TEXTURE, cell, vec2(0.5) + d / (1.0 + flow_push * mix_k));
		vec4 b = cell_tex(TEXTURE, next_cell, vec2(0.5) + d * (1.0 + flow_push * (1.0 - mix_k)));
		vec4 m = mix(a, b, mix_k);
		c = m;  // 칸 그림 그대로 (FlipbookFx 노드 modulate는 셰이더 밖에서 곱해짐)
	}
	float n = texture(noise_tex, luv * noise_uv).r;
	float u = clamp(dot(luv - vec2(0.5), normalize(axis)) + 0.5, 0.0, 1.0);
	float front = reveal * (1.0 + soft) + (n - 0.5) * jitter;
	float shown = 1.0 - smoothstep(front - soft, front, u);
	float wet = smoothstep(front - soft * 2.5, front - soft * 0.3, u) * shown * (1.0 - step(0.999, reveal));
	c.rgb = mix(c.rgb, ink.rgb, wet * front_ink);
	float thr = clamp(erode * erode_gain, 0.0, erode_gain + 0.2);
	float keep = smoothstep(thr * n, thr * n + 0.08, c.a);
	c.a *= shown * keep;
	COLOR = c;
}
