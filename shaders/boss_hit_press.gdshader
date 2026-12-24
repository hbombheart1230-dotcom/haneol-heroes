shader_type canvas_item;
render_mode blend_premul_alpha;
// 바닥 전체가 맞은 한 겹 (BossHitFx, 30): 가운데에서 맞는 넓이 끝까지 굵은 금 몇 줄이 뻗는다. 면으로 채우지 않고 테두리도 없다 (메인 12-25:
// 밝은 테두리를 두른 납작한 얼룩은 덩어리로 보인다). 넓이는 금의 길이와 그 사이로 솟는 먼지(jets)가 말한다. 금은 한쪽 턱이 밝아 깊이로 읽힌다.
// 그물 = BossHitMesh.disc: VERTEX = -1.25~1.25 (1 = 판정 끝, 원 그대로: 판정이 원이라 눕히지 않는다). INSTANCE_CUSTOM: x = 태어난 때, z = 씨앗, w = 수명 초.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.85, 0.7, 1.0);
uniform vec4 body : source_color = vec4(0.6, 0.5, 0.35, 1.0);
uniform vec4 deep : source_color = vec4(0.3, 0.22, 0.14, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.06, 0.04, 1.0);
uniform float run = 0.17;     // 금이 끝에 닿는 초
uniform float wide = 0.07;    // 가운데에서의 금 굵기의 반 (반지름의 몫)
uniform float cracks = 0.9;   // 금의 진하기
uniform float soft = 0.0;     // 1 = 모래·진흙의 무른 골 (넓고 가장자리가 풀어짐)
uniform float fleck = 0.0;    // 떠서 흩어지는 흰 가루 (눈)

varying flat float age;
varying flat float life;
varying flat float seed;
varying vec2 p;

const int RAYS = 7;

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	seed = INSTANCE_CUSTOM.z;
	p = VERTEX;
	VERTEX = age < life ? VERTEX : vec2(0.0);
}

float rnd(float n) {
	return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453);
}

float nz(vec2 q) {
	return textureLod(noise_tex, q + seed * 7.3, 0.0).r;
}

// 금 한 줄: q = 뿌리에서의 자리, dir = 가는 쪽, full = 길이, w0 = 뿌리 굵기. x = 골, y = 밝은 턱.
vec2 split(vec2 q, vec2 dir, float full, float w0, float id, float grown) {
	float along = dot(q, dir);
	float side = dot(q, vec2(-dir.y, dir.x));
	float reach = full * grown;
	float blur = mix(0.012, 0.05, soft);
	// 금에서 먼 점은 결을 읽기 전에 끝낸다 (점마다 금 열넷 × 3번 읽기가 비싸다)
	if (along < -0.02 || along > reach || abs(side) > 0.21 * along + 0.05 + 2.5 * w0 + blur) {
		return vec2(0.0);
	}
	side += (nz(vec2(along * 0.55, id * 0.37)) - 0.5) * 0.42 * along + (nz(vec2(along * 1.9, id * 0.71)) - 0.5) * 0.1;
	float t = clamp(along / max(full, 0.01), 0.0, 1.0);
	float w = w0 * mix(1.0, 0.16, t) * (0.7 + 0.6 * nz(vec2(along * 2.4, id)));
	float on = smoothstep(-0.02, 0.03, along) * (1.0 - smoothstep(reach - 0.05, reach, along));
	float pit = (1.0 - smoothstep(w, w + blur, abs(side))) * on;
	float lip = (1.0 - smoothstep(w * 0.6, w * 0.6 + blur, abs(side - w * 1.25))) * on * step(0.0, side);
	return vec2(pit, lip);
}

void fragment() {
	float d = length(p);
	if (d > 1.13 || age >= life) {
		discard;
	}
	float grown = 1.0 - pow(1.0 - clamp(age / run, 0.0, 1.0), 2.0);
	float heal = smoothstep(run * 1.6, life, age);
	vec2 best = vec2(0.0);
	for (int i = 0; i < RAYS; i++) {
		float id = float(i);
		float a = (id + 0.75 * (rnd(id) - 0.5)) / float(RAYS) * TAU + seed * TAU;
		vec2 dir = vec2(cos(a), sin(a));
		float full = 0.8 + 0.2 * rnd(id + 20.0);
		best = max(best, split(p, dir, full, wide, id, grown));
		// 곁가지: 반쯤에서 갈라져 판정 끝 쪽으로
		float at = 0.34 + 0.2 * rnd(id + 40.0);
		float turn = (rnd(id + 60.0) < 0.5 ? -1.0 : 1.0) * (0.45 + 0.35 * rnd(id + 80.0));
		vec2 dir2 = vec2(cos(a + turn), sin(a + turn));
		best = max(best, split(p - dir * at, dir2, (full - at) * 0.85, wide * 0.5, id + 30.0, clamp((grown - at) / (1.0 - at), 0.0, 1.0)));
	}
	// 눌린 가운데: 가장자리 없이 옅게
	float shade = (1.0 - smoothstep(0.0, 0.62, d + (nz(p * 0.6) - 0.5) * 0.4)) * 0.42 * (1.0 - heal);
	vec3 c = deep.rgb;
	float a = shade;
	float lip = best.y * cracks * (1.0 - heal) * (1.0 - 0.5 * soft);
	c = mix(c, mix(core.rgb, hot.rgb, 0.4), lip);
	a = max(a, lip * 0.9);
	float pit = best.x * cracks * (1.0 - smoothstep(0.55, 1.0, heal));
	c = mix(c, mix(ink.rgb, deep.rgb, soft * 0.7), pit);
	a = max(a, pit * mix(0.95, 0.75, soft));
	// 흰 가루: 바깥과 위로 떠가며 흩어진다
	if (fleck > 0.0) {
		vec2 q = p - p * age * 0.7 + vec2(0.0, age * 0.55);
		float n = nz(q * 0.75) * 0.85 + nz(q * 1.7 + 0.3) * 0.15;  // 점이 아니라 풀어진 눈가루 구름
		float bit = smoothstep(0.54, 0.86, n) * (1.0 - smoothstep(0.75 * grown + 0.05, grown + 0.12, d)) * (1.0 - smoothstep(0.35, 1.0, age / life)) * fleck;
		c = mix(c, vec3(1.0), bit);
		a = max(a, bit * 0.8);
	}
	COLOR = vec4(c * a, a);
}
