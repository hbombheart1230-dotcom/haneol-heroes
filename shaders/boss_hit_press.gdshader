shader_type canvas_item;
render_mode blend_premul_alpha;
// 바닥 전체가 눌려 밀려나는 한 겹 (BossHitFx, 30): 가운데에서 눌린 자국이 맞는 넓이 끝까지 번진다. 앞머리는 들린 바닥 (찢긴 종이처럼 고르지 않다),
// 지나간 안쪽은 비지 않고 먼지와 갈라진 자국이 남았다가 바랜다 — 고리가 아니라 넓이로 읽히게.
// 그물 = BossHitMesh.disc: VERTEX = UV = -1.25~1.25 (1 = 판정 끝). INSTANCE_CUSTOM: x = 태어난 때, z = 씨앗, w = 수명 초.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.85, 0.7, 1.0);
uniform vec4 body : source_color = vec4(0.6, 0.5, 0.35, 1.0);
uniform vec4 deep : source_color = vec4(0.3, 0.22, 0.14, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.06, 0.04, 1.0);
uniform float run = 0.17;    // 앞머리가 끝에 닿는 초
uniform float lift = 0.2;    // 앞머리 두께 (반지름의 몫)
uniform float cracks = 0.7;  // 갈라진 자국의 세기
uniform float dust = 0.6;    // 안쪽 먼지의 세기
uniform float wet = 0.0;     // 1 = 젖은 진흙 (매끈하고 짙다)
uniform float fleck = 0.0;   // 흰 알갱이 (눈)
uniform float squash = 0.8;

varying flat float age;
varying flat float life;
varying flat float seed;
varying vec2 p;

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	seed = INSTANCE_CUSTOM.z;
	p = VERTEX;
	VERTEX = age < life ? VERTEX * vec2(1.0, squash) : vec2(0.0);
}

float nz(vec2 q) {
	return texture(noise_tex, q + seed * 7.3).r;
}

void fragment() {
	float d = length(p);
	vec2 dir = p / max(d, 0.001);
	// 앞머리는 방향마다 조금 앞서거나 처진다 (둥근 고리로 안 보이게)
	float rag = (nz(dir * 0.32) - 0.5) * 0.34 + (nz(dir * 0.7 + 0.4) - 0.5) * 0.16 + (nz(p * 1.3) - 0.5) * 0.12;
	float k = clamp(age / run, 0.0, 1.0);
	float front = mix(0.12, 0.97, 1.0 - pow(1.0 - k, 2.0)) + rag;
	float behind = front - d;                       // + = 이미 지나간 안쪽
	float gone = smoothstep(run * 1.2, life, age);  // 가라앉는 몫
	float inside = smoothstep(0.0, 0.03, behind);
	// 안쪽: 눌린 그늘 → 먼지 결 (바깥으로 끌린다)
	float ray = nz(p * 1.15 + dir * (0.25 - age * 0.45));  // 방사형 줄이 아니라 뭉게뭉게 (마른 잎처럼 보이지 않게)
	float puff = nz(p * 0.55 - dir * age * 0.5);
	vec3 c = mix(deep.rgb, body.rgb, smoothstep(0.3, 0.62, puff * 0.6 + ray * 0.45));
	c = mix(c, core.rgb, smoothstep(0.52, 0.68, puff * 0.55 + ray * 0.5) * (1.0 - 0.7 * wet));
	c = mix(c, deep.rgb, wet * 0.45);
	float a = inside * mix(0.5 + 0.35 * dust, 0.9, wet) * (0.62 + 0.5 * puff);
	// 갈라진 자국: 가운데에서 바깥으로 뻗는 가는 골
	float ang = nz(vec2(d * 0.35, 0.2)) * 0.22;
	float vein = abs(nz(dir * mix(0.55, 0.75, d) + ang) - 0.5);
	float split = (1.0 - smoothstep(0.006, 0.022 + 0.012 * d, vein)) * smoothstep(0.1, 0.2, d) * inside * cracks;
	c = mix(c, ink.rgb, split);
	a = max(a, split * 0.9);
	// 들린 앞머리: 바깥 면은 밝고 밑은 그늘, 다 간 뒤에는 부서져 내린다
	float thick = lift * (0.65 + 0.8 * nz(dir * 0.8 + 0.7)) * (1.0 - 0.75 * gone);
	float rim = behind / max(thick, 0.001);
	float torn = smoothstep(0.35, 0.75, nz(p * 1.9 + 0.3) + 0.35 - gone * 0.9);
	float on_rim = step(0.0, rim) * (1.0 - smoothstep(0.75, 1.0, rim)) * torn;
	vec3 face = mix(hot.rgb, core.rgb, smoothstep(0.1, 0.45, rim));
	face = mix(face, body.rgb, smoothstep(0.45, 0.85, rim));
	face = mix(ink.rgb, face, smoothstep(0.0, 0.09, rim));
	c = mix(c, face, on_rim * (1.0 - 0.3 * wet));
	a = max(a, on_rim * (1.0 - gone));
	// 흰 알갱이
	float bit = smoothstep(0.7, 0.76, nz(p * 2.7 - dir * age * 0.6)) * inside * fleck;
	c = mix(c, hot.rgb, bit);
	a = max(a, bit * 0.9);
	a *= (1.0 - smoothstep(0.25, 1.0, gone) * 0.999) * (1.0 - smoothstep(1.12, 1.22, d));
	COLOR = vec4(c * a, a);
}
