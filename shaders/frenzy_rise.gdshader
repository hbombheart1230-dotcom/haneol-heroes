shader_type canvas_item;
// 광폭 기운 '피어오름' (FrenzyAuraFx): 몸 윤곽에서 나와 몸 뒤로 솟는 원소 기운. 뿌리는 field(FrenzyField: 윤곽에서 오른 만큼)에서 읽는다.
// 뿌리 쪽은 옅게 몸에 섞이고 바깥으로 갈수록 또렷하게 (12-23 "살짝 뜬다"). 원소색이 몸, 밝은 결이 속, 먹은 가장자리 가는 테만.
// UV (0,0) 왼쪽 위. 잡음 읽기 5번 (thin: 4번), 기운이 없는 자리는 한 번만 읽고 끝낸다.

uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color;
uniform vec4 deep_color : source_color;
uniform vec4 main_color : source_color;
uniform vec4 light_color : source_color;
uniform float strength = 1.0;
uniform float sparks = 0.0;
uniform float flow = 1.0;
uniform float lean = 0.0;
uniform float streak = 1.6;
uniform float seconds = 0.0;
// 차오름 (0~1), 무적 껍질 (0~1: 두껍고 높게), 걷힘 (1 → 0: 무적이 풀리는 순간).
uniform float level = 1.0;
uniform float shell = 0.0;
uniform float burst = 0.0;
// 혀 (1 = 핥는 혀, 0에 가까우면 먹 테 없이 위로 스러지는 가는 줄기, 밑은 들쭉날쭉 — 시마즈).
uniform float tongue = 1.0;
// 자리마다 솟는 키가 다른 정도 (거인은 크게).
uniform float jag = 0.6;
// 껍질이 풀린 뒤 남는 키 (껍질일 때를 1로).
uniform float rest = 0.68;
uniform bool thin = false;
// 칸 크기 ÷ 솟는 거리: 결 크기를 몸 크기와 무관하게. cells = 거인이면 결을 촘촘히.
uniform vec2 span = vec2(2.0, 2.4);
uniform float cells = 1.0;
uniform vec2 trail = vec2(0.0);
// 몸 앞에 겹치는 가는 획 (어깨·옷자락): 몸 위아래 (UV y), 가운데 x.
uniform bool front = false;
uniform vec3 torso = vec3(0.3, 0.95, 0.5);
// 발밑 땅에서 솟는 줄기의 반너비 (칸 너비의 몫).
uniform float foot = 0.2;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = seconds * flow;
	vec2 p = UV * span;
	float sway = texture(noise_tex, vec2(p.x * 0.13 + 0.3, p.y * 0.11 + t * 0.3)).r - 0.5;
	vec3 fd = texture(field, UV).rgb;
	if (!front) {  // 옆이 곧은 금으로 서지 않게 크게 굽이친다 (뿌리는 제자리)
		fd = texture(field, UV + vec2(sway * 0.55 / span.x, 0.0) * smoothstep(0.98, 0.7, fd.x)).rgb;
	}
	float up = (torso.y - UV.y) * span.y;  // 땅에서 오른 만큼 (솟는 거리 몫)
	float u = abs(UV.x - torso.z) / foot;  // 땅 줄기: 가운데가 높고 옆은 낮은 혀 (휘장처럼 나란히 서지 않게)
	float ground = smoothstep(1.05, 0.75, u) * step(-0.1, up) * step(up, 1.0);
	if ((fd.x < 0.012 && ground < 0.01) || (front && fd.y < 0.3)) {
		COLOR = vec4(0.0);
	} else {
		float s = 1.0 - fd.x;
		float q = clamp((torso.y - UV.y) * span.y - 0.72, 0.0, 1.2);  // 몸 위쪽부터 휜다
		float x = p.x - trail.x * span.x * q * q * 0.8 + sway * (0.4 * smoothstep(0.0, 0.5, up) + 0.4 * smoothstep(0.0, 0.8, q)) - lean * q * q * 0.5;
		float k = streak * cells;
		float fine = texture(noise_tex, vec2(x * 1.15 * k + 0.2, p.y * 0.067 * cells + t * 0.95)).r;
		float hair = thin ? fine : texture(noise_tex, vec2(x * 0.41 * k + 0.7, p.y * 0.036 * cells + t * 0.6)).r;
		float lick = texture(noise_tex, vec2(x * 0.68 * cells + 0.1, p.y * 0.124 * cells + t * 0.8)).r;
		float br = mix(fine, hair, 0.55);
		float wisp = 1.0 - tongue;
		if (front) {  // 어깨와 옷자락에만 가는 획 한둘, 무적 동안 허리 아래를 조금 더
			float y = (UV.y - torso.x) / max(torso.y - torso.x, 0.01);
			float side = abs(UV.x - torso.z) * span.x;
			float shoulder = smoothstep(0.10, 0.18, y) * smoothstep(0.38, 0.26, y) * smoothstep(0.14, 0.26, side);
			float hem = smoothstep(0.74, 0.88, y);
			float line = smoothstep(0.62, 0.67, br) * smoothstep(0.52, 0.62, lick);
			float wrap = smoothstep(0.54, 0.64, br) * smoothstep(0.6, 0.9, y) * max(shell, burst);
			COLOR = vec4(mix(main_color.rgb, light_color.rgb, smoothstep(0.62, 0.72, br)),
				max(line * max(shoulder, hem) * 0.6, wrap * 0.5) * strength * level * smoothstep(0.3, 0.8, fd.y));
		} else {
			float top = texture(noise_tex, vec2(x * 0.42 * cells + 0.5, p.y * 0.012 + t * 0.12)).r;
			float hold = max(shell, burst * burst);
			float len = clamp(0.62 + (top - 0.5) * 2.4 * jag + 0.38 * hold, 0.42, 1.05) * mix(rest, 1.0, hold) * mix(0.3, 1.0, level);
			// 끝까지 남은 길: 뿌리 지도의 끝(fd.x = 0)이나 칸 끝에 닿기 전에 혀마다 제 높이에서 좁아져 뾰족하게 끝난다
			// (12-25 사용자 "불꽃 끝이 잘린다": 껍질·걷힘 동안은 len이 1을 넘어 혀가 지도 끝에서 평평하게 끊겼다).
			float side = min(UV.x, 1.0 - UV.x) * span.x;
			float tn = x * 2.1 * cells + top * 1.0;  // 혀의 번호와 그 안의 자리 (가운데 0, 골 1): 넓은 덩어리도 뾰족한 혀 여럿으로 갈라져 끝난다
			float tip_h = 0.2 + 0.32 * hash(vec2(floor(tn), 3.0));  // 혀마다 끝나는 키가 다르다. 칸 위(-0.16)는 더 일찍: 총을 머리 위로 들면 뿌리가 칸 위까지 닿는다 (시마즈)
			float gap_end = mix(tip_h, 0.92, pow(abs(fract(tn) - 0.5) * 2.0, 0.6)) * mix(0.55, 1.0, tongue);
			float room = min(min(fd.x, UV.y * span.y - 0.16) * 1.8 - gap_end, side * 1.8 - mix(0.2, 0.38, tongue));
			float e = min(len - s, room) / 0.24 + (lick - 0.5) * 3.2 * tongue * smoothstep(0.05, 0.5, s) * (1.0 - 0.3 * shell) + (br - 0.5) * 1.6;
			float a = smoothstep(0.0, 0.25 + 0.6 * wisp, e) * smoothstep(0.012, 0.07, fd.x);
			a *= mix(0.55, 1.0, smoothstep(0.0, 0.14, s));  // 뿌리는 옅게
			a *= mix(0.45 + 0.3 * shell, 1.0, smoothstep(0.34, 0.48, br + 0.06));  // 마른 붓 결
			a *= (1.0 - 0.6 * wisp * smoothstep(0.3, 1.0, s)) * (1.0 - 0.75 * wisp * (1.0 - smoothstep(0.42, 0.54, br)));
			a *= smoothstep(0.36, 0.86, fd.z + (br - 0.5) * 0.6);
			float low = smoothstep(-0.02, 0.09, up - (0.1 + 0.55 * wisp) * u * u + (br - 0.5) * 0.24 - wisp * 0.7 * smoothstep(0.3, 0.7, 0.6 * lick + 0.4 * br));  // 밑동은 둥글게: 옆 줄기는 발 뒤에서. 가는 줄기는 밑을 위로만 들쭉날쭉하게 (아래로 내리면 칸 끝에서 네모로 잘린다)
			float tip = 0.62 - 0.5 * u * u + (lick - 0.5) * 1.5 + (br - 0.5) * 0.5 - up;  // 줄기마다 키가 다르다
			float g = ground * smoothstep(0.0, 0.4, tip) * low * mix(0.2, 1.0, smoothstep(0.42, 0.56, br)) * 0.8;
			e = g > a * low ? clamp(tip * 2.5, 0.35, 1.2) : e;
			a = max(a * low, g);
			a *= smoothstep(0.0, 0.07, min(side, UV.y * span.y));  // 칸 끝의 마지막 안전줄 (꼴은 위의 room이 만든다)
			float core = smoothstep(0.2, 1.6, e) * 0.55 + (br - 0.5) * 2.6 + 0.3 * burst;
			vec3 col = mix(deep_color.rgb, main_color.rgb, smoothstep(-0.05, 0.3, core));
			col = mix(col, light_color.rgb, smoothstep(0.45, 0.9, core));
			col = mix(col, ink.rgb, (1.0 - smoothstep(0.12, 0.34, e)) * ink.a * tongue);
			if (sparks > 0.0) {
				vec2 n = vec2(p.x * 5.0, (p.y + t * 1.1) * 5.0);
				vec2 c = floor(n);
				vec2 d = fract(n) - 0.5 - (vec2(hash(c + 7.0), hash(c + 3.0)) - 0.5) * 0.6;
				float z = step(1.0 - 0.12 * sparks, hash(c)) * (1.0 - smoothstep(0.06, 0.18, length(d))) * smoothstep(0.012, 0.2, fd.x);
				col = mix(col, light_color.rgb, z);
				a = max(a, z);
			}
			COLOR = vec4(col, a * strength * level * (1.0 - 0.35 * burst));
		}
	}
}
