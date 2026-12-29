shader_type canvas_item;
render_mode blend_premul_alpha;
// 맞은 바닥에서 튀는 조각 몇 (BossHitFx, 30): 맞은 자리 둘레에서 솟아 포물선으로 떨어지고, 한 번 낮게 튀고 눕는다. 떠 있는 동안 땅에 제 그늘이 있다
// — 바닥과 색이 같아도 그늘과 윗면의 밝기로 덩이가 읽힌다. 한 그물 = 조각 아홉 (모두 다른 방향·크기·때).
// 그물 (BossHitMesh.chips): VERTEX = 조각 모양 (크기 1), UV.x = 밝기 (0 = 먹 테, 0.1~1 = 면, 2 = 땅 그늘) + 4 × 벌, UV.y = 크기 몫.
// COLOR: r = 방향, g = 멀리, b = 높이, a = 돎. INSTANCE_CUSTOM: x = 태어난 때, y = 벌, w = 수명 초.

uniform float now = 0.0;
uniform float cool = 0.35;  // 봉우리가 꺼진 뒤 어두워지는 몫
uniform vec4 dark : source_color = vec4(0.45, 0.3, 0.17, 1.0);
uniform vec4 light : source_color = vec4(0.95, 0.75, 0.45, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.05, 0.03, 1.0);
uniform float size = 0.13;
uniform float longer = 1.0;
uniform float rise = 0.6;
uniform float fly = 0.42;
uniform float from = 0.2;
uniform float squash = 0.8;
uniform float reach = 1.0;  // 떨어지는 자리 배율
uniform float soft = 0.0;  // 1 = 젖은 진흙
uniform float shard = 0.0;  // 1 = 뾰족한 파편: 날아가는 쪽을 보고, 날수록 늘어나며 일찍부터 옅어진다

varying flat float age;
varying flat float life;
varying float shade;
varying float up_k;

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	float set = floor((UV.x + 0.5) / 4.0);
	shade = UV.x - set * 4.0;
	float t1 = fly * (0.7 + 0.6 * COLOR.b);
	float t2 = t1 * 0.4;
	float h1 = rise * (0.35 + 0.65 * COLOR.b);
	float u = clamp(age / t1, 0.0, 1.0);
	float q = clamp((age - t1) / t2, 0.0, 1.0);
	float h = h1 * 4.0 * u * (1.0 - u) + (u >= 1.0 ? h1 * 0.16 * (1.0 - soft) * 4.0 * q * (1.0 - q) : 0.0);  // 진흙은 튀지 않는다
	float far = mix(from, (0.55 + 0.5 * COLOR.g) * reach, u * mix(0.86, 1.0, soft) + 0.14 * (1.0 - soft) * q);
	vec2 dir = vec2(cos(COLOR.r * TAU), sin(COLOR.r * TAU) * squash);
	float turn = (COLOR.a - 0.5) * 22.0 * (min(age, t1) + 0.35 * q * t2) + COLOR.a * TAU;
	vec2 p = VERTEX * vec2(longer, 1.0);
	float s = size * UV.y;
	if (shade > 1.5) {  // 땅 그늘: 높이 뜰수록 작고 옅다
		up_k = 1.0 - 0.6 * h / max(rise, 0.01);
		p = p * vec2(1.0, 0.42) * s * 1.15 * up_k + dir * far + vec2(0.0, s * 0.35);
	} else {
		up_k = 1.0;
		vec2 rock = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
		vec2 v = dir * ((0.55 + 0.5 * COLOR.g) * reach - from) - vec2(0.0, h1 * 4.0 * (1.0 - 2.0 * u));  // 날아가는 쪽
		vec2 way = normalize(v + vec2(0.0001, 0.0));
		vec2 blob = vec2(VERTEX.x * (VERTEX.x < 0.0 ? 1.0 + 1.9 * min(length(v), 1.5) : 1.0), VERTEX.y * 0.8);  // 뒤가 늘어지는 방울
		vec2 wet = u < 1.0 ? mat2(way, vec2(-way.y, way.x)) * blob : VERTEX * vec2(1.0 + 0.75 * q, mix(0.8, 0.42, q));  // 떨어지면 납작하게 붙는다
		vec2 slim = mat2(way, vec2(-way.y, way.x)) * (VERTEX * vec2(longer * (0.75 + 0.7 * u), 1.0 - 0.35 * u));
		p = mix(mix(rock, slim, shard), wet, soft) * s + dir * far - vec2(0.0, h);
	}
	VERTEX = abs(set - INSTANCE_CUSTOM.y) < 0.5 && age < life ? p : vec2(0.0);
}

void fragment() {
	float out_a = 1.0 - smoothstep(mix(0.7, 0.6, shard), 1.0, age / max(life, 0.01));
	if (shade > 1.5) {
		float a = 0.5 * up_k * out_a;
		COLOR = vec4(ink.rgb * a, a);
	} else {
		vec3 c = shade < 0.05 ? ink.rgb : mix(dark.rgb, light.rgb, clamp(mix(shade, smoothstep(0.1, 1.0, shade) * 0.8 + 0.1, soft), 0.0, 1.0));
		c *= 1.0 - cool * smoothstep(0.085, 0.245, age);
		COLOR = vec4(c * out_a, out_a);
	}
}
