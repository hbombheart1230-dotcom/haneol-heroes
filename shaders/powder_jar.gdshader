shader_type canvas_item;
render_mode blend_premul_alpha;
// 화약 항아리 (PowderJarFx, 30 소다): 진짜 입체 옹기 하나. 온전할 때는 통째로 돌고, 깨지면 같은 그물이 조각마다 흩어져 튀고 구르다 눕는다.
// 그물 (PowderJarMesh): VERTEX.xy + UV.x = 옹기 자리 (z = 입 쪽, 배 반지름 1), UV.y = 조각 × 8 + 갈래 (0 땅 그늘 · 1 먹 테 · 2 겉 · 3 속 · 4 깨진 면 · 5 마개),
// COLOR.rgb = 면이 보는 쪽, COLOR.a = 1. 화면은 비스듬히 내려다본 꼴 (SteelTrapMesh와 같은 눈).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform mat3 rot = mat3(1.0);
uniform vec4 part[16];                 // 조각 가운데 (옹기 자리), w = 0~1 제비
uniform float px = 40.0;               // 배 반지름 (화면 px)
uniform float up = 0.0;                // 땅에서 뜬 높이 (px)
uniform float broke = -1.0;            // 깨진 뒤 초 (0보다 작으면 온전)
uniform float life = 1.1;
uniform float reach = 130.0;           // 조각이 눕는 가장 먼 곳 (px)
uniform vec2 push = vec2(0.0);         // 던져진 쪽으로 밀리는 px
uniform float glow = 0.0;              // 심지 불이 입에 다가온 몫
uniform float hot = 0.0;               // 터진 불빛이 조각을 비추는 몫
uniform vec4 glaze_dark : source_color = vec4(0.17, 0.09, 0.05, 1.0);
uniform vec4 glaze : source_color = vec4(0.45, 0.25, 0.13, 1.0);
uniform vec4 glaze_light : source_color = vec4(0.76, 0.50, 0.28, 1.0);
uniform vec4 clay : source_color = vec4(0.80, 0.58, 0.38, 1.0);
uniform vec4 fire : source_color = vec4(1.0, 0.68, 0.26, 1.0);
uniform vec4 ink : source_color = vec4(0.09, 0.05, 0.035, 1.0);

const vec3 EYE = vec3(0.0, 0.83, 0.56);
const vec3 SUN = vec3(-0.502, 0.15, 0.852);
const float FALL = 1700.0;

varying flat float kind;
varying vec3 nor;
varying vec3 at;    // 옹기 자리 (무늬가 옹기에 붙게)
varying vec2 soft;  // 땅 그늘의 네모 자리

vec2 flat_of(vec3 p) {
	return vec2(p.x, p.y * EYE.z - p.z * EYE.y);
}

vec3 spun(vec3 p, vec3 ax, float a) {
	return p * cos(a) + cross(ax, p) * sin(a) + ax * dot(ax, p) * (1.0 - cos(a));
}

void vertex() {
	float id = floor(UV.y / 8.0);
	kind = floor(UV.y - id * 8.0 + 0.5);
	at = vec3(VERTEX, UV.x);
	soft = VERTEX;
	vec3 n = normalize(COLOR.rgb * 2.0 - 1.0);
	vec4 c = part[int(id + 0.5)];
	vec2 to;
	if (broke < 0.0) {
		nor = rot * n;
		to = flat_of(rot * at) * px;
		if (kind < 0.5) {  // 땅 그늘: 하나만, 뜰수록 넓고 옅다
			to = id < 0.5 ? VERTEX * vec2(1.25, 0.62) * px * (1.0 + up / 420.0) + vec2(up * 0.22, up + px * 0.55) : vec2(0.0);
		} else if (kind > 2.5 && kind < 4.5) {
			to = vec2(0.0);
		}
	} else {
		vec3 mid = rot * c.xyz;
		float w = c.w;
		float w2 = fract(w * 7.31 + 0.17);
		float w3 = fract(w * 13.7 + 0.61);
		float v = mix(210.0, 520.0, w2);
		float land = 2.0 * v / FALL;
		float t2 = max(broke - land, 0.0);
		float v2 = v * 0.34;
		float h = broke < land ? v * broke - 0.5 * FALL * broke * broke : max(v2 * t2 - 0.5 * FALL * t2 * t2, 0.0);
		float still = 1.0 - exp(-broke * 7.5);
		vec2 way = normalize(mid.xy + vec2(cos(w * TAU), sin(w * TAU)) * 0.35);
		vec2 go = (way * reach * mix(0.5, 1.0, w3) + push * (0.4 + 0.6 * w)) * still;
		vec3 ax = normalize(vec3(cos(w3 * TAU), sin(w3 * TAU), 0.35));
		float turn = (w - 0.5) * 2.0 * 11.0 * (1.0 - exp(-broke * 3.4)) + sign(w - 0.5) * broke * 2.0 * (1.0 - step(land, broke));
		vec3 p = spun(rot * (at - c.xyz), ax, turn) + mid * exp(-broke * 9.0) * 1.0;
		nor = spun(rot * n, ax, turn);
		to = flat_of(p) * px * mix(1.0, 0.82, still) + go - vec2(0.0, h);
		if (kind < 0.5) {
			to = VERTEX * vec2(0.52, 0.26) * px * (1.0 - 0.4 * h / 90.0 * step(h, 90.0)) + go + vec2(h * 0.22, px * 0.16);
		} else if (kind > 4.5) {
			to = vec2(0.0);
		}
	}
	if (kind > 0.5 && kind < 1.5) {  // 먹 테: 면이 보는 쪽으로 조금 부풀린 뒤판
		vec2 out_n = flat_of(nor);
		to += out_n / max(length(out_n), 0.25) * 2.6;
	}
	VERTEX = to;
}

void fragment() {
	float gone = broke < 0.0 ? 1.0 : 1.0 - smoothstep(life * 0.72, life, broke);
	if (kind < 0.5) {
		float a = (1.0 - smoothstep(0.35, 1.0, length(soft))) * 0.42 * gone / (1.0 + (broke < 0.0 ? up / 190.0 : 0.0));
		COLOR = vec4(ink.rgb * a, a);
	} else if (kind < 1.5) {
		COLOR = vec4(ink.rgb * gone, gone);
	} else {
		vec3 n = normalize(nor);
		float face = dot(n, EYE);
		if (face < 0.0) {
			discard;
		}
		float ang = atan(at.y, at.x);
		float g = texture(noise_tex, vec2(ang * 0.32, at.z * 0.55)).r;
		float fine = texture(noise_tex, vec2(ang * 0.9, at.z * 1.7 + 0.3)).r;
		float lit = max(dot(n, SUN), 0.0);
		vec3 c;
		if (kind < 2.5) {
			float s = 0.10 + 0.86 * pow(lit, 1.15) + (g - 0.5) * 0.30;
			c = mix(glaze_dark.rgb, glaze.rgb, smoothstep(0.05, 0.42, s));
			c = mix(c, glaze_light.rgb, smoothstep(0.52, 1.0, s) * 0.85);
			// 손가락으로 훑은 물결 한 줄과 어깨의 가는 테 둘 (옹기 무늬)
			float wave = abs(at.z - 0.02 - 0.12 * sin(ang * 6.0) + (fine - 0.5) * 0.05);
			float band = 1.0 - smoothstep(0.030, 0.055, wave);
			band = max(band, (1.0 - smoothstep(0.012, 0.026, abs(at.z - 0.36))) * 0.8);
			band = max(band, (1.0 - smoothstep(0.012, 0.026, abs(at.z - 0.44))) * 0.8);
			c = mix(c, mix(glaze.rgb, clay.rgb, 0.25 + 0.75 * lit), band * 0.75);
			if (at.z > 0.745 && at.z < 0.905) {  // 목에 감은 새끼줄
				float twist = sin(ang * 26.0 + at.z * 60.0);
				c = mix(vec3(0.36, 0.25, 0.14), vec3(0.86, 0.70, 0.46), clamp(0.25 + 0.55 * lit + 0.25 * twist, 0.0, 1.0));
			} else {  // 유약에 맺힌 빛
				float gloss = dot(n, normalize(SUN + EYE));
				c = mix(c, vec3(1.0, 0.94, 0.84), smoothstep(0.945, 0.975, gloss + (g - 0.5) * 0.03) * 0.85);
			}
			c = mix(c, glaze_dark.rgb * 0.7, (1.0 - smoothstep(0.0, 0.34, face)) * 0.6);
		} else if (kind < 3.5) {
			c = clay.rgb * (0.42 + 0.45 * lit + (g - 0.5) * 0.2);
		} else if (kind < 4.5) {
			c = clay.rgb * (0.78 + 0.42 * lit);
		} else {  // 마개: 기름 먹인 삼베
			c = mix(vec3(0.42, 0.33, 0.22), vec3(0.90, 0.80, 0.60), clamp(0.2 + 0.8 * lit + (fine - 0.5) * 0.6, 0.0, 1.0));
		}
		float near = exp(-pow(length(at - vec3(0.0, 0.0, 1.05)) * 1.5, 2.0));
		c = mix(c, fire.rgb, clamp(near * glow, 0.0, 0.8));
		c = mix(c, fire.rgb * (kind > 2.5 ? 1.15 : 0.95), hot * (kind > 2.5 ? 0.6 : 0.18));
		float a = smoothstep(0.0, 0.05, face) * gone;
		COLOR = vec4(c * a, a);
	}
}
