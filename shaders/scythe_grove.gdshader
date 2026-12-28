shader_type canvas_item;
// 엇갈린 낫에 베이는 대숲 (ScytheGrove, 33 죽림공 필살): 대가 솟고 → 낫 자국이 줄을 따라 그어지고 → 지난 대부터 윗동이 낫이 간 쪽으로 튕겨 구르고 → 잎이 쓸려 날린다.
// 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 낫 자국 · 1 밑동 · 2 윗동 · 3~8 달린 잎 · 9 날리는 잎), y = 길이 0..1.
// INSTANCE_CUSTOM = (늦음 초, 크기 px (자국 굵기·대의 키·잎 길이), 자국의 반 길이·대 굵기의 반·잎이 가는 px, 씨) · COLOR = (0 자국·0.5 잎·1 대, 낫 쪽 바퀴, 씨 둘, 잎이 몸 위인가).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D stem_tex : filter_linear;
uniform vec4 stem_rect = vec4(172.0, 252.0, 76.0, 194.0);
uniform vec4 hot : source_color = vec4(0.97, 1.0, 0.86, 1.0);
uniform vec4 core : source_color = vec4(0.66, 0.8, 0.4, 1.0);
uniform vec4 body : source_color = vec4(0.27, 0.47, 0.22, 1.0);
uniform vec4 deep : source_color = vec4(0.12, 0.25, 0.14, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.09, 0.06, 1.0);
uniform bool air = false;
uniform vec2 due = vec2(-99.0);
uniform vec2 stay = vec2(0.3, 0.45);
uniform float fade = 0.4;
uniform float sweep = 9000.0;
uniform float born = 0.8;  // 놓인 때가 치기 몇 초 전인가 (0 = 치는 순간: 둘째 줄의 대는 그 뒤에 솟는다)

const float STAND = 0.72;  // 치기 이만큼 전부터 솟는다
const float CUT = 0.3;     // 벤 자리 (키의 몫)

varying flat vec4 k;  // 부분, 씨, 베인 뒤 초, 삭은 몫
varying flat vec4 h;  // 키, 굵기의 반, 씨 둘, 솟은 몫
varying vec2 q;       // 가로 -1..1, 줄기 높이 px 또는 길이 0..1

vec2 spin(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

// (ScytheGrove.top_at과 같은 식) 윗동의 점 (밑동 기준, 높이 up px · 옆 x px)이 벤 뒤 t초에 있는 곳: 튕겨 오르며 낫이 간 쪽으로 눕는다.
vec2 top_at(vec2 p, float px, vec2 aim, float t, float s) {
	float cut = px * CUT;
	float mid = px * 0.62;
	float w = max(t - 0.045, 0.0);  // 멈춘 듯한 한 박자
	float go = 1.0 - exp(-w * 4.6);
	float side = aim.x >= 0.0 ? 1.0 : -1.0;
	float a = atan(aim.x, -aim.y) * (0.93 + 0.14 * s) * (1.0 - exp(-w * 6.0));  // 낫이 간 쪽으로 눕는다: 줄 밖(살 곳)으로 안 눕게
	vec2 c = vec2(0.0, -mid) + aim * (px * 0.35 + 90.0 * s) * go;
	c.y += -4.0 * (12.0 + 14.0 * s) * min(w / 0.42, 1.0) * (1.0 - min(w / 0.42, 1.0)) + mid * 0.72 * min(w / 0.42, 1.0) * min(w / 0.42, 1.0);
	return c + spin(vec2(p.x, mid - p.y), a) + vec2(side * 7.0 * smoothstep(0.0, 0.05, t), 0.0);
}

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float v = VERTEX.x - part * 4.0;
	float u = VERTEX.y;
	float px = INSTANCE_CUSTOM.y;
	float wide = INSTANCE_CUSTOM.z;
	float s = INSTANCE_CUSTOM.w;
	float s2 = COLOR.b;
	float age = -(due.y + INSTANCE_CUSTOM.x);
	float ang = COLOR.g * 6.28318;
	vec2 aim = vec2(cos(ang), sin(ang));
	bool stalk = COLOR.r > 0.75;
	bool stroke = COLOR.r < 0.25;
	vec2 pos = vec2(0.0);
	bool show = false;
	float gone = clamp((age - 0.42) / 0.3, 0.0, 1.0);
	float grown = clamp((STAND - s * 0.16 + age) / 0.2, 0.0, 1.0);  // age < 0 = 남은 초
	grown = 1.0 - pow(1.0 - grown, 3.0);
	if (INSTANCE_CUSTOM.x > 0.05) grown = min(grown, clamp((born - due.y - 0.03) / 0.08, 0.0, 1.0));
	float yy = u;
	if (part < 0.5) {  // 낫 자국: 줄을 따라 훑는 붓
		float head = clamp((age * sweep + wide) / (2.0 * wide), 0.0, 1.0);
		show = stroke && !air && head > 0.0 && gone < 1.0;
		float along = u * head;
		vec2 n = vec2(-aim.y, aim.x);
		float m = 2.0 * along - 1.0;
		float bow = ((1.0 - m * m) * 88.0 - 58.0) * (s2 > 0.5 ? -1.0 : 1.0);  // 낫은 휘어 돈다
		float w = px * 0.5 * pow(sin(3.14159 * pow(clamp(0.01 + along * 0.98, 0.0, 1.0), 1.25)), 0.8) * mix(0.35, 1.0, smoothstep(0.0, 0.16, (head - along) * 1.0));
		pos = aim * wide * (2.0 * along - 1.0) + n * (bow + v * w * (1.0 - 0.45 * gone));
		yy = along;
	} else if (part < 1.5) {  // 밑동
		show = stalk && !air && grown > 0.0 && gone < 1.0;
		pos = vec2(v * wide, -u * px * CUT * grown);
		yy = u * px * CUT;
		if (u > 0.5) pos.y += v * wide * 0.8 * (aim.x >= 0.0 ? 1.0 : -1.0);
	} else if (part < 2.5) {  // 윗동
		show = stalk && !air && grown > 0.0 && gone < 1.0;
		yy = mix(px * CUT, px, u);
		vec2 p = vec2(v * wide * (1.0 - 0.45 * yy / px), yy * grown);
		if (u < 0.05) p.y -= v * wide * 0.8 * (aim.x >= 0.0 ? 1.0 : -1.0);
		pos = age > 0.0 ? top_at(p, px, aim, age, s) : vec2(p.x + sin(-age * 9.0 + s * 6.28) * 3.0 * u, -p.y);
	} else if (part < 8.5) {  // 달린 잎: 우듬지에서 비스듬히 처진다
		show = stalk && !air && grown > 0.35 && gone < 1.0;
		float i = part - 3.0;
		float r = fract(s * 13.7 + i * 0.39);
		float side = mod(i, 2.0) < 0.5 ? 1.0 : -1.0;
		float turn = side * (0.55 + 0.9 * r) * (1.0 - i * 0.07);
		vec2 l = vec2(sin(turn), cos(turn));
		float len = clamp(px * 0.3, 28.0, 78.0) * (0.75 + 0.5 * r) * grown;
		vec2 p = vec2(0.0, px * grown * mix(0.5, 0.99, i / 5.0)) + l * u * len;
		p.y -= u * u * len * 0.75;
		p += vec2(-l.y, l.x) * v * len * 0.18 * sin(3.14159 * pow(clamp(u, 0.0, 1.0), 0.7));
		pos = age > 0.0 ? top_at(p, px, aim, age, s) : vec2(p.x + sin(-age * 9.0 + s * 6.28) * 3.0, -p.y);
	} else {  // 날리는 잎: 낫바람에 쓸려 갔다 맴돌며 내려앉는다
		float life = 0.55 + 0.35 * s2;
		gone = clamp(age / life, 0.0, 1.0);
		show = !stalk && !stroke && (COLOR.a > 0.5) == air && age > 0.0 && gone < 1.0;
		float go = 1.0 - exp(-age * 6.5);
		vec2 c = aim * wide * go + vec2(0.0, -(24.0 + 30.0 * s) * sin(3.14159 * min(gone * 1.1, 1.0)) + 16.0 * gone);
		c += vec2(-aim.y, aim.x) * sin(age * 11.0 + s * 6.28) * 13.0 * go;
		float a = ang + (s2 - 0.5) * 1.4 + sin(age * 9.0 + s2 * 6.28) * 1.3 * go;
		vec2 l = vec2(cos(a), sin(a));
		float flip = 0.35 + 0.65 * abs(cos(age * 8.0 + s * 6.28));  // 뒤집히며 돈다
		pos = c + l * (u - 0.5) * px + vec2(-l.y, l.x) * v * px * 0.17 * flip * sin(3.14159 * pow(clamp(u, 0.0, 1.0), 0.7));
	}
	k = vec4(part, s, age, gone);
	h = vec4(px, wide, s2, grown);
	q = vec2(v, yy);
	VERTEX = show ? pos : vec2(0.0);
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

void fragment() {
	float v = q.x;
	float s = k.y;
	float age = k.z;
	float gone = k.w;
	vec3 o = body.rgb;
	float a = 1.0;
	if (k.x < 0.5) {  // 낫 자국: 갈라진 붓털, 심은 희고 바깥은 풀빛, 한쪽만 먹
		float br = hair(vec2(v * 0.5 + s * 7.0, q.y * 1.7 + s * 3.0));
		float fine = hair(vec2(v * 1.3 + s * 5.0, q.y * 3.1 - s));
		float g = br * 0.6 + fine * 0.4;
		float lim = 1.0 - 0.62 * br;
		a = 1.0 - smoothstep(lim - 0.1, lim, abs(v));
		float heat = 1.0 - abs(v + 0.22) * 1.5 + (g - 0.5) * 0.8 - gone * 0.6;
		o = mix(deep.rgb, body.rgb, smoothstep(-0.05, 0.25, heat));
		o = mix(o, core.rgb, smoothstep(0.3, 0.5, heat));
		o = mix(o, hot.rgb, smoothstep(0.58, 0.78, heat));
		o = mix(o, ink.rgb, smoothstep(lim - 0.26, lim - 0.08, v) * 0.9);
		float dry = clamp(age * 1.6 + (1.0 - q.y) * 0.35, 0.0, 1.0) * 0.8 + gone * 0.6;  // 먼저 그은 쪽부터 마른다
		a *= smoothstep(dry - 0.12, dry + 0.06, g + 0.12);
	} else if (k.x < 2.5) {  // 대: 그림의 줄기 결 + 낫빛
		float node = h.y * 6.0;
		vec2 uv = vec2(stem_rect.x + stem_rect.z * clamp(v * 0.5 + 0.5, 0.03, 0.97), stem_rect.y + stem_rect.w * (1.0 - fract((q.y / node + s) * 0.5)));
		float lit = dot(textureLod(stem_tex, uv / vec2(textureSize(stem_tex, 0)), 0.0).rgb, vec3(0.35, 0.5, 0.15));
		o = lit < 0.45 ? mix(deep.rgb, body.rgb, lit / 0.45) : mix(body.rgb, core.rgb, (lit - 0.45) / 0.3);
		o = mix(o, ink.rgb, 0.55 * smoothstep(0.1, 0.9, v));
		o = mix(o, ink.rgb, smoothstep(0.7, 0.95, abs(v)) * 0.85);
		float ring = abs(fract(q.y / node + s + 0.5) - 0.5) * node;
		o = mix(o, ink.rgb, 0.8 * (1.0 - smoothstep(1.2, 2.6, ring)));
		if (age > 0.0) {
			float off = abs(q.y - h.x * CUT);
			o = mix(o, hot.rgb, 1.0 - smoothstep(3.0, 5.0, off));  // 벤 낯
			o = mix(o, vec3(1.0, 1.0, 0.94), (1.0 - smoothstep(0.03, 0.14, age)) * (1.0 - smoothstep(4.0, 11.0, off)));
		}
		a = 1.0 - smoothstep(0.0, 1.0, gone);
	} else {  // 잎: 맥 한 올, 한쪽이 밝다
		o = mix(mix(deep.rgb, body.rgb, 0.7), mix(body.rgb, core.rgb, 0.8), step(0.0, v) * 0.6 + h.z * 0.4);
		o = mix(o, ink.rgb, smoothstep(0.6, 0.85, abs(v)) * 0.8);
		o = mix(o, hot.rgb, (1.0 - smoothstep(0.03, 0.12, abs(v))) * 0.5);
		a = 1.0 - (k.x > 8.5 ? smoothstep(0.72, 1.0, gone) : gone);
	}
	COLOR = vec4(o, a);
}
