shader_type canvas_item;
// 잘리는 대숲 (30, BambooReapFx): 가는 대가 솟아 서고, 낫날이 지난 대부터 벤 금이 번쩍 → 한 박자 → 윗동이 빗금을 따라 미끄러져 넘어감 → 잎이 늦게 내려앉음.
// 꼭짓점 = 밑동 자리, UV = 줄기 안의 자리 (옆 px, 높이 px. 잎은 길이 0~1, 폭 ±1), COLOR = (키 ÷ 256, 줄기 씨앗, 잎 씨앗, 무엇 ÷ 8: 그늘 · 밑동 · 윗동 · 달린 잎 · 흩날리는 잎).
#include "res://shaders/flow_common.gdshaderinc"

uniform sampler2D stem_tex : filter_linear;
uniform vec4 stem_rect = vec4(172.0, 252.0, 76.0, 194.0);
uniform vec4 tint = vec4(1.0);
uniform float dull = 0.65; // 색표로 물들인 몫
uniform float age = 9.0;   // 솟기 시작한 뒤 초
uniform float hit = -1.0;  // 친 뒤 초 (음수 = 아직)
uniform float gone = 0.0;  // 예고가 끊겨 도로 들어간 몫
uniform vec2 origin = vec2(0.0);
uniform float aim = 0.0;
uniform float side = -1.0;
uniform float start_k = 0.3;
uniform float draw_t = 0.24;
uniform float flatten = 0.62;
uniform float half_px = 6.5;
uniform float cut_px = 44.0;
uniform float slope = 1.1;
uniform float leaf_px = 30.0;
uniform float rise = 0.2;
uniform float beat = 0.14;
uniform float slide = 0.12;
uniform float fall = 0.3;
uniform float fade = 0.18;
uniform float stump = 0.75;
uniform float leaves_time = 1.15;
uniform float slide_px = 15.0;
varying flat float what;
varying flat float since;  // 이 대가 베인 뒤 초
varying flat float sprout; // 솟은 몫만큼 뺀 높이 (px)
varying flat float low;    // 넘어가는 쪽 (±1)
varying flat float rnd;
varying float see;
varying vec2 p;

float cut_time(vec2 foot) {
	vec2 q = foot - origin;
	float a = side * (atan(q.y, q.x) - aim);
	float s = (mod(a + PI, TAU)) / TAU;
	return draw_t * (1.0 - sqrt(clamp(1.0 - (s - start_k) / (1.0 - start_k), 0.0, 1.0)));
}

vec2 fall_dir(vec2 foot) {
	vec2 o = normalize(foot);
	vec2 v = normalize(vec2(-o.y, o.x) * side * 0.8 + o * 0.55);
	v.y = min(v.y, 0.4);
	return abs(v.x) < 0.5 ? normalize(vec2(v.x >= 0.0 ? 0.5 : -0.5, v.y)) : normalize(v);
}

// 벤 뒤 t초의 윗동에서 줄기 안의 자리 q (옆, 높이). 밑동 자리에서 잰 화면 px.
vec2 top_at(vec2 q, vec2 dir, float t, float tall) {
	float f = dir.x >= 0.0 ? 1.0 : -1.0;
	float up = q.y - cut_px;
	float u = clamp(up / max(tall - cut_px, 1.0), 0.0, 1.0);
	float sl = clamp((t - beat) / slide, 0.0, 1.0);
	sl *= sl;
	float bend = 0.026 * min(tall / 180.0, 1.0) * min(tall / 180.0, 1.0);
	float k = clamp((t - beat - slide * 0.6 - u * bend) / fall, 0.0, 1.0);  // 끝이 조금 뒤처져 휜다
	k = k * k * k;
	float a = k * PI * 0.5;
	float down = t - beat - slide * 0.6 - fall;
	a -= down > 0.0 ? 0.1 * abs(sin(down * 22.0)) * exp(-down * 12.0) : 0.0;  // 닿고 한 번 튄다
	vec2 axis = vec2(0.0, -cos(a)) + vec2(dir.x, dir.y * flatten) * sin(a);
	vec2 across = normalize(vec2(-axis.y, axis.x));
	vec2 base = vec2(f * slide_px * sl, -cut_px * (1.0 - k) + slide_px * slope * sl * (1.0 - k));
	base.x += t > 0.0 ? sin(t * 70.0) * exp(-t * 20.0) * 3.0 * u : 0.0;  // 날이 지난 떨림
	return base + axis * up + across * q.x;
}

void vertex() {
	what = floor(COLOR.a * 8.0 + 0.5);
	float tall = COLOR.r * 256.0;
	float kin = COLOR.g;
	float leaf_k = COLOR.b;
	rnd = fract(kin * 7.31 + leaf_k * 3.17);
	vec2 foot = VERTEX;
	vec2 dir = fall_dir(foot);
	low = dir.x >= 0.0 ? 1.0 : -1.0;
	float grown = clamp((age - kin * 0.1) / rise, 0.0, 1.0);
	grown = 1.0 - pow(1.0 - grown, 3.0);
	grown *= 1.0 - gone;
	sprout = tall * (1.0 - grown);
	since = hit < 0.0 ? -1.0 : hit - cut_time(foot);
	float t = max(since, 0.0);
	float lies = beat + slide * 0.6 + fall;
	p = UV;
	see = 1.0;
	vec2 at = vec2(0.0);
	float sway = sin(age * 3.0 + kin * TAU) * 2.0;
	if (what < 0.5) {  // 밑동의 그늘
		at = UV * vec2(half_px * 2.6, half_px * 1.2);
		see = grown * (1.0 - smoothstep(stump, stump + 0.2, t));
	} else if (what < 1.5) {
		at = vec2(UV.x, -(UV.y - sprout));
		see = 1.0 - smoothstep(stump, stump + 0.2, t);
	} else if (what < 2.5) {
		at = top_at(UV, dir, t, tall) + vec2(sway * (UV.y / tall), sprout);
		see = 1.0 - smoothstep(lies - 0.05, lies - 0.05 + fade, t);
	} else if (what < 3.5) {  // 달린 잎: 위쪽 마디에서 비스듬히 처진다
		float turn = (fract(leaf_k * 4.0) * 0.5 + 0.75) * (mod(floor(leaf_k * 4.0), 2.0) < 0.5 ? 1.0 : -1.0);
		vec2 way = vec2(sin(turn * 1.5), cos(turn * 1.5));
		float size = leaf_px * (0.75 + 0.5 * rnd);
		vec2 q = vec2(0.0, tall * mix(0.66, 0.99, leaf_k)) + way * UV.x * size + vec2(-way.y, way.x) * UV.y * size * 0.21;
		q.y -= UV.x * UV.x * size * 0.45;
		at = top_at(q, dir, t, tall) + vec2(sway * (q.y / tall), sprout);
		see = grown * (1.0 - smoothstep(lies - 0.05, lies - 0.05 + fade, t));
	} else {  // 떨어져 나온 잎: 벤 뒤에야 흩날려 내려앉는다
		float w = max(t - beat - 0.1 * leaf_k, 0.0);
		float drop = clamp(w / (0.55 + 0.25 * kin), 0.0, 1.0);
		vec2 from = vec2(0.0, -tall * mix(0.6, 0.95, leaf_k));
		vec2 mid = from * (1.0 - drop * drop * (1.6 - 0.6 * drop)) + vec2(dir.x, dir.y * flatten) * (30.0 + 60.0 * kin) * (1.0 - exp(-w * 2.6));
		mid.x += sin(w * 9.0 + kin * TAU) * 9.0 * (1.0 - drop);
		float a = kin * TAU + sin(w * 8.0 + leaf_k * TAU) * 1.1 * (1.0 - drop);
		float size = leaf_px * (0.5 + 0.35 * leaf_k);
		vec2 way = vec2(cos(a), sin(a) * 0.7);
		at = mid + way * (UV.x - 0.5) * size + vec2(-way.y, way.x) * UV.y * size * 0.17;
		see = step(0.001, w) * (1.0 - smoothstep(leaves_time - 0.25, leaves_time, t));
	}
	VERTEX = foot + at;
}

void fragment() {
	if (what < 0.5) {
		COLOR = vec4(ink_col.rgb, 0.4 * see * (1.0 - smoothstep(0.4, 1.0, length(p))));
	} else if (what > 2.5) {  // 잎: 뾰족한 두 끝, 한쪽이 밝고 가운데 맥 한 올
		float wide = pow(sin(PI * pow(clamp(p.x, 0.0, 1.0), 0.7)), 0.8);
		float d = abs(p.y) / max(wide, 0.02);
		vec3 c = mix(body_col.rgb, core_col.rgb, step(0.0, p.y) * 0.7 + rnd * 0.3);
		c = mix(c, ink_col.rgb, smoothstep(0.62, 0.85, d));
		COLOR = vec4(c, see * (1.0 - smoothstep(0.85, 1.0, d)));
	} else {
		float u = p.x / half_px;
		float from_cut = p.y - (cut_px - low * p.x * slope);  // + = 윗동 쪽
		float node = half_px * 6.0;
		vec2 uv = vec2(stem_rect.x + stem_rect.z * clamp(u * 0.5 + 0.5, 0.03, 0.97), stem_rect.y + stem_rect.w * (1.0 - fract((p.y / node + rnd) * 0.5)));
		vec3 c = textureLod(stem_tex, uv / vec2(textureSize(stem_tex, 0)), 0.0).rgb * tint.rgb;
		float lit = dot(c, vec3(0.35, 0.5, 0.15));  // 그림의 진초록을 이 무대의 누런 풀빛으로 (결의 밝기만 남긴다)
		c = mix(c, lit < 0.45 ? mix(deep_col.rgb, body_col.rgb, lit / 0.45) : mix(body_col.rgb, core_col.rgb, (lit - 0.45) / 0.35), dull);
		c = mix(c, ink_col.rgb, smoothstep(0.62, 0.95, abs(u)) * 0.85);
		c *= 1.0 - 0.28 * smoothstep(-0.1, 0.8, u);
		if (since >= 0.0) {
			float face = what < 1.5 ? 1.0 - smoothstep(4.0, 5.5, -from_cut) : 1.0 - smoothstep(2.0, 3.5, from_cut);  // 벤 낯: 흰 속살
			c = mix(c, hot_col.rgb, face * 0.95);
			float flash = (1.0 - smoothstep(0.05, 0.16, since)) * (1.0 - smoothstep(5.0, 9.0, abs(from_cut)));  // 날이 지난 금
			c = mix(c, vec3(1.0, 1.0, 0.94), flash);
		}
		float a = 1.0 - smoothstep(1.0, 1.0 + 1.5 / half_px, abs(u));
		a *= step(sprout, p.y);  // 아직 땅속
		COLOR = vec4(c, a * see);
	}
}
