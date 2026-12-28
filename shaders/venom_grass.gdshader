shader_type canvas_item;
// 독풀 (VenomGrass, 27 죽림공 · 33 다시 그림): 낫이 박힌 자리에서 바깥으로 쏟아지듯 번지는 풀밭 하나. 포기마다 같은 그림이 아니라 잎 하나하나의
// 자리·키·휨·때가 다 다르다 (씨는 포기 번호와 잎 번호). 싹(낮고 어둡다 = 안 다침) → 한꺼번에 솟음 → 바깥으로 지나가는 바람결 → 베이면 윗동이 날아감.
// blades: MultiMesh 하나 — 꼭짓점 x = 가로 -1..1 + 4 × (잎 번호 × 2 + 윗동), y = 높이 0..1 · INSTANCE_CUSTOM = (포기 번호/255, 씨).
// 바닥: COLOR = (포기 번호/255, 가로 0..1, 길이 0..1, 0 얼룩 · 0.5 땅 갈라짐), UV = 뿌리 자리.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec4 tuft[64];  // 자리 x·y, 돋는 때, 베인 때 (-1 = 서 있음)
uniform float t = 0.0;
uniform float sprout = 0.5;
uniform float dry_k = 0.0;
uniform float hush = 0.0;  // 대장이 예고하는 동안 1: 붉은 테가 또렷하게 풀이 어둡고 고르게 가라앉는다
uniform bool blades = false;
uniform float foot = 40.0;  // 잎이 뿌리내리는 반지름

varying vec4 v;     // 높이, 가로 자리, 몫, 보임
varying vec2 at;
varying vec4 leaf;  // 씨, 밝기 치우침, 바람결, 다 자람

float hash(float i, float s) {
	return fract(sin(i * 12.9898 + s * 78.233) * 43758.5453);
}

void vertex() {
	if (blades) {
		vec4 f = tuft[int(round(INSTANCE_CUSTOM.x * 255.0))];
		float cell = floor((VERTEX.x + 2.0) / 4.0);
		float side = VERTEX.x - cell * 4.0;
		float i = floor(cell * 0.5);
		bool top = cell - i * 2.0 > 0.5;
		float u = VERTEX.y;
		float s = INSTANCE_CUSTOM.y * 53.0 + 1.0;
		float a = hash(i + 1.0, s);
		float b = hash(i + 41.0, s);
		float c = hash(i + 83.0, s);
		float e = hash(i + 127.0, s);
		vec2 out_way = normalize(f.xy + vec2(0.0, 0.01));
		// 뿌리: 뒤에서 앞으로, 포기의 원 안에 흩어진다
		float ry = clamp((i + 0.5 + (b - 0.5) * 1.6) / 22.0, 0.0, 1.0) * 2.0 - 1.0;
		vec2 root = vec2((a * 2.0 - 1.0) * sqrt(max(1.0 - ry * ry, 0.0)), ry * 0.72) * foot;
		// 키: 우뚝 선 것 몇, 중간, 땅에 붙은 것 여럿
		float tall = c < 0.13 ? mix(112.0, 150.0, e) : (c < 0.5 ? mix(50.0, 78.0, e) : mix(20.0, 40.0, e));
		float lean = out_way.x * 0.34 + (b - 0.5) * (c < 0.13 ? 0.35 : 0.95);
		float wide = c < 0.13 ? 11.0 : (c < 0.5 ? 7.0 : 6.0);
		float age = t - f.z - a * 0.05;
		float up = clamp((age - sprout) / 0.15, 0.0, 1.0);
		float g = smoothstep(0.0, 0.09, age) * (0.32 + 0.5 * exp(-max(age, 0.0) * 8.0));  // 박히는 순간 확 솟았다 눌린 싹
		g = mix(g, 1.0, up) * (1.0 + 0.3 * sin(up * 3.1416));
		g *= 1.0 - dry_k * dry_k * (0.8 + 0.2 * e);
		float len = tall * g;
		// 바람: 안 맞물리는 물결 둘이 바깥으로 지나간다
		float far = length(f.xy + root);
		float gust = sin(far * 0.019 - t * 4.3 + a * 0.8) * 0.6 + sin(far * 0.011 + f.x * 0.013 - t * 2.63 + b * 1.7) * 0.4;
		float bend = lean + gust * 0.1 + 0.05 * sin(t * 5.7 + e * 6.28);
		float hook = c < 0.13 ? 0.2 * (lean > 0.0 ? 1.0 : -1.0) : 0.0;  // 우뚝 선 잎은 낫처럼 끝이 굽는다
		vec2 rel = vec2((bend + hook * u) * len * u * u, -len * u * (1.0 - 0.3 * u * abs(bend) - 0.12 * u - abs(hook) * u * u));
		vec2 tang = normalize(vec2(2.0 * bend * u + 3.0 * hook * u * u, -1.0 + 0.24 * u + 3.0 * abs(hook) * u * u));
		float w = wide * pow(max(sin(3.1416 * (0.17 + 0.83 * u)), 0.0), 0.8) * mix(0.22, 1.0, smoothstep(0.1, 0.9, g));
		rel += vec2(-tang.y, tang.x) * side * w;
		float seen = step(0.0, age);
		float cut = f.w < 0.0 ? 0.0 : max(t - f.w, 0.0);
		if (cut > 0.0) {
			if (top) {  // 윗동: 튀어 올라 돌며 떨어진다
				vec2 piv = vec2(bend * len * 0.36, -len * 0.55);
				float r = cut * (e - 0.5) * 20.0;
				rel = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * (rel - piv) + piv;
				rel += vec2(out_way.x * 90.0 + (a - 0.5) * 260.0, -140.0 - 170.0 * b) * cut + vec2(0.0, 640.0) * cut * cut;
				seen *= 1.0 - smoothstep(0.24, 0.46, cut + c * 0.06);
			} else {  // 그루터기는 잠깐 남아 벤 자리를 보인다
				seen *= 1.0 - smoothstep(0.55, 0.95, cut + e * 0.2);
			}
		}
		VERTEX = seen > 0.0 ? root + rel : vec2(0.0);
		at = f.xy + root + rel;
		v = vec4(u, side, 1.0, seen);
		leaf = vec4(e, (a - 0.5) * 0.3 + 0.16 * sin(f.x * 0.017 + f.y * 0.009 + 1.3) + 0.12 * sin(f.y * 0.023 - f.x * 0.006), gust, up * (1.0 - (cut > 0.0 && !top ? 0.7 : 0.0)));
	} else {
		vec4 f = tuft[int(round(COLOR.r * 255.0))];
		at = VERTEX;
		if (COLOR.a < 0.25) {
			float age = t - f.z;
			float cut = f.w < 0.0 ? 0.0 : max(t - f.w, 0.0);
			VERTEX = UV + (VERTEX - UV) * smoothstep(0.0, 0.3, age);
			v = vec4(0.0, COLOR.b, 0.0, step(0.0, age) * (1.0 - smoothstep(0.0, 0.35, cut)) * (1.0 - dry_k));
			leaf = vec4(0.0, 0.0, 0.0, clamp((age - sprout) / 0.16, 0.0, 1.0));
		} else {
			v = vec4(COLOR.b, COLOR.g * 2.0 - 1.0, 0.5, (1.0 - smoothstep(1.1, 2.2, t + COLOR.b * 0.5)) * (1.0 - dry_k));
			leaf = vec4(COLOR.r, 0.0, 0.0, 1.0);
		}
	}
}

void fragment() {
	vec4 o;
	if (v.z < 0.25) {  // 풀 밑 젖은 땅: 이웃 포기와 이어져 한 덩어리 그늘
		float g = n(at / 210.0 + seed);
		float a = (1.0 - smoothstep(0.4, 1.0, v.y + (g - 0.5) * 0.9)) * mix(0.25, 0.5, leaf.w);
		o = vec4(mix(ink_col.rgb, deep_col.rgb, 0.45 * g), a);
	} else if (v.z < 0.75) {  // 낫이 박혀 갈라진 땅
		float g = n(at / 90.0 + seed);
		float lim = (1.0 - 0.55 * g) * step(v.x, t / 0.1);
		float a = 1.0 - smoothstep(lim - 0.3, lim, abs(v.y));
		o = vec4(mix(ink_col.rgb, deep_col.rgb, 0.3 * g), a * 0.9);
		o.rgb = mix(o.rgb, core_col.rgb, (1.0 - smoothstep(0.0, 0.3, abs(v.y + (g - 0.5) * 0.5))) * (1.0 - v.x) * (1.0 - smoothstep(0.15, 0.7, t)));
	} else {
		float g = clamp((n(vec2(v.y * 0.13 + leaf.x * 5.0, v.x * 0.16 + leaf.x * 3.0)) - 0.34) / 0.32, 0.0, 1.0);  // 잎결
		float lim = 1.0 - 0.38 * g * (0.5 + 0.8 * v.x);
		float a = 1.0 - smoothstep(lim - 0.22, lim, abs(v.y));
		float lit = 0.1 + 0.72 * v.x - 0.2 * v.y + leaf.y + (g - 0.5) * 0.34 + max(leaf.z, 0.0) * 0.2 * v.x;
		lit *= mix(0.62, 1.0, leaf.w);  // 싹은 어둡다: 다 자라 다치는 풀과 갈린다
		vec3 col = mix(ink_col.rgb, deep_col.rgb, smoothstep(0.0, 0.2, lit));
		col = mix(col, body_col.rgb, smoothstep(0.24, 0.46, lit));
		col = mix(col, core_col.rgb, smoothstep(0.56, 0.78, lit));
		col = mix(col, hot_col.rgb, smoothstep(0.9, 1.1, lit) * 0.8);
		col = mix(col, ink_col.rgb, smoothstep(lim - 0.42, lim - 0.16, v.y) * 0.75);  // 그늘 쪽 가장자리만 먹
		col = mix(col, mix(ink_col.rgb, deep_col.rgb, 0.55 + 0.35 * v.x), hush * mix(0.72, 0.55, leaf.w));  // 가라앉아도 다치는 풀이 싹보다 밝다
		col = mix(col, ash_dark.rgb, dry_k * 0.7);
		o = vec4(col, a);
	}
	o.a *= v.w;
	COLOR = o;
}
