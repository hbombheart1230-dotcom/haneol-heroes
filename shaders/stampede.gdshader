shader_type canvas_item;
// 말발굽이 디딘 자리의 흙 (Stampede, 33 갈로한 필살): 그 말이 지나는 순간 땅이 패고, 흙덩이가 튀고, 먼지가 뒤로 끌리다 위로 말려 삭는다. 그림 파일 없음.
// 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 팬 자리 · 1 큰 먼지 · 2 곁 먼지 · 3~5 흙덩이), y = 길이 0..1.
// INSTANCE_CUSTOM = (늦음 초 (칠 때 기준, 음수 = 먼저), 먼지 길이 px, 말 크기, 씨) · COLOR = (1 또는 제 가는 쪽 각/한 바퀴, 씨 둘, 1).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(0.98, 0.9, 0.72, 1.0);
uniform vec4 core : source_color = vec4(0.86, 0.72, 0.5, 1.0);
uniform vec4 body : source_color = vec4(0.66, 0.5, 0.31, 1.0);
uniform vec4 deep : source_color = vec4(0.4, 0.28, 0.16, 1.0);
uniform vec4 ink : source_color = vec4(0.13, 0.08, 0.045, 1.0);
uniform bool air = false;
uniform vec2 due = vec2(-99.0);
uniform vec2 stay = vec2(0.3, 0.45);
uniform float fade = 0.4;
uniform vec2 way = vec2(1.0, 0.0);
uniform bool rider = false;  // 말 몸을 그릴 때: 걸음 그림 그대로, 적 몸(enemy_rim)과 같은 대비·채도만
uniform bool groove = false;  // 끌린 땅의 띠 (SoilWake): COLOR = (삭은 몫, 빛 받는 몫, 0 고랑 · 1 먼지, 양 끝 흐림 몫), UV = (길이 px, 가로: 고랑 -1..1 · 먼지 안 0..밖 1)
uniform float contrast = 1.0;
uniform float sat = 1.0;

varying flat vec4 k;  // 부분, 씨, 디딘 뒤 초, 삭은 몫
varying vec2 q;
varying flat float lit_side;  // 가는 쪽의 가로 (바깥 마루가 밝게)

vec2 bez(vec2 a, vec2 b, vec2 c, float t) {
	return 3.0 * (1.0 - t) * (1.0 - t) * t * a + 3.0 * (1.0 - t) * t * t * b + t * t * t * c;
}

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float v = VERTEX.x - part * 4.0;
	float u = VERTEX.y;
	float px = INSTANCE_CUSTOM.y;
	float s = INSTANCE_CUSTOM.w;
	float age = -(due.y + INSTANCE_CUSTOM.x);
	vec2 go = COLOR.r > 0.995 ? way : vec2(cos(COLOR.r * TAU), sin(COLOR.r * TAU));
	vec2 back = -go;
	if (COLOR.r <= 0.995) back.y *= 0.55;  // 누운 땅
	vec2 up = vec2(0.0, -1.0);
	vec2 pos = vec2(0.0);
	bool show = age > 0.0;
	float gone = 0.0;
	if (part < 0.5) {  // 팬 자리: 짧고 거친 긁힘
		float life = 0.75 + 0.3 * s;
		gone = clamp((age - life * 0.55) / (life * 0.45), 0.0, 1.0);
		show = show && !air && gone < 1.0;
		vec2 g = normalize(go + vec2(0.0, (s - 0.5) * 0.5));
		vec2 n = vec2(-g.y, g.x);
		float len = (46.0 + 26.0 * COLOR.g) * INSTANCE_CUSTOM.z * min(age / 0.05, 1.0);
		pos = -g * len * (u - 0.2) + n * v * 13.0 * INSTANCE_CUSTOM.z * vec2(1.0, 0.7);
	} else if (part < 2.5) {  // 먼지: 뒤로 끌리다 위로 말린다
		bool side = part > 1.5;
		float t0 = side ? 0.05 : 0.0;
		float a = age - t0;
		float life = (side ? 0.52 : 0.62) + 0.16 * COLOR.b;
		gone = clamp((a - life * 0.35) / (life * 0.65), 0.0, 1.0);
		show = age > t0 && !air && gone < 1.0;
		float grow = 1.0 - exp(-max(a, 0.0) * 13.0);
		float len = px * (side ? 0.62 : 1.0);
		float curl = (side ? 0.6 : 1.0) * (0.75 + 0.5 * COLOR.g);
		if (side) len = px * 1.2;
		vec2 b1 = back * 0.62 + up * 0.04;
		vec2 b2 = back * (1.15 - 0.1 * curl) + up * (0.42 + 0.2 * curl);
		vec2 b3 = back * (0.85 - 0.42 * curl) + up * (0.62 + 0.16 * curl);
		if (side) {  // 땅에 깔려 뒤로 흐르는 먼지
			b1 = back * 0.5;
			b2 = back * 1.1 + up * 0.05;
			b3 = back * 1.45 + up * (0.12 + 0.14 * curl);
		}
		float uu = u * mix(0.35, 1.0, grow);
		vec2 c0 = bez(b1, b2, b3, uu);
		vec2 c1 = bez(b1, b2, b3, uu + 0.02);
		vec2 tang = normalize(c1 - c0 + vec2(0.0001, 0.0));
		vec2 n = vec2(-tang.y, tang.x);
		float w = len * (side ? 0.15 : 0.25) * pow(sin(3.14159 * clamp(0.06 + u * 0.88, 0.0, 1.0)), 0.7) * mix(0.45, 1.0, grow) * (1.0 + 0.35 * gone) * (COLOR.r > 0.995 ? 1.0 : 1.4);
		w *= 1.0 + 0.16 * sin(u * 15.0 + s * 40.0 - a * 7.0);  // 몽실거리는 마루
		pos = c0 * len * mix(0.55, 1.0, grow) + n * v * w + (back * 26.0 + up * 14.0) * gone;
	} else {  // 흙덩이
		float i = part - 3.0;
		float r = fract(s * 17.3 + i * 0.37 + COLOR.g * 5.1);
		float r2 = fract(s * 31.7 + i * 0.61 + COLOR.b * 3.3);
		float life = 0.36 + 0.16 * r;
		show = show && age < life && (r2 > 0.62) == air;
		gone = clamp(age / life, 0.0, 1.0);
		float h = px * (0.35 + 0.4 * r);
		vec2 p = back * (24.0 + 80.0 * r2) * gone + up * h * 4.0 * gone * (1.0 - gone) + vec2(0.0, (r2 - 0.5) * 24.0 * gone);
		float ang = r * 6.28 + age * (r2 > 0.5 ? 13.0 : -13.0);
		float big = (5.0 + 7.0 * r2) * INSTANCE_CUSTOM.z * (1.0 - 0.4 * gone);
		vec2 e = vec2(v, u * 2.0 - 1.0) * big * vec2(1.0, 0.8);
		pos = p + vec2(e.x * cos(ang) - e.y * sin(ang), e.x * sin(ang) + e.y * cos(ang));
	}
	k = vec4(part, s, age, gone);
	lit_side = go.x;
	q = groove ? vec2(UV.y, UV.x) : vec2(v, u);
	if (!rider && !groove) {
		VERTEX = show ? pos : vec2(0.0);
	}
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

// 고운 구름결 (대비를 덜 세운다: 부스러기로 안 보이게)
float soft(vec2 p) {
	return smoothstep(0.26, 0.74, texture(noise_tex, p).r);
}

void fragment() {
	float u = q.y;
	float v = q.x;
	float s = k.y;
	float gone = k.w;
	vec3 o = body.rgb;
	float a;
	if (rider) {
		a = COLOR.a;
		o = (COLOR.rgb - 0.5) * contrast + 0.5;
		o = max(mix(vec3(dot(o, vec3(0.299, 0.587, 0.114))), o, sat), vec3(0.0));
	} else if (groove && COLOR.b > 0.5) {  // 양옆으로 밀려 나가는 먼지: 이어진 구름결 하나, 빛 쪽 마루가 밝다
		vec2 p = vec2(u * 0.0024, v * 0.29 - COLOR.r * 0.16);
		float h = soft(p) * 0.72 + soft(p * 2.1 + 0.37) * 0.28;
		vec2 to = vec2(-0.012, (COLOR.g - 0.5) * 0.05);
		float h2 = soft(p + to) * 0.72 + soft((p + to) * 2.1 + 0.37) * 0.28;
		float sweep = hair(vec2(u * 0.011, v * 0.12 + 0.3)) - 0.5;  // 밀려 나간 쪽으로 난 붓결
		float lit = 0.5 + (h - h2) * 1.1 + (h - 0.5) * 0.3 + sweep * 0.28 + (v - 0.4) * (COLOR.g - 0.25) * 0.9;
		float lim = 0.55 + 0.45 * soft(vec2(u * 0.0031 + 0.2, 0.6));
		a = (1.0 - smoothstep(lim - 0.34, lim, v + sweep * 0.12));
		float dry = COLOR.r * 1.35;
		a *= smoothstep(dry - 0.25, dry + 0.06, h * 0.75 + 0.25) * 0.62;
		o = mix(deep.rgb, body.rgb, smoothstep(0.1, 0.42, lit));
		o = mix(ink.rgb, o, 0.66 + 0.34 * smoothstep(0.0, 0.3, lit));
		o = mix(o, core.rgb, smoothstep(0.48, 0.72, lit));
		o = mix(o, hot.rgb, smoothstep(0.8, 1.05, lit) * 0.8);
	} else if (groove) {  // 버티는 두 발이 끌린 자국: 발마다 따로 흔들리고, 깊게 파였다 끊겼다 한다. 테 없이 안쪽만 어둡다
		float foot = v > 0.0 ? 0.5 : 0.0;
		float slow = soft(vec2(u * 0.0023 + foot + 0.13, 0.31 + foot * 0.7));
		float dig = soft(vec2(u * 0.0046 + foot * 0.9 + 0.4, 0.77 - foot * 0.6));  // 깊이
		float clod = hair(vec2(u * 0.0085, v * 0.17 + foot));
		float off = abs(abs(v) - 0.44 - (slow - 0.5) * 0.4);
		float half_w = mix(0.08, 0.31, dig) * (0.75 + 0.5 * clod);
		float pit = 1.0 - smoothstep(half_w * 0.25, half_w, off);
		o = mix(body.rgb, deep.rgb, smoothstep(0.05, 0.45, pit));
		o = mix(o, ink.rgb, smoothstep(0.45, 1.0, pit) * mix(0.35, 0.9, dig));
		a = pit * smoothstep(0.2, 0.55, dig + (clod - 0.5) * 0.3) * mix(0.5, 0.95, dig);
		a *= smoothstep(0.0, 90.0, u - foot * 44.0) * COLOR.a;  // 두 발이 따로, 얕게 시작한다
		a *= 1.0 - smoothstep(0.0, 1.0, COLOR.r * 1.3 - 0.3 * dig);
	} else if (k.x < 0.5) {
		float g = hair(vec2(v * 0.35 + s * 5.0, u * 0.14 + s * 3.0));
		float lim = (1.0 - 0.5 * g) * sqrt(clamp(sin(3.14159 * u), 0.0, 1.0));
		a = (1.0 - smoothstep(lim - 0.2, lim, abs(v))) * (1.0 - gone) * 0.85;
		o = mix(ink.rgb, deep.rgb, 0.25 + 0.6 * g);
		o = mix(o, core.rgb, smoothstep(0.35, 0.6, v) * 0.75);  // 밀려 올라온 흙 테
	} else if (k.x < 2.5) {
		float big = texture(noise_tex, vec2(v * 0.16 + s * 7.0, u * 0.30 + s * 3.0 - k.z * 0.22)).r;
		float fine = hair(vec2(v * 0.55 + s * 3.0, u * 0.50 + s * 5.0 - k.z * 0.3));
		float puff = clamp((big - 0.36) / 0.28, 0.0, 1.0);
		float lim = 1.0 - 0.42 * puff;
		a = 1.0 - smoothstep(lim - 0.16, lim, abs(v));
		float lit = 0.5 - 0.5 * v * -sign(lit_side + 0.001) + (puff - 0.5) * 0.7 + (fine - 0.5) * 0.25 - (k.x > 1.5 ? 0.22 : 0.0);  // 바깥 마루가 밝다
		o = mix(deep.rgb, body.rgb, smoothstep(0.18, 0.5, lit));
		o = mix(ink.rgb, o, 0.55 + 0.45 * smoothstep(0.0, 0.32, lit));  // 짙은 밑면: 누런 벌판에서도 먼지가 선다
		o = mix(o, core.rgb, smoothstep(0.5, 0.68, lit));
		o = mix(o, hot.rgb, smoothstep(0.78, 0.98, lit) * 0.8);
		o = mix(o, ink.rgb, smoothstep(lim - 0.26, lim - 0.06, abs(v)) * mix(0.85, 0.12, smoothstep(0.3, 0.6, lit)));
		float dry = gone * 1.25 + 0.25 * u * gone + 0.35 * smoothstep(0.75, 1.0, u);
		a *= smoothstep(dry - 0.2, dry, puff * 0.55 + fine * 0.35 + 0.2);
		a *= 0.94 * smoothstep(0.0, 0.1, u);
	} else {
		vec2 f = vec2(v, u * 2.0 - 1.0);
		float ang = atan(f.y, f.x);
		float lim = 0.68 + 0.2 * sin(ang * 3.0 + s * 20.0) + 0.1 * sin(ang * 5.0 + s * 50.0);
		a = 1.0 - smoothstep(lim - 0.12, lim, length(f));
		o = mix(deep.rgb, core.rgb, smoothstep(-0.1, 0.35, -f.y - f.x * 0.4));
		o = mix(o, ink.rgb, smoothstep(lim - 0.3, lim - 0.12, length(f)) * 0.7);
		a *= 1.0 - smoothstep(0.8, 1.0, gone);
	}
	COLOR = vec4(o, a);
}
