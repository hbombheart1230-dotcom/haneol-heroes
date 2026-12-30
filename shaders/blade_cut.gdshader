shader_type canvas_item;
// 낫이 벤 자국 한 획 (29, BladeCutFx): 바깥 가장자리 = 가늘고 밝은 날 선, 안쪽으로 갈수록 풀빛이 옅어지며 갈라지는 붓결.
// 한쪽 끝 → 다른 끝으로 그어지고 꼬리부터 마른다. 같은 그물 안의 잘린 풀잎은 꼭짓점에서 날린다 (그리기 한 번).
// UV.x = 길 (0 → 1), UV.y = 날에서 안쪽으로 잰 px (바깥은 음수). UV.x가 2 이상이면 풀잎: 귀 번호 0~3, UV.y = 놓인 길 몫, COLOR = (방향, 빠르기, 돎, 크기).
#include "res://shaders/flow_common.gdshaderinc"

uniform float head = 1.0;   // 끝이 간 몫
uniform float burn = 0.0;   // 마른 몫 (꼬리부터)
uniform float age = 0.0;    // 나온 뒤 초
uniform float band_w = 150.0;
uniform float len = 320.0;
uniform float depth = 0.62; // 획 깊이 (띠 폭의 몫)
uniform float edge_px = 6.0;
uniform float blunt = 0.0;  // 양 끝의 뭉툭함
uniform float crack = 0.0;  // 남는 가는 금의 진하기
uniform float crack_reach = 0.6; // 금이 안쪽으로 뻗는 길이 (띠 폭의 몫)
uniform float drift = 0.0;  // 날 뒤로 따라붙는 눈발의 진하기
uniform float drift_reach = 0.9;
uniform float drift_time = 0.45;
uniform float settled = 0.0; // 눈발이 가라앉은 몫
uniform float cracked = 0.0; // 금이 사라진 몫
uniform float hump_pow = 1.25;
uniform float span = 2.0;   // 한 번에 보이는 길이 (길의 몫)
uniform float cover = 0.0;  // 안쪽 붓결 채움
uniform float inner_fade = 0.7; // 안쪽으로 갈수록 비치는 몫
uniform float bristle = 0.0;    // 마른 붓털: 몸이 가는 결로 갈라지는 세기 (0 = 없음)
uniform float tail_split = 0.0; // 갈필 꼬리: 뒤쪽이 가는 결로 갈라져 사라짐
uniform float bristle_n = 1.0;  // 그 결의 촘촘함
uniform float draw_t = 0.08;
uniform float rough = 0.0;      // 거친 붓 (33, 매끈하게 닫힌 날 금지): 가장자리 톱니, 끊기는 날 선, 갈라지는 끝. 0 = 그대로
uniform float press = 0.0;      // 한 붓 획 (39): 떨림을 긴 붓결로 (잡음을 촘촘히 읽어 생기던 같은 간격의 톱니 없음), 날 선은 시작이 굵고 끝이 가늘게
uniform sampler2D brush_tex : source_color, repeat_disable, filter_linear;  // 순신 기술 붓 (파도격 wave_band): 모양은 그대로 두고 색·붓결만 읽는다 (길이 따라 한 번 늘림)
uniform float brush_k = 0.0;
uniform sampler2D crest_tex : source_color, repeat_disable, filter_linear;  // 위쪽 물마루 가장자리 띠 (wave_crest_strip)
uniform float crest_w = 0.28;  // 앞날 띠의 폭 (초승달 굵기의 몫)
uniform float leaf_life = 0.6;
uniform float leaf_px = 13.0;
uniform float leaf_fly = 110.0;
uniform float leaf_fat = 0.17;
varying float leaf;
varying vec3 leaf_c;
varying vec2 flake;

void vertex() {
	leaf = 0.0;
	leaf_c = vec3(0.0);
	flake = vec2(0.0);
	if (UV.x > 9.5) {  // 눈송이: UV.x = 10 + 귀, UV.y = 길에서 나온 자리, COLOR = (줄기, 흔들림, 밝기, 크기)
		leaf = 2.0;
		int k = int(floor(UV.x - 10.0 + 0.5));
		float t = max(age - UV.y * draw_t, 0.0);
		float lane = floor(COLOR.r * 2.99);
		float go = 1.0 - exp(-t * 3.4);
		// 휩쓸려 오른 뒤 느려져 바람에 떠간다 (튀고 떨어지는 물과 다르게)
		vec2 p = vec2(len * 0.16 * go + 34.0 * t, -band_w * (0.10 + 0.25 * lane + 0.12 * COLOR.g) * go - 16.0 * t);
		p += vec2(cos(t * 2.6 + COLOR.g * 6.28), sin(t * 3.3 + COLOR.g * 9.0)) * 10.0 * go;
		float size = mix(1.8, 9.0, pow(COLOR.a, 3.5)) * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(drift_time * 0.45, drift_time * 1.15, t));
		flake = vec2(k == 0 || k == 3 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
		VERTEX += p + flake * size;
		leaf_c = mix(core_col.rgb, hot_col.rgb, 0.35 + 0.65 * COLOR.b);
	} else if (UV.x > 1.5) {
		leaf = 1.0;
		int k = int(floor(UV.x - 2.0 + 0.5));
		float t = max(age - UV.y * draw_t, 0.0);
		float go = 1.0 - exp(-t * 5.0);
		float a = COLOR.r * TAU;
		vec2 p = vec2(cos(a), sin(a)) * leaf_fly * (0.45 + COLOR.g) * go;
		float spin = a + (COLOR.b - 0.5) * 14.0 * go;
		float size = leaf_px * (0.7 + 0.6 * COLOR.a) * smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(leaf_life * 0.6, leaf_life, t));
		vec2 c = k == 0 ? vec2(-1.0, 0.0) : (k == 1 ? vec2(0.1, leaf_fat) : (k == 2 ? vec2(1.0, 0.0) : vec2(0.1, -leaf_fat)));
		c.y *= 0.35 + 0.65 * abs(cos(t * 9.0 + COLOR.b * 6.0));  // 팔랑임
		VERTEX += p + mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * c * size;
		leaf_c = mix(mix(deep_col.rgb, body_col.rgb, COLOR.b), core_col.rgb, k == 3 || k == 0 ? 0.55 : 0.0);
	}
}

void fragment() {
	if (leaf > 1.5) {
		COLOR = vec4(leaf_c, (1.0 - smoothstep(0.45, 1.0, length(flake))) * 0.95);
	} else if (leaf > 0.5) {
		COLOR = vec4(leaf_c, 1.0);
	} else {
		float s = UV.x;
		float jag = n(vec2(s * len * 0.045 + seed * 7.0, seed)) - 0.5;
		if (press > 0.0) {
			float slow = soft_n(vec2(s * len * 0.0010 + seed * 7.0, seed)) - 0.5;  // 거른 잡음: 꺾이지 않는 느린 휨
			jag = mix(jag, slow * (1.0 - smoothstep(0.0, band_w * 0.22, UV.y)), press);  // 바깥 가장자리만 — 속의 결까지 함께 물결치면 지층처럼 보인다
		}
		float d = UV.y + jag * 26.0 * rough;
		float hump = sin(PI * pow(clamp(s, 0.0, 1.0), hump_pow));
		float q = d / (band_w * depth * pow(max(hump, 0.0), mix(0.85, 0.3, blunt)) + 1.0);
		float x = s * len / band_w;
		float wob = n(vec2(x * 0.10 + seed, seed * 3.0)) - 0.5;
		float st = n(vec2(x * 0.030 + seed + wob * 0.05, q * 1.25 + seed * 2.0));  // 굵은 가닥
		float fi = n(vec2(x * 0.022 + seed * 4.0, q * 3.4 + seed));                // 가는 털
		float hair = bristle > 0.0 ? (n(vec2(x * 0.018 + seed * 6.0, q * bristle_n + seed * 5.0)) - 0.5) * bristle : 0.0;
		float tip = clamp((head - s) * 9.0 + (st - 0.5), 0.0, 1.0);
		tip *= smoothstep(0.0, 0.10, s - (head - span) + (st - 0.5) * 0.06);  // 꼬리가 한도만큼 뒤에서 뒤쫓음
		float f = 0.74 + cover - q * 1.75 + (st - 0.5) * 2.3 + (fi - 0.5) * 1.5 + hair * 3.4;
		float keep = st * 0.6 + fi * 0.4 + 0.05 - (burn * 1.7 - 0.75 * s - 0.25 * (1.0 - q));
		float al = smoothstep(0.0, 0.16, f) * smoothstep(0.0, 0.10, keep) * tip * step(0.0, q) * (1.0 - smoothstep(0.92, 1.0, q));
		al *= 1.0 - inner_fade * (1.0 - 0.6 * brush_k) * smoothstep(0.08, 0.8, q);  // 붓 모드: 몸이 바닥에 덜 비침 (어두운 바닥에서 묻히지 않게)
		if (tail_split > 0.0) {  // 길이로 흐르는 가는 결: 끝으로 갈수록 결 사이가 비어 흩어진다
			float strand = n(vec2(x * 0.03 + seed * 2.0, q * 9.0 + seed * 7.0)) * 0.7 + n(vec2(x * 0.09 + seed, q * 21.0)) * 0.3;
			float t = smoothstep(0.45, 1.0, s);
			al *= mix(1.0, smoothstep(0.18 + 0.5 * t, 0.34 + 0.5 * t, strand), tail_split * t);
		}
		float tone = 0.60 - 0.85 * smoothstep(0.0, 0.45, q) + (fi - 0.5) * 0.9 + (st - 0.5) * 0.5 + hair * 1.5;
		vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.0, 0.35, tone));
		c = mix(c, core_col.rgb, smoothstep(0.42, 0.75, tone));
		if (brush_k > 0.0) {  // 파도격과 같은 색: wave_band의 밝고 어두움만 읽어 쪽빛 ↔ 흰색 사이로 입힌다 (잿빛·검정 없음, 불투명). 무늬는 길이 전체에 고르게
			vec4 bt = texture(brush_tex, vec2(0.15 + 0.3 * clamp(s, 0.0, 1.0), clamp(q, 0.0, 1.0)));  // 가는 꼬리 구간을 길이 쪽으로 늘려 읽음: 길이를 따라 흐르는 결
			float L = mix(0.3, clamp(dot(bt.rgb, vec3(0.333)) * 1.25, 0.0, 1.0), bt.a);
			vec3 wc = mix(deep_col.rgb, body_col.rgb, smoothstep(0.05, 0.45, L));
			wc = mix(wc, hot_col.rgb, smoothstep(0.82, 0.98, L) * 0.85);  // 흰 결은 아주 밝은 곳에만 (몸의 25% 이하)
			float streak = smoothstep(0.62, 0.8, n(vec2(x * 0.02 + seed * 3.0, q * 4.2 + seed)));  // 길이로 흐르는 옅은 밝은 결 두세 줄
			wc = mix(wc, min(wc * 1.35, vec3(1.0)), streak * 0.8 * smoothstep(0.1, 0.3, q));
			if (q < crest_w) {  // 앞날: 울돌목 물마루 그림의 위쪽 가장자리 (말린 거품) 를 길이 방향으로. 바깥 모양도 그림의 알파를 따른다 (판정은 그대로)
				float u = clamp(0.56 - 0.1 * fract(seed * 7.3) + 0.42 * clamp(s, 0.0, 1.0), 0.0, 1.0);  // 거품이 촘촘한 머리 쪽 구간: 앞날을 따라 끊김 적게
				vec4 ct = texture(crest_tex, vec2(u, clamp(q / crest_w, 0.0, 1.0)));
				wc = mix(wc, ct.rgb, ct.a);
				al *= mix(1.0, smoothstep(0.2, 0.7, ct.a), 1.0 - smoothstep(0.0, 0.5, q / crest_w));
			}
			c = mix(c, wc, brush_k);
			al = mix(al, al * (1.0 - 0.6 * smoothstep(0.82, 1.0, q) * (1.0 - bt.a)) + (1.0 - al) * 0.0, brush_k);  // 바닥이 비치는 곳은 꼬리 끝만
		}
		// 날 선: 양 끝으로 가늘어지는 밝은 줄, 바깥에 가는 먹 한 올
		float taper = pow(max(sin(PI * clamp(s, 0.0, 1.0)), 0.0), mix(0.5, 0.18, blunt));
		float ew = max(edge_px * taper * mix(mix(0.7, 1.25, s), mix(1.5, 0.35, s), press) * (0.7 + 0.6 * st), 0.01);  // 꼬리는 가늘고 끝 쪽이 굵게
		float line = (1.0 - smoothstep(ew * 0.55, ew, abs(d - ew * 0.6))) * tip * smoothstep(0.0, 0.12, keep + 0.22) * step(0.6, ew);
		float rim = (1.0 - smoothstep(1.2, 2.6, abs(d + 1.2))) * tip * taper * (1.0 - smoothstep(0.55, 1.0, burn + (fi - 0.5) * 0.5));
		if (rough > 0.0) {  // 날 선과 먹 테는 토막으로 끊기고, 끝 쪽은 댓잎처럼 두세 갈래로
			float cut = smoothstep(0.42, 0.52, n(vec2(s * len * mix(0.022, 0.0016, press) + seed * 9.0, 0.37)));
			line *= mix(1.0, cut, rough);
			rim *= mix(1.0, cut, rough);
			float fork = smoothstep(0.40, 0.50, n(vec2(x * 0.25 + seed, q * 3.6 + seed * 4.0)));
			float tail = rough * smoothstep(0.55, 0.85, s);
			al *= mix(1.0, fork, tail);
			line *= mix(1.0, fork, tail);
			rim *= mix(1.0, fork, tail);
		}
		vec4 o = vec4(0.0);
		if (crack > 0.0) {  // 언 바닥의 금 다섯: 획에서 비스듬히 누워 갈라진다. 뿌리는 굵고 끝은 가늘고, 한 번 꺾이며 가지 하나
			float px = s * len;
			for (int i = 0; i < 5; i++) {
				float k = float(i);
				float r1 = fract(sin(k * 12.99 + seed * 78.2) * 43758.5453);
				float r2 = fract(sin(k * 39.35 + seed * 11.1) * 43758.5453);
				float r3 = fract(sin(k * 73.16 + seed * 52.2) * 43758.5453);
				float x0 = len * (k + 0.5 + (r1 - 0.5) * 0.6) / 5.0;
				float reach = band_w * crack_reach * (0.55 + 0.45 * r2) * sin(PI * pow(x0 / len, 1.25));
				float side = x0 < len * 0.5 ? -1.0 : 1.0;  // 가운데에서 양쪽으로 갈라져 나간다
				float k1 = side * (0.7 + 0.6 * r3);
				float knee = reach * (0.38 + 0.2 * r1);
				for (int b = 0; b < 2; b++) {
					float k2 = b == 0 ? k1 * 1.7 + side * 0.9 : k1 * (0.5 * r2 - 0.15);
					float far = b == 0 ? reach : knee + (reach - knee) * 0.7;
					float now = d < knee ? k1 : k2;
					float off = d < knee ? k1 * d : k1 * knee + k2 * (d - knee);
					float lx = abs(px - x0 - off) / sqrt(1.0 + now * now);
					float w = (b == 0 ? 1.0 : 0.55) * (7.0 * (1.0 - clamp(d / max(far, 1.0), 0.0, 1.0)) + 0.9);
					float vein = (1.0 - smoothstep(w * 0.5, w * 0.5 + 1.0, lx)) * step(b == 0 ? 0.0 : knee, d) * step(d, far) * step(x0 / len, head);
					vec3 vc = mix(mix(ink_col.rgb, deep_col.rgb, 0.55), hot_col.rgb, 1.0 - smoothstep(w * 0.10, w * 0.28, lx));
					o = over(o, vc, vein * crack * (1.0 - smoothstep(0.35, 1.0, cracked)));
				}
			}
		}
		o = over(o, c, al);
		if (drift > 0.0) {  // 휘몰아치는 바람결 세 줄기: 날의 뒤쪽(꼬리)에만, 앞쪽은 비운다. 눈송이는 꼭짓점에서 따로 난다
			float y = d / band_w;
			float gust = 0.0;
			for (int j = 0; j < 3; j++) {
				float jf = float(j);
				float mid = 0.13 + 0.24 * jf + 0.07 * sin(s * 7.0 + jf * 2.1 - age * 5.0) + (0.5 - s) * 0.28;
				float wide = 0.050 + 0.012 * jf;
				float tex = n(vec2(x * 0.085 - age * 0.45 + jf * 0.37 + seed, y * 2.6 + jf));
				gust = max(gust, (1.0 - smoothstep(wide * 0.25, wide, abs(y - mid))) * smoothstep(0.42, 0.64, tex) * (1.0 - 0.22 * jf));
			}
			float back = smoothstep(-0.02, 0.10, head - s) * (1.0 - smoothstep(0.42, 0.74, s)) * smoothstep(0.02, 0.14, s) * step(0.0, d);
			o = over(o, mix(core_col.rgb, hot_col.rgb, gust), gust * back * drift * 0.8 * (1.0 - smoothstep(0.15, 0.8, settled)));
		}
		o = over(o, ink_col.rgb, rim * mix(0.8, 0.35, brush_k));
		COLOR = over(o, hot_col.rgb, line * (1.0 - brush_k));  // 붓 모드: 매끈한 흰 날 선 없음 (바깥 끝은 거품 그림의 알파가 끝낸다)
	}
}
