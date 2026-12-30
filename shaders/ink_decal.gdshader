shader_type canvas_item;
// 그려진 기술 이펙트: 수명(정점 색 알파)이 줄면 잡음 모양대로 먹이 번지듯 사라지고, 사라지는 가장자리는 먹색.
// 떠 있는 동안 그림 속이 움직인다 (디아블로 3식: 잡음을 흘려 UV를 흔듦 = 일렁임, 수명에 따라 가운데가 감김 = 흐름).
// 정점 색 채널 (VfxRamp.pack이 싣는다): r = 밝기 (강화 단계), g = 일렁임 ×0.5 (+0.5면 영웅 색 띠 켬),
// b = (색 띠 줄 + 감김/4 ×0.99) / 4, a = 남은 수명. g = b = 0이면 예전과 같은 정지 그림.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.09, 0.09, 0.11, 1.0);
// 수명이 이 비율 아래로 내려가야 번지기 시작한다 (그 전에는 온전한 그림).
uniform float dissolve_from = 0.5;
// 통째 사라짐 (12-22, VfxWholeFade 층만): 잡음 갉음·먹 가장자리 없이 수명 따라 알파로 옅어짐.
uniform bool whole_fade = false;
// 사라지는 가장자리 폭과 먹 물들임 세기.
uniform float edge = 0.12;
uniform float edge_ink = 0.6;
// 잡음 무늬 배율 (클수록 잘게 번진다).
uniform float noise_uv = 1.7;
// 일렁임: 흔드는 폭(UV), 잡음이 흐르는 속도(초당 UV), 잡음 크기 배율.
uniform float flicker_amp = 0.035;
uniform vec2 flicker_speed = vec2(0.35, -0.22);
uniform float flicker_scale = 1.3;
// true면 정점 색 rgb를 그대로 색으로 곱한다 (베인 자국·바늘처럼 색을 입히는 붓 그림, 움직임 없음).
uniform bool tinted = false;
// 겹 (시험, 기본 끔 — 사용자 OK 전): 한 장 그림에 빛 심·바깥 그라데이션·흐르는 가장자리를 셰이더로 (그리기 호출 그대로).
// 디아블로 3 잡음 곱·롤 '가운데 밝게, 가장자리 중간 톤' (build/plan/skill_vfx_benchmark.md).
uniform bool layered = false;
// 영웅 색 띠 한 장 (VfxRamp.atlas: 줄마다 영웅 하나). 정점 색 g ≥ 0.5인 그림만 쓴다.
uniform sampler2D ramp_tex : filter_linear, repeat_disable;
uniform float ramp_mix = 0.8;    // 그림 색을 띠 색으로 바꾸는 몫 (붓 결은 밝기로 남는다)
uniform float ramp_flash = 0.0;  // 안 다: 나오는 순간 흰 번쩍 (수명 앞 18%)
uniform float ramp_cool = 0.35;  // 수명이 줄수록 띠를 어두운 쪽으로 미는 몫 (빛이 식는다)
uniform float core_gain = 1.6;   // 밝은 곳을 더 밝게 (빛 심), 수명 앞쪽일수록 세게
uniform float rim_dark = 0.6;   // 그림 바깥쪽일수록 rim_tint로 (바깥 그라데이션)
uniform vec4 rim_tint : source_color = vec4(0.05, 0.16, 0.26, 1.0);  // 가장자리가 물드는 색 (순신 시험: 깊은 바다)
uniform float flow_cut = 0.85;   // 반투명 가장자리를 흐르는 잡음으로 갉아냄 (일렁이는 가장자리)
uniform vec2 flow_speed = vec2(0.18, -0.13);
// 붓 획 그어짐 (StrokeReveal, 칠함 층만): 꼭짓점 알파 = 칠함 진행(0→1) — 그 동안 수명은 가득. 가운데에서 바깥으로 젖은 먹 앞머리가 번져 나간다.
uniform bool reveal_mode = false;
uniform float reveal_soft = 0.22;
uniform float reveal_jitter = 0.35;
uniform float reveal_front_ink = 0.35;
uniform float reveal_life = 0.85;  // 칠하는 동안 색 계산에 쓰는 수명 (1이면 띠 그림 '나오는 번쩍'이 가득 하얗게 뜬다)
// 그리는 차례 (사임당 12-16, StrokeReveal paint): 0 = 모두 함께 (순신·광개토). 0보다 크면 픽셀마다 늦게 — 그려질 색의 밝기로
// 짙은 먹 선(가지·윤곽) 먼저, 색(꽃잎·날개) 다음, 밝은 빛 마지막. reveal_paper_first면 한지 바탕 먼저 → 먹 선 → 색 (두루마리).
// reveal_radial = false면 가운데에서 번지는 앞머리 없이 차례만 (조각·두루마리는 펼침이 자리를 맡는다).
uniform float reveal_paint = 0.0;
uniform bool reveal_radial = true;
uniform bool reveal_paper_first = false;

// 판정 밖 옅게 (12-23, ArtTrim 층만 켬): area = 판정 가운데 xy·반지름·반각 (세계 px, 반각 3.1 이상 = 원).
uniform bool area_on = false;
uniform vec4 area = vec4(0.0);
uniform vec2 area_dir = vec2(1.0, 0.0);
uniform float area_out = 0.35;
uniform float area_soft = 70.0;

varying vec4 vcol;
varying vec2 world_pos;

void vertex() {
	vcol = COLOR;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float va = reveal_mode ? reveal_life : vcol.a;  // 수명 (칠함 층은 거의 가득)
	vec2 uv = UV;
	bool ramped = !tinted && vcol.g >= 0.5;
	float row = tinted ? 0.0 : floor(vcol.b * 42.0 + 0.001);  // VfxRamp.ROWS (띠 칸 스물하나 × 기본·짙은 띠)
	bool army = ramped && row >= 12.0;  // VfxRamp.ARMY_SLOT × 2: 군대 색 — 띠 색만 (영웅 겹 없음)
	float twist = tinted ? 0.0 : max(fract(vcol.b * 42.0 + 0.001) * 4.0 - 0.004, 0.0);  // 0.001 치우침을 빼서 감김 없는 그림은 0 (분기 건너뜀)
	float flick = tinted ? 0.0 : (ramped ? vcol.g - 0.5 : vcol.g) * 2.0;
	if (twist > 0.0) {
		// 감김: 가운데일수록 많이 돌아 (수명이 줄수록 더) 소용돌이처럼 흘러 들어간다.
		vec2 c = uv - vec2(0.5);
		float r = length(c);
		float a = twist * (1.0 - clamp(va, 0.0, 1.0)) * (1.0 - smoothstep(0.0, 0.55, r));
		float s = sin(a);
		float co = cos(a);
		uv = vec2(c.x * co - c.y * s, c.x * s + c.y * co) + vec2(0.5);
	}
	if (flick > 0.0) {
		// 잡음은 흑백이라 x·y를 서로 다른 자리에서 읽는다 (저사양: 두 번만 읽음).
		vec2 p = uv * flicker_scale + TIME * flicker_speed;
		vec2 n = vec2(texture(noise_tex, p).r, texture(noise_tex, p.yx * 0.83 + vec2(0.37, 0.71)).r);
		uv += (n - 0.5) * flicker_amp * flick;
	}
	vec4 t = texture(TEXTURE, uv);
	float n = texture(noise_tex, UV * noise_uv).r;
	float life = clamp(va / max(dissolve_from, 0.001), 0.0, 1.0) * (1.0 + edge);
	float keep = smoothstep(n, n + 0.04, life);
	float burn = 1.0 - smoothstep(n + 0.04, n + edge, life);
	if (whole_fade) {
		keep = smoothstep(0.0, max(dissolve_from, 0.001), va);
		burn = 0.0;
	}
	vec3 tint = tinted ? vcol.rgb : vec3(vcol.r);
	vec3 col = mix(t.rgb * tint, ink.rgb, burn * edge_ink);
	float alpha = t.a * keep;
	if (army) {  // 회색 붓 그림을 군대 색 띠로 (밝기 → 띠 색, 수명이 줄면 어두운 쪽), 사라지는 가장자리는 먹색
		float x = clamp(dot(t.rgb, vec3(0.299, 0.587, 0.114)) - ramp_cool * (1.0 - clamp(va, 0.0, 1.0)), 0.01, 0.99);
		vec4 rt = texture(ramp_tex, vec2(x, (row + 0.5) / 42.0));  // 알파 = 1 - VfxRamp.solid
		vec3 rc = rt.rgb * vec3(vcol.r);
		col = mix(rc, ink.rgb, burn * edge_ink);
		alpha = mix(smoothstep(0.15, 0.6, t.a) * keep, alpha, rt.a);
	} else if ((layered || ramped) && !tinted) {
		// 그림 모양 안쪽 정도 (둘레 네 점의 알파 평균): 안쪽 = 빛 심, 바깥 = 바다색으로 물들고 흐르며 갉아짐. 고리·띠 모양에도 맞는다.
		float o = 0.022;
		float inner = (texture(TEXTURE, uv + vec2(o, 0.0)).a + texture(TEXTURE, uv - vec2(o, 0.0)).a
			+ texture(TEXTURE, uv + vec2(0.0, o)).a + texture(TEXTURE, uv - vec2(0.0, o)).a) * 0.25;
		inner = smoothstep(0.35, 0.95, inner * t.a);
		float lum = dot(t.rgb, vec3(0.299, 0.587, 0.114));
		float life_a = clamp(va, 0.0, 1.0);
		if (ramped) {  // 그라데이션 맵: 밝기로 띠 색을 찾고, 수명이 줄수록 어두운 쪽으로 (식는 빛)
			float x = clamp(lum - ramp_cool * (1.0 - life_a), 0.01, 0.99);
			vec3 rc = texture(ramp_tex, vec2(x, (row + 0.5) / 42.0)).rgb * vec3(vcol.r);
			col = mix(mix(col, rc, ramp_mix), ink.rgb, burn * edge_ink);  // 사라지는 먹 가장자리는 다시 먹색
			col += vec3(ramp_flash * smoothstep(0.82, 1.0, life_a));
		}
		float hot = smoothstep(0.5, 0.95, lum) * inner;
		col += col * hot * core_gain * (0.4 + 0.6 * life_a);
		col = mix(col, col * rim_tint.rgb * 2.2, rim_dark * (1.0 - inner));
		float f = texture(noise_tex, UV * 2.1 + TIME * flow_speed).r * texture(noise_tex, UV * 4.2 - TIME * flow_speed * 1.7).r * 2.0;
		alpha *= mix(smoothstep(f * flow_cut, f * flow_cut + 0.22, t.a), 1.0, inner);
	}
	if (reveal_mode) {
		float rn = texture(noise_tex, UV * noise_uv * 1.3 + vec2(0.31, 0.17)).r;
		float pr = vcol.a;
		if (reveal_paint > 0.0) {
			float rank = smoothstep(0.08, 0.75, dot(col, vec3(0.299, 0.587, 0.114)));  // 짙은 먹 → 색 → 밝은 빛
			if (army && row >= 24.0) {  // 새 원소 띠(칸 12~): 띠 색이 밝아도 늦게 칠해지지 않게 그림 밝기로 차례 (군대 띠와 같은 빠르기, 12-27)
				rank = smoothstep(0.0, 1.1, dot(t.rgb, vec3(0.299, 0.587, 0.114)));
			}
			if (reveal_paper_first) {  // 한지 → 먹 선 → 색 (그림 원래 색으로)
				float mx = max(t.r, max(t.g, t.b));
				float sat = (mx - min(t.r, min(t.g, t.b))) / max(mx, 0.001);
				float dark = 1.0 - smoothstep(0.18, 0.5, dot(t.rgb, vec3(0.299, 0.587, 0.114)));
				rank = max(smoothstep(0.14, 0.4, sat) * smoothstep(0.12, 0.3, mx), dark * 0.45);
			}
			pr = clamp((vcol.a - rank * reveal_paint) / max(1.0 - reveal_paint, 0.001), 0.0, 1.0);
		}
		if (reveal_radial) {
			float front = pr * (1.45 + reveal_soft) - (rn - 0.5) * reveal_jitter;
			float r = length(UV - vec2(0.5)) * 2.0;
			alpha *= 1.0 - smoothstep(front - reveal_soft, front, r);
			col = mix(col, ink.rgb, reveal_front_ink * (1.0 - smoothstep(0.0, reveal_soft * 1.5, front - r)) * (1.0 - pr));
		} else {  // 차례만: 붓이 닿는 자리마다 잡음 결로 (젖은 먹 앞머리 조금)
			float th = rn * 0.8;
			alpha *= smoothstep(th, th + 0.2, pr);
			col = mix(col, ink.rgb, reveal_front_ink * (1.0 - smoothstep(th + 0.2, th + 0.45, pr)) * step(0.001, pr));
		}
	}
	if (area_on) {
		vec2 p = world_pos - area.xy;
		float r = length(p);
		float away = r - area.z;
		if (area.w < 3.1) {
			away = max(away, (acos(clamp(dot(p / max(r, 0.001), area_dir), -1.0, 1.0)) - area.w) * r);
		}
		alpha *= mix(1.0, area_out, smoothstep(0.0, area_soft, away));
	}
	COLOR = vec4(col, alpha);
}
