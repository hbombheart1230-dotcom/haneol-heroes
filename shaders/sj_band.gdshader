shader_type canvas_item;
render_mode blend_premul_alpha;
// 정음진의 작은 글자 줄 (SjBand, 28): 크기·겹·도는 빠르기는 예전 그대로, 그리는 법만 바꾼다. 줄 하나 = 그리기 한 번.
// 글자마다 획순대로 써지고, 치는 박자에 한 줄의 글자가 가장 진해졌다 식고(heat), 끝날 때는 줄의 꼬리 글자부터 마른다(dry).
// 작은 글자라 털 자국 대신: 밝은 금 속 + 굵은 먹 테 + 바깥의 옅은 한지빛 — 어두운 바닥에서도 밝은 바닥에서도 뜬다. 그물은 SjLetterMesh.
// INSTANCE_CUSTOM: x = 쓰기 시작하는 나이(초), y = 글자 번호, z = 줄에서의 자리 0~1, w = 지금 친 글자 1 → 0.
uniform float age = 0.0;
uniform float write = 0.16;
uniform float heat = 0.0;
uniform float dry = 0.0;
uniform float life = 0.0;  // 0보다 크면 글자마다 제 나이로 마른다 (되울림: 써진 뒤 이 초에 사라짐)
uniform float slender = 0.0;  // 1 = 마를 때 획이 바깥부터 가늘어진다 (흩날리는 글자, 37). 0이면 먹 테가 금빛으로 바뀌며 옅어진다: 큰 글자는 속이 메워져 덩어리로 보였다
uniform float strength = 1.0;  // 바깥 줄은 옅게
uniform float thick = 0.115;
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec4 gold : source_color = vec4(0.98, 0.78, 0.27, 1.0);
uniform vec4 deep : source_color = vec4(0.62, 0.38, 0.09, 1.0);
uniform vec4 ink : source_color = vec4(0.075, 0.05, 0.035, 1.0);
uniform vec4 paper : source_color = vec4(0.96, 0.9, 0.74, 1.0);
varying flat vec4 inst;
varying float dist;
varying float wide;
varying float s;
varying float along;

const float EXT = 2.6;

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void vertex() {
	inst = INSTANCE_CUSTOM;
	float set = floor((UV.x + 2.0) / 4.0);
	s = UV.y;
	along = COLOR.a;
	float w = thick * mix(1.0, COLOR.b * 2.0, 0.55);  // 작은 글자는 눌림을 덜 탄다
	dist = w * (UV.x - set * 4.0) * EXT;
	wide = w;
	VERTEX = abs(set - inst.y) < 0.5 ? VERTEX + (COLOR.rg * 2.0 - 1.0) * dist : vec2(0.0);
}

void fragment() {
	float u = abs(dist / wide);
	float t = age - inst.x;
	float front = t / write;
	float drawn = 1.0 - sm(front - 0.05, front + 0.03, s);
	// 꼬리부터 마름: 줄의 끝 글자가 먼저, 글자 안에서는 획 끝이 먼저
	float gone = clamp(dry * 2.0 - (1.0 - inst.z) * 0.9 + (s - 0.5) * 0.25, 0.0, 1.0);
	if (life > 0.0) {
		gone = clamp((t - life * 0.5) / (life * 0.5) + (s - 0.5) * 0.25, 0.0, 1.0);
	}
	drawn *= 1.0 - sm(0.45, 0.8, gone);
	if (drawn < 0.01) {
		discard;
	}
	float fresh = exp(-max(t - write, 0.0) * 6.0) * step(0.0, t);  // 갓 써진 글자도 잠깐 밝다
	float k = max(max(heat, inst.w), fresh * 0.7) * (1.0 - gone);
	float core = 1.0 - sm(0.72, 1.0, u);
	float slim = slender * sm(0.0, 0.7, gone);
	float rim = 1.0 - sm(mix(1.5 + 0.35 * k, 0.3, slim), mix(1.85 + 0.35 * k, 0.6, slim), u);
	float glow = (1.0 - sm(1.2, EXT, u)) * (0.08 + 0.5 * k);
	vec3 c = mix(gold.rgb * 0.88, gold.rgb, k);
	c = mix(c, deep.rgb, 0.3 * sm(0.0, 0.5, gone));  // 마를 때 어두워지지 않고 제 빛깔로 옅어진다 (끝의 갈색 덩어리 31)
	c = mix(c, hot.rgb, k * (1.0 - sm(0.15, 0.7, u)));
	c = mix(ink.rgb, c, mix(core, 1.0, sm(0.15, 0.5, gone) * (1.0 - slender)));  // 먹 가장자리도 마르며 사라진다 (속까지 먹빛이 되지 않게)
	float show = mix(strength, 1.0, k);
	float a = rim * 0.94 * show * drawn;
	COLOR = vec4(c * a + paper.rgb * glow * drawn * (1.0 - a), a);
}
