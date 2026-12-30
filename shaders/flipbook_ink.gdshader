shader_type canvas_item;
// 여러 장 효과 공용 재생 셰이더 (FlipbookFx, 12-17 · 조사 fx_methods_research_12-17 1위 A + 셰이더 층). 다른 세션도 이 파일 하나를 쓴다.
// 칸 출처와 상관없다 (Codex 시트 · 영상에서 뽑은 칸 · 3D 구운 칸 — 모두 아틀라스 칸). 칸 사각 cell로 칸 안 UV(0~1)를 다시 만든다.
// 층 (모두 기본값이면 꺼짐 = 예전 그대로):
//   ① 끊어 치기 (on twos): 셰이더 쪽 움직임(끓음 잡음)을 step_fps 박자로 끊는다 (칸 넘김 자체는 FlipbookData.fps).
//   ② 끓는 선: 칸 안 UV를 잡음으로 boil_px만큼 흔든다 (박자마다 잡음이 바뀜 → 손그림 선 떨림).
//   ③ 칠함·마름: reveal(축 따라 그어짐) · erode(잡음 문턱으로 마른 붓처럼 갉아짐) + 갉아지는 가장자리를 burn_ramp(그라디언트 맵)로 물들임.
//   ④ 오버슈트: 노드 크기 곡선이라 셰이더 밖 (FlipbookFx).
//   ⑤ 빛 한 층: 밝은 곳(luma ≥ glow_from)에 glow만큼 빛을 더한다 (가산, 그리기 호출 늘지 않음).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.06, 0.08, 0.11, 1.0);
// 지금 칸의 아틀라스 UV 사각 (x, y, w, h).
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
// 칸 한 변 px (끓음 px → UV).
uniform float cell_px = 256.0;
// 노드 나이 (게임 시간 초, FlipbookFx가 넘김; TIME은 멈춤·느린 시간을 따르지 않아서).
uniform float age = 0.0;
// ① 끊어 치기 박자 (0이면 끊지 않음).
uniform float step_fps = 12.0;
// ② 끓는 선 (px, 0 = 끔) · 잡음 크기.
uniform float boil_px = 0.0;
uniform float boil_scale = 3.0;
// ③ 칠함·마름.
uniform float reveal = 1.0;
uniform float erode = 0.0;
uniform vec2 axis = vec2(1.0, 0.0);
uniform float soft = 0.12;
uniform float jitter = 0.18;
uniform float front_ink = 0.45;
uniform float noise_uv = 2.3;
uniform float erode_gain = 2.0;
// 흐름 섞기 (FlipbookData.flow, 방법 3): 지금 칸을 흐름 쪽으로 blend만큼, 다음 칸을 거꾸로 (1 − blend)만큼 밀어 섞는다.
uniform bool use_flow = false;
uniform sampler2D flow_tex : filter_linear, repeat_disable;
uniform vec4 next_cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float blend = 0.0;
uniform float flow_scale = 0.0;
// 장 사이 섞기 (방법 3 가벼운 판, 12-17): 다음 칸 UV 사각·섞는 몫·바깥으로 미는 몫 (방사 흐름). mix_k 0이면 예전 그대로.
uniform float mix_k = 0.0;
uniform float flow_push = 0.0;

// 칸 r 안 좌표 l → 아틀라스 UV (xy) + 칸 안이면 1 밖이면 0 (z). TEXTURE는 보조 함수에 넘기지 않는다
// (shader_compiler custom_samplers 오류, GPT-6.3 검토 12-19) — 샘플링은 fragment에서 직접.
vec3 cell_uv(vec4 r, vec2 l) {
	vec2 cl = clamp(l, vec2(0.0), vec2(1.0));
	float inside = step(abs(l.x - cl.x) + abs(l.y - cl.y), 0.0001);
	return vec3(r.xy + cl * r.zw, inside);
}

// 갉아지는 가장자리 폭 (0 = 끔) · 그라디언트 맵 (왼쪽 = 가장자리 바로, 오른쪽 = 안쪽; 비면 ink 한 색).
uniform float burn_width = 0.0;
uniform bool use_ramp = false;
uniform sampler2D burn_ramp : source_color, repeat_disable, filter_linear;
// ⑤ 빛 한 층.
uniform float glow = 0.0;
uniform float glow_from = 0.6;
// 색만 다시 칠하기 (FlipbookData.tone): 밝기로 띠에서 색을 찾는다.
uniform bool use_tone = false;
uniform vec3 tone_range = vec3(0.0, 1.0, 1.0);  // 그림의 낮은 값·높은 값·굽이 → 띠의 0~1
uniform sampler2D tone_tex : source_color, repeat_disable, filter_linear;
uniform vec4 glow_color : source_color = vec4(1.0, 0.98, 0.92, 1.0);

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	float t = step_fps > 0.0 ? floor(age * step_fps) / step_fps : age;
	vec2 luv = (UV - cell.xy) / max(cell.zw, vec2(0.0001));
	vec2 uv = UV;
	if (boil_px > 0.0) {
		vec2 seed = vec2(t * 7.13, t * 3.71);
		vec2 wob = vec2(texture(noise_tex, luv * boil_scale + seed).r, texture(noise_tex, luv * boil_scale + seed.yx + 0.5).r) - 0.5;
		vec2 lw = clamp(luv + wob * 2.0 * boil_px / max(cell_px, 1.0), vec2(0.0), vec2(1.0));
		uv = cell.xy + lw * cell.zw;
	}
	vec4 c = texture(TEXTURE, uv) * vcol;
	if (use_flow) {  // 흐름 섞기 (방법 3): 끓음 뒤 칸 안 UV에서 지금·다음 칸을 흐름 따라 밀어 섞는다
		vec2 lw = (uv - cell.xy) / max(cell.zw, vec2(0.0001));
		vec2 f = (texture(flow_tex, UV).rg - vec2(0.5)) * 2.0 * flow_scale;
		vec4 a = texture(TEXTURE, cell.xy + clamp(lw - f * blend, 0.0, 1.0) * cell.zw);
		vec4 b = texture(TEXTURE, next_cell.xy + clamp(lw + f * (1.0 - blend), 0.0, 1.0) * next_cell.zw);
		c = mix(a, b, blend) * vcol;
	} else if (mix_k > 0.0) {  // 장 사이 섞기 (방법 3 가벼운 판): 지금 칸은 조금 커지며(바깥으로 흘러) 다음 칸은 조금 작은 데서 다가오며 겹친다
		vec2 d = luv - vec2(0.5);
		vec3 ua = cell_uv(cell, vec2(0.5) + d / (1.0 + flow_push * mix_k));
		vec3 ub = cell_uv(next_cell, vec2(0.5) + d * (1.0 + flow_push * (1.0 - mix_k)));
		vec4 a = texture(TEXTURE, ua.xy) * ua.z;
		vec4 b = texture(TEXTURE, ub.xy) * ub.z;
		c = mix(a, b, mix_k) * vcol;
	}
	if (use_tone) {
		float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		lum = pow(clamp((lum - tone_range.x) / (tone_range.y - tone_range.x), 0.0, 1.0), tone_range.z);
		c.rgb = texture(tone_tex, vec2(lum, 0.5)).rgb;
	}
	float n = texture(noise_tex, luv * noise_uv).r;
	float u = clamp(dot(luv - vec2(0.5), normalize(axis)) + 0.5, 0.0, 1.0);
	float front = reveal * (1.0 + soft) + (n - 0.5) * jitter;
	float shown = 1.0 - smoothstep(front - soft, front, u);
	float wet = smoothstep(front - soft * 2.5, front - soft * 0.3, u) * shown * (1.0 - step(0.999, reveal));
	c.rgb = mix(c.rgb, ink.rgb, wet * front_ink);
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb += glow_color.rgb * glow * smoothstep(glow_from, 1.0, luma);
	float thr = clamp(erode * erode_gain, 0.0, erode_gain + 0.2);
	float cut = thr * n;
	float keep = smoothstep(cut, cut + 0.08, c.a);
	if (burn_width > 0.0 && erode > 0.0) {
		float edge = 1.0 - smoothstep(cut + 0.08, cut + 0.08 + burn_width, c.a);  // 갉아지기 직전 띠
		vec3 bc = use_ramp ? texture(burn_ramp, vec2(clamp(1.0 - edge, 0.0, 1.0), 0.5)).rgb : ink.rgb;
		c.rgb = mix(c.rgb, bc, edge * keep);
	}
	c.a *= shown * keep;
	COLOR = c;
}
