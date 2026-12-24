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
uniform float settled = 0.0; // 눈발이 가라앉은 몫
uniform float cracked = 0.0; // 금이 사라진 몫
uniform float span = 2.0;   // 한 번에 보이는 길이 (길의 몫)
uniform float cover = 0.0;  // 안쪽 붓결 채움
uniform float draw_t = 0.08;
uniform float leaf_life = 0.6;
uniform float leaf_px = 13.0;
uniform float leaf_fly = 110.0;
uniform float leaf_fat = 0.17;
varying float leaf;
varying vec3 leaf_c;

void vertex() {
	leaf = 0.0;
	leaf_c = vec3(0.0);
	if (UV.x > 1.5) {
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
	if (leaf > 0.5) {
		COLOR = vec4(leaf_c, 1.0);
	} else {
		float s = UV.x;
		float d = UV.y;
		float hump = sin(PI * pow(clamp(s, 0.0, 1.0), 1.25));
		float q = d / (band_w * depth * pow(max(hump, 0.0), mix(0.85, 0.3, blunt)) + 1.0);
		float x = s * len / band_w;
		float wob = n(vec2(x * 0.10 + seed, seed * 3.0)) - 0.5;
		float st = n(vec2(x * 0.030 + seed + wob * 0.05, q * 1.25 + seed * 2.0));  // 굵은 가닥
		float fi = n(vec2(x * 0.022 + seed * 4.0, q * 3.4 + seed));                // 가는 털
		float tip = clamp((head - s) * 9.0 + (st - 0.5), 0.0, 1.0);
		tip *= smoothstep(0.0, 0.10, s - (head - span) + (st - 0.5) * 0.06);  // 꼬리가 한도만큼 뒤에서 뒤쫓음
		float f = 0.74 + cover - q * 1.75 + (st - 0.5) * 2.3 + (fi - 0.5) * 1.5;
		float keep = st * 0.6 + fi * 0.4 + 0.05 - (burn * 1.7 - 0.75 * s - 0.25 * (1.0 - q));
		float al = smoothstep(0.0, 0.16, f) * smoothstep(0.0, 0.10, keep) * tip * step(0.0, q) * (1.0 - smoothstep(0.92, 1.0, q));
		al *= 1.0 - 0.70 * smoothstep(0.08, 0.8, q);
		float tone = 0.60 - 0.85 * smoothstep(0.0, 0.45, q) + (fi - 0.5) * 0.9 + (st - 0.5) * 0.5;
		vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.0, 0.35, tone));
		c = mix(c, core_col.rgb, smoothstep(0.42, 0.75, tone));
		// 날 선: 양 끝으로 가늘어지는 밝은 줄, 바깥에 가는 먹 한 올
		float taper = pow(max(sin(PI * clamp(s, 0.0, 1.0)), 0.0), mix(0.5, 0.18, blunt));
		float ew = max(edge_px * taper * mix(0.7, 1.25, s) * (0.7 + 0.6 * st), 0.01);  // 꼬리는 가늘고 끝 쪽이 굵게
		float line = (1.0 - smoothstep(ew * 0.55, ew, abs(d - ew * 0.6))) * tip * smoothstep(0.0, 0.12, keep + 0.22) * step(0.6, ew);
		float rim = (1.0 - smoothstep(1.2, 2.6, abs(d + 1.2))) * tip * taper * (1.0 - smoothstep(0.55, 1.0, burn + (fi - 0.5) * 0.5));
		vec4 o = vec4(0.0);
		if (crack > 0.0) {  // 언 금: 날에서 안쪽으로 비스듬히 뻗는 꺾인 가는 줄 몇 (자국보다 늦게 사라진다)
			float cell = s * len / 46.0;
			float id = floor(cell);
			float r1 = fract(sin(id * 12.9898 + seed * 78.233) * 43758.5453);
			float reach = band_w * crack_reach * (0.35 + 0.65 * r1) * hump;
			float seg = d / mix(20.0, 34.0, r1);
			float k0 = fract(sin((id * 7.3 + floor(seg)) * 45.164 + seed * 31.7) * 9341.77);  // 마디마다 다르게 꺾임
			float k1 = fract(sin((id * 7.3 + floor(seg) + 1.0) * 45.164 + seed * 31.7) * 9341.77);
			float bend = (mix(k0, k1, fract(seg)) - 0.5) * 0.42;
			float lx = abs(fract(cell) - 0.5 - (r1 - 0.5) * 0.35 - bend - d * 0.0035 * (r1 > 0.5 ? 1.0 : -1.0)) * 46.0;
			float w = mix(6.0, 1.2, clamp(d / max(reach, 1.0), 0.0, 1.0)) * step(0.2, r1);
			float vein = (1.0 - smoothstep(w * 0.5, w + 0.6, lx)) * step(0.01, w) * step(0.0, d) * (1.0 - smoothstep(reach * 0.8, reach, d));
			o = over(o, mix(deep_col.rgb, hot_col.rgb, 0.0 + 0.8 * (1.0 - smoothstep(w * 0.12, w * 0.34, lx))), vein * crack * step(s, head) * (1.0 - smoothstep(0.35, 1.0, cracked)));
		}
		o = over(o, c, al);
		if (drift > 0.0) {  // 눈발: 날이 지나간 뒤에서 칼 쪽으로 끌려가며 흩날린다. 안쪽·꼬리로 갈수록 성기다
			float behind = head - s;
			float far = d / (band_w * drift_reach * hump + 1.0);
			float go = age * 0.55;
			float y = d / band_w;
			float zone = smoothstep(-0.02, 0.06, behind) * (1.0 - smoothstep(0.45, 1.05, behind)) * (1.0 - smoothstep(0.55, 1.0, far)) * step(0.0, d);
			float big = smoothstep(0.68, 0.73, n(vec2(x * 0.62 - go + seed, y * 1.75 + go * 0.35)));
			float small = smoothstep(0.66, 0.72, n(vec2(x * 1.25 - go * 1.7 + seed * 3.0, y * 3.4 + go * 0.6 + 0.3)));
			float haze = smoothstep(0.45, 0.8, soft_n(vec2(x * 0.16 - go * 0.6 + seed, y * 0.5))) * 0.35;
			o = over(o, mix(core_col.rgb, hot_col.rgb, big), min(max(big * 0.95, small * 0.8) + haze, 1.0) * zone * drift * (1.0 - smoothstep(0.3, 1.0, settled + far * 0.25)));
		}
		o = over(o, ink_col.rgb, rim * 0.8);
		COLOR = over(o, hot_col.rgb, line);
	}
}
