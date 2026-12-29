shader_type canvas_item;
render_mode blend_premul_alpha;
// 정복자가 찍은 땅 (GwQuakeGround, 30): 바닥이 판으로 갈라져 눌려 꺼지고, 낮은 흙먼지가 밀려난다.
// 금은 가지 뻗는 줄이 아니라 판과 판 사이의 틈 (이만주 얼음판 road_crack과 같은 방법). 흙의 어두운 갈색과 바닥 색만.
// 정점: UV = 제 가운데에서의 px (그래서 가운데 = VERTEX - UV), COLOR = (갈래, 제멋대로 값, 나오는 박자, 1).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float reach = 270.0;               // 맞는 끝 px
uniform float seed = 0.0;
uniform float front = 0.0;                 // 갈라짐이 간 데까지 (몫)
uniform float open = 0.0;                  // 틈이 벌어진 정도 0~1
uniform vec3 beat_age = vec3(-1.0);        // 첫 쿵, 가운데 쿵, 쾅 뒤로 흐른 시간 (아직이면 음수)
uniform float rest = 0.0;                  // 마지막 쿵 뒤 흐른 시간 (사라짐)
uniform float wave = -1.0;                 // 이어 솟는 앞이 간 데까지 (몫, 정복자 완성). 음수 = 없음
uniform vec2 sink_at = vec2(0.0);            // 판이 기우는 곳 (깊은 옥새, 가운데에서의 px)
uniform float sink = 0.0;                  // 기운 몫
uniform float spring = -1.0;               // 옥새가 박힌 뒤 흐른 시간 (깊은 옥새, 음수 = 없음)
uniform float core = 2.1;                  // 가운데 판의 틈은 첫 쿵부터 이만큼 (바깥은 open만큼, 쿵마다). 때리는 순간이 실금뿐이라 약했다 (12-26)
uniform float power = 1.0;                 // 단계
uniform float hold = 0.55;                 // 마지막 쿵 뒤 이만큼 버티고 판마다 따로 사라진다
uniform float seal = 0.0;                  // 가운데에 찍힌 옥새의 반 변 px: 그 안에는 금이 없고, 금은 옥새 네모에서 바깥으로 뻗는다
uniform float seal_gone = 0.0;             // 옥새가 걷힌 몫: 걷히는 만큼 그 밑의 금이 드러난다 (빈 네모가 남지 않게)
uniform float loose = 0.0;                 // 1 = 판이 서는 땅(번지는 땅, 완성)의 칸 (GwQuakeCells와 같은 셈). 0장·깊은 옥새는 0 = 29의 칸 그대로
uniform float night = 0.0;                 // 1 = 어두운 바닥: 검은 금이 묻히므로 한쪽 턱의 흙빛을 짙게, 쿵에는 옅은 금빛으로 (뇌진격 QuakeMany와 같은 색). 0 = 예전 그대로
uniform float burst = -1.0;                // 짝패 무너지는 땅: 뇌진격이 닿은 뒤 흐른 시간 (음수 = 없음). 금이 숨을 멈춘 듯 좁아졌다가 한 번에 벌어지고, 끝에 땅이 한 번 꺼진다
uniform vec2 burst_at = vec2(0.0);         // 뇌진격이 닿은 자리 (가운데에서의 px)와 닿는 끝
uniform float burst_reach = 335.0;
uniform float snap = 0.08;                 // 벌어지는 때 · 다물기 시작하는 때 · 꺼지는 때 (초, GwQuakeGround.burst)
uniform float shut = 0.42;
uniform float sunk = 0.51;
#include "res://shaders/gw_floor.gdshaderinc"
uniform float cell = 86.0;                 // 판 하나의 크기 px
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.25, 0.14, 0.075, 1.0);
uniform vec4 sand : source_color = vec4(0.66, 0.5, 0.32, 1.0);
uniform vec4 spark : source_color = vec4(1.0, 0.93, 0.68, 1.0);

varying flat float kind;
varying flat float rnd;
varying flat float ghost;
varying vec2 px;

float h1(float v) {
	return fract(sin(v) * 43758.5453);
}

// 번지는 땅의 칸 줄은 하나 걸러 반 칸 어긋난다: 바둑판으로 놓으면 금이 직각으로 만나 네모 칸이 보였다 (메인 12-28)
float shift(float row) {
	return loose > 0.5 ? 0.5 * mod(row, 2.0) : 0.0;
}

vec2 spot(vec2 c) {
	if (loose > 0.5) {  // GwQuakeCells.site와 같은 셈: 큰 수의 sin은 기기마다 달라 셈으로 되짚을 수 없었다 (33)
		vec2 at = c + seed * vec2(37.7, 17.3);
		vec3 a = fract(at.xyx * vec3(0.1031, 0.103, 0.0973));
		a += dot(a, a.yzx + 33.33);
		return 0.25 + 0.5 * abs(fract((a.xx + a.yz) * a.zy) * 2.0 - 1.0) + vec2(shift(c.y), 0.0);  // 접어서 잇는다: 셈의 끝자리가 달라도 칸이 튀지 않게
	}
	return 0.12 + 0.76 * fract(sin(vec2(dot(c, vec2(12.9898, 78.233)) + seed * 37.7, dot(c, vec2(39.346, 11.135)) + seed * 17.3)) * 43758.5453);
}

float leap(float t, float len) {
	return t <= 0.0 || t >= len ? 0.0 : sin(PI * t / len);
}

float heave_at(vec3 a) {  // 쿵마다 들썩: 짧게 떨고 멎는다. 단계가 높으면 오래
	float slow = mix(12.0, 7.0, clamp((power - 0.8) * 2.0, 0.0, 1.0));
	float h = 0.0;
	h = max(h, a.x < 0.0 ? 0.0 : 0.45 * exp(-slow * a.x));
	h = max(h, a.y < 0.0 ? 0.0 : 0.65 * exp(-slow * a.y));
	return max(h, a.z < 0.0 ? 0.0 : exp(-slow * a.z) * (0.6 + 0.4 * cos(30.0 * a.z)));
}

// 어두운 바닥에서 쿵마다 금의 턱이 번쩍 밝아졌다 식는다. 쾅이 가장 환하다
float flare(vec3 a) {
	float f = max(a.x < 0.0 ? 0.0 : 0.3 * exp(-14.0 * a.x), a.y < 0.0 ? 0.0 : 0.4 * exp(-14.0 * a.y));
	return night * max(f, a.z < 0.0 ? 0.0 : 1.0 - smoothstep(0.07, 0.24, a.z));
}

// 이어 솟음: 앞이 지나는 판이 가장 크게 들리고, 지나간 자리는 조금 벌어진 채 남는다
float swell(float at) {
	if (wave < 0.0) {
		return 0.0;
	}
	float d = (at - wave * 1.15) / 0.17;
	return exp(-d * d) * min(wave / 0.14, 1.0) + (d < 0.0 ? 0.3 * min(-d, 1.0) : 0.0);
}

// 쿵에 가운데 판이 확 들렸다 앉는다 (첫 쿵이 가장 크다)
float buck(float at) {
	float h = max(leap(beat_age.x, 0.24), 0.55 * leap(beat_age.y, 0.18));
	return h * (1.0 - smoothstep(0.4, 0.75, at));
}

// 옥새가 박히며 그 둘레의 판이 튀어 올랐다 앉는다: 번쩍이는 그 순간에 확 솟고, 옥새 가장자리에서 바깥으로 차례로 앉는다. 옥새 밑의 판은 눌린 채
float kick(float away) {
	float t = spring - max(away - 100.0, 0.0) / 3500.0;
	return t <= 0.0 ? 0.0 : 1.4 * smoothstep(0.0, 0.045, t) * (1.0 - smoothstep(0.12, 0.34, t)) * smoothstep(70.0, 120.0, away) * (1.0 - smoothstep(160.0, 245.0, away));
}

// 벌컥 벌어진 몫: 좁아지는 동안 음수, 벌어지는 순간 1을 넘었다가 앉고, 다물리며 0으로
float gape() {
	if (burst < 0.0) {
		return 0.0;
	}
	if (burst < snap) {
		return -smoothstep(0.0, snap * 0.8, burst);
	}
	float a = burst - snap;
	return smoothstep(0.0, 0.025, a) * (1.0 + 0.35 * exp(-a * 22.0)) * (1.0 - smoothstep(shut, sunk, burst));
}

void vertex() {
	kind = floor(COLOR.r * 4.0 + 0.5);
	rnd = COLOR.g;
	px = UV;
	ghost = 1.0;
	float slot = floor(COLOR.b * 2.0 + 0.5);
	float t = slot < 0.5 ? beat_age.x : (slot < 1.5 ? beat_age.y : beat_age.z);
	vec2 mid = VERTEX - UV;
	if (kind == 1.0) {  // 흙먼지: 바깥으로 낮게 밀려나며 퍼진다
		float k = t / (0.5 + 0.25 * rnd);
		if (k <= 0.0 || k >= 1.0) {
			VERTEX = vec2(0.0);
		} else {
			float go = 1.0 - pow(1.0 - k, 3.0);
			VERTEX = mid + normalize(mid) * reach * 0.24 * go + UV * (0.55 + 0.75 * go) - vec2(0.0, 10.0 * go);
			ghost = min(k / 0.08, 1.0) * (1.0 - k) * (1.0 - k * 0.4);
		}
	}
}

void fragment() {
	if (kind == 1.0) {
		vec2 q = px / vec2(58.0, 30.0);
		float n = texture(noise_tex, px / 150.0 + rnd * 7.0).r * 0.65 + texture(noise_tex, px / 60.0 - rnd * 3.0).r * 0.35;
		float a = smoothstep(0.0, 0.5, (1.0 - dot(q, q)) * 0.75 + (n - 0.62) * 1.5) * 0.75 * ghost;
		COLOR = vec4(mix(soil.rgb, sand.rgb, 0.7 + 0.3 * (n - 0.5) - 0.3 * q.y) * a, a);
	} else {
		float r = length(px) / reach;
		vec4 o = vec4(0.0);
		if (r < 1.03 && r < front + 0.25) {
			vec2 p = px + (vec2(texture(noise_tex, px / 230.0 + seed).r, texture(noise_tex, px.yx / 210.0 - seed).r) - 0.5) * 9.0;
			vec2 u = p / vec2(cell, cell * 0.8) + seed * 19.0;
			vec2 g = floor(u);
			float f1 = 1e9;
			float f2 = 1e9;
			vec4 a = vec4(0.0);  // 이 판: 여기서 그 가운데까지 px, 판 번호
			vec4 b = vec4(0.0);  // 이웃 판
			for (int i = 0; i < 9; i++) {
				float row = g.y + float(i / 3) - 1.0;
				vec2 c = vec2(floor(u.x - shift(row)) + float(i % 3) - 1.0, row);
				vec2 v = (c + spot(c) - u) * vec2(cell, cell * 0.8);
				float d = dot(v, v);
				if (d < f1) {
					f2 = f1;
					b = a;
					f1 = d;
					a = vec4(v, c);
				} else if (d < f2) {
					f2 = d;
					b = vec4(v, c);
				}
			}
			float ra = h1(a.z * 7.13 + a.w * 3.71 + seed * 91.0);
			float rb = h1(b.z * 7.13 + b.w * 3.71 + seed * 91.0);
			float far = length(px + a.xy) / reach;
			float far_b = length(px + b.xy) / reach;
			bool on = far < min(0.86 + 0.1 * ra, front);  // 끝은 둥근 테가 아니라 판 모양대로 들쭉날쭉
			bool next = far_b < min(0.86 + 0.1 * rb, front);
			if (on) {
				float bare = seal > 0.0 ? smoothstep(seal * 0.93, seal * 1.02, max(abs(px.x), abs(px.y)) + 9.0 * (ra - 0.5)) : 1.0;
				bare = max(bare, seal_gone);  // 0 = 옥새 밑
				float up = swell(far) * bare;
				float bucked = max(buck(far), kick(length(px + a.xy - sink_at))) * bare;
				float lift = bucked;
				float open_at = mix(open, core, 1.0 - smoothstep(0.25, 0.75, far));  // 이 판의 틈: 가운데가 굵다
				float jolt = heave_at(beat_age) + 1.3 * up;
				float left = 1.0 - smoothstep(hold + 0.3 * ra, hold + 0.3 * ra + 0.3, rest);
				vec2 n = (b.xy - a.xy) / max(length(b.xy - a.xy), 0.01);
				float edge = abs(dot(a.xy + b.xy, n)) * 0.5;  // 틈까지 px
				float pair = h1((a.z + b.z) * 5.17 + (a.w + b.w) * 9.31 + seed * 3.0);
				float w = next ? mix(9.0, 4.0, clamp((far + far_b) * 0.5, 0.0, 1.0)) * (0.4 + 0.9 * pair) * open_at * power * (1.0 + 0.5 * jolt + 0.5 * sink * exp(-max(length(px - sink_at) - 90.0, 0.0) / 70.0)) : 2.0;
				w *= 1.0 + 0.7 * bare * (seal > 0.0 ? 1.0 - smoothstep(seal, seal + 70.0, max(abs(px.x), abs(px.y))) : 0.0);  // 옥새에서 막 나온 금이 가장 굵다
				float torn = burst < 0.0 ? 0.0 : gape() * (1.0 - smoothstep(burst_reach - 40.0, burst_reach, length(px - burst_at)));
				if (next) {  // 좁아짐은 실금까지, 벌어짐은 금마다 저마다의 폭으로
					w = torn < 0.0 ? w * (1.0 + 0.75 * torn) : w * (1.0 + 0.25 * torn) + torn * (3.0 + 9.0 * pair * (0.5 + texture(noise_tex, px / 70.0 - seed).r));
				}
				// 판마다 제 쪽으로 기울어 한쪽이 밝고 한쪽이 어둡다. 쿵에 더 기운다
				float lean = ra * TAU;
				vec2 off = px + a.xy - sink_at;
				float near = sink * exp(-max(length(off) - 90.0, 0.0) / 70.0);  // 옥새 가까운 판일수록 그쪽 끝이 내려앉는다
				vec2 way = normalize(mix(vec2(cos(lean), sin(lean)), off / max(length(off), 1.0), min(near * 1.4, 1.0)));
				float tilt = dot(-a.xy, way) / cell * (0.7 + 0.9 * jolt + 1.1 * near) * power;
				float grain = texture(noise_tex, px / 95.0 + ra).r - 0.5;
				float dark = clamp((0.12 * (1.0 - far) + 0.035 + 0.03 * rb) * (0.5 + 0.5 * open) + max(-tilt, 0.0) * 0.3 + grain * 0.08, 0.0, 0.34);
				float lit = clamp(max(tilt, 0.0) * 0.34 + grain * 0.1, 0.0, 0.3);
				// 판은 제 색을 칠하지 않고 바닥을 그대로 어둡게만 한다 (흙빛을 섞으면 밝은 불빛 바닥에서 누런 풀빛으로 떴다, 12-25). 밝은 쪽은 덜 어두운 것으로.
				dark = max(dark - lit * 0.8, 0.0);
				o = vec4(vec3(0.34, 0.13, 0.02) * dark, dark);  // 노란 불빛 바닥을 그냥 어둡게 하면 풀빛이 된다: 붉은 기를 조금 남긴다
				float hot = flare(beat_age);
				o.rgb += vec3(0.3, 0.2, 0.08) * 0.5 * hot * hot * bare * (0.7 + grain) * (1.0 - smoothstep(0.6, 0.98, r));  // 쾅에는 땅이 통째로 한 번 환하다. 바깥으로 갈수록 스러진다
				float dusk = next ? night : 0.0;  // 바깥 테두리는 덜: 고리로 읽히지 않게
				hot *= next ? 1.0 : 0.35;
				float lip = (1.0 - smoothstep(w * 0.5 + 1.0, w * 0.5 + 4.0 + 1.5 * dusk + 3.0 * hot, edge)) * max(n.y * 0.8 + 0.2, 0.0) * min(0.55 + 0.35 * min(up, 1.0) + 0.2 * dusk + 0.3 * hot, 1.0) * open * bare;  // 틈 위쪽 턱이 빛을 받는다
				o = vec4(mix(sand.rgb, spark.rgb, hot) * lip, lip) + o * (1.0 - lip);
				float wall = (1.0 - smoothstep(w * 0.5, w * 0.5 + 5.0, edge)) * max(-n.y, 0.0) * 0.6 * open * bare;  // 아래 판의 그늘진 옆면
				o = vec4(soil.rgb * 0.7 * wall, wall) + o * (1.0 - wall);
				// 들린 판: 이쪽(아래)을 보는 옆면이 드러나고 윗면이 밝아진다
				float tall = 24.0 * bucked * power;
				float down = smoothstep(0.15, 0.3, n.y);
				float face = down * (1.0 - smoothstep(tall - 1.0, tall + 1.0, edge)) * step(0.03, lift);
				float brink = down * smoothstep(tall - 1.0, tall + 0.5, edge) * (1.0 - smoothstep(tall + 2.0, tall + 5.0, edge)) * min(lift * 2.0, 1.0);
				o.rgb += vec3(0.3, 0.2, 0.08) * 0.73 * bucked * (1.0 - face);
				o = vec4(mix(pit.rgb, soil.rgb * 1.25, clamp(edge / max(tall, 1.0), 0.0, 1.0)) * face, face) + o * (1.0 - face);
				o = vec4(sand.rgb * brink, brink) + o * (1.0 - brink);
				float gap = (1.0 - smoothstep(w * 0.5 - 0.6, w * 0.5 + 0.7, edge)) * (next ? 0.92 : 0.5) * bare;
				o = vec4(mix(pit.rgb, soil.rgb * 0.62, clamp(torn, 0.0, 1.0) * smoothstep(0.35, 0.6, texture(noise_tex, px / 48.0 + seed).r)) * gap, gap) + o * (1.0 - gap);
				if (burst >= 0.0) {
					float in_reach = 1.0 - smoothstep(burst_reach - 60.0, burst_reach, length(px - burst_at));
					if (torn > 0.0 && next) {  // 벌어진 금의 가장자리: 그 자리 바닥색 그대로 더 밝게. 마른 붓처럼 끊긴다
						float dry = smoothstep(0.34, 0.56, texture(noise_tex, px / 55.0 + seed * 3.0).r);
						float rim = smoothstep(w * 0.5 - 0.5, w * 0.5 + 1.0, edge) * (1.0 - smoothstep(w * 0.5 + 2.0, w * 0.5 + 6.5, edge)) * min(torn, 1.0) * (0.35 + 0.65 * dry) * (0.45 + 0.55 * max(n.y, 0.0));
						vec3 here = ground(px);
						here *= max(1.75, 0.3 / max(dot(here, LUMA), 0.03));
						o = vec4(min(here, vec3(1.0)) * rim, rim) + o * (1.0 - rim);
					}
					// 땅이 한 번 꺼진다: 판마다 조금씩 다르게 어두워졌다가 돌아온다
					float sag = smoothstep(shut, sunk, burst) * (1.0 - smoothstep(sunk + 0.04, sunk + 0.3, burst)) * in_reach * (1.0 - smoothstep(0.62, 0.95, r + 0.3 * grain)) * (0.3 + 0.12 * ra + 0.3 * grain);
					o = vec4(vec3(0.1, 0.055, 0.03) * sag, sag) + o * (1.0 - sag);
				}
				o *= left * (1.0 - smoothstep(1.0, 1.03, r));
			}
		}
		COLOR = o;
	}
}
