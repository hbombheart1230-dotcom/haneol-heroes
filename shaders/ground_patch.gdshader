shader_type canvas_item;
// 바닥 장판 (PatchFloor, 27): 점액·독진흙·연못·물웅덩이·흙·얼음·연기를 값만 바꿔 그린다. 꼭짓점 = 가운데에서의 px. 네모 하나, 그리기 한 번.
// 바닥에 스민 물감이다: 가장자리로 갈수록 옅어지고 끝은 가는 젖은 선 하나(끝 = 판정 끝, 들쭉날쭉은 안쪽 10% 안). 턱도 그늘도 없다.
// 안: 물감이 고인 결 + 흐르는 빛 붓결 두세 개 + 방울·거품·파문·개구리밥 조금. 밟으면 눌리고 튀거나 늘어붙는다.
uniform vec4 deep_col : source_color = vec4(0.12, 0.2, 0.08, 1.0);
uniform vec4 body_col : source_color = vec4(0.3, 0.45, 0.18, 1.0);
uniform vec4 light_col : source_color = vec4(0.6, 0.72, 0.35, 1.0);
uniform vec4 shine_col : source_color = vec4(0.97, 1.0, 0.86, 1.0);
uniform vec4 ink_col : source_color = vec4(0.07, 0.09, 0.05, 1.0);
uniform float cover = 0.85;
uniform float ragged = 0.14;
uniform float bleed = 34.0;
uniform float line = 0.55;
uniform float grain_px = 120.0;
uniform float flow = 0.12;
uniform float grain = 0.5;
uniform float gloss = 0.9;
uniform float sticky = 0.0;
uniform float bubbles = 0.0;
uniform float bubble_px = 13.0;
uniform float foam = 0.0;
uniform float ripples = 0.0;
uniform float weeds = 0.0;
uniform float radius = 110.0;
uniform float seed = 0.0;
uniform float t = 0.0;
uniform float grow = 1.0;
uniform float dry = 0.0;
uniform vec2 foot = vec2(0.0);
uniform float step_age = 9.0;

varying vec2 pos;  // UV는 반정밀이라 높이의 기울기에 빗금이 생긴다 → 꼭짓점 자리 그대로

void vertex() {
	pos = VERTEX;
}

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// 부드러운 잡음: 그림(8비트)을 읽으면 높이가 계단져 등고선이 보인다 → 셈으로.
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

float n(vec2 p) {
	return vn(p * 4.0 + 17.0);
}

float fine(vec2 p) {
	return vn(p * 8.0 + 5.0) * 0.65 + vn(p * 17.0) * 0.35;
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// 가장자리에서 안쪽으로 px (음수 = 바깥).
float inside(vec2 p) {
	float a = atan(p.y, p.x);
	vec2 c = vec2(cos(a), sin(a));
	float lobes = n(c * 0.38 + seed * 9.0) * 0.72 + n(c * 0.95 + seed * 5.0) * 0.28;  // 굵은 혀 + 잔 털
	float cut = clamp((lobes - 0.3) * 2.2, 0.0, 1.0) * ragged;
	float finger = n(c * 0.9 + seed * 3.0);
	float g = 1.0 - pow(1.0 - grow, 3.0);
	float size = radius * (1.0 - cut) * mix(0.3 + 0.7 * finger * step(0.001, grow), 1.0, g);
	// 마를 때: 가장자리가 고르지 않게 물러난다
	size -= radius * dry * (0.55 + 0.9 * n(p / 210.0 + seed));
	return size - length(p);
}

void fragment() {
	vec2 p = pos;
	float e = inside(p);
	if (e < -1.5) {
		discard;
	}
	vec2 q = p / grain_px + seed * 13.0;
	vec2 warp = vec2(n(q * 0.6 + vec2(t * flow * 0.3, 0.0)), n(q * 0.6 + vec2(0.37, -t * flow * 0.25))) - 0.5;
	float g1 = n(q * vec2(0.8, 1.25) + warp * 0.8 + vec2(t * flow * 0.12, 0.0));
	float g2 = fine(q * 1.7 - warp * 0.4);
	float pool = clamp(0.5 + ((g1 * 0.75 + g2 * 0.25) - 0.5) * 2.0 * grain, 0.0, 1.0);  // 물감이 고인 데
	vec3 c = mix(light_col.rgb, body_col.rgb, smoothstep(0.05, 0.5, pool));
	c = mix(c, deep_col.rgb, smoothstep(0.5, 1.0, pool));
	// 스밈: 가장자리에서 bleed px에 걸쳐 짙어진다, 번진 폭은 자리마다 다르게
	float soak = smoothstep(-0.25, 1.0, e / (bleed * (0.55 + 0.9 * g2)));
	float a = cover * mix(0.88, 1.1, pool) * mix(0.42, 1.0, soak);
	float bright = 0.0;
	// 빛: 흐르는 짧은 붓결 셋
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		vec2 r = hash2(vec2(k * 3.1 + 1.0, floor(seed * 60.0)));
		vec2 at = (vec2(-0.42 + 0.36 * k, -0.42 + 0.4 * r.x) + (r.yx - 0.5) * 0.18) * radius;
		at.x += sin(t * flow * 3.0 + k * 2.1) * 9.0;
		vec2 d = mat2(vec2(0.95, 0.31), vec2(-0.31, 0.95)) * (p - at);
		float len = radius * (0.17 + 0.12 * r.y);
		float s = d.x / len;
		float y = d.y - 7.0 * s * s + 2.5 * sin(s * 3.0 + t * 1.3 + k);
		float w = (2.0 + 2.8 * r.x) * (1.0 - s * s);
		float hair = smoothstep(0.25, 0.6, vn(vec2(d.x * 0.045 - t * 0.5, y * 0.75 + k * 9.0)));
		bright += step(abs(s), 1.0) * (1.0 - smoothstep(w - 0.6, w + 0.8, abs(y))) * hair * (0.65 + 0.35 * sin(t * 0.9 + k * 2.0));
	}
	bright *= gloss * smoothstep(6.0, 20.0, e);
	if (bubbles > 0.0) {
		float cell = bubble_px * mix(3.6, 2.1, foam);
		vec2 base = floor(p / cell);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) - step(fract(p / cell), vec2(0.5));
			vec2 r = hash2(id + floor(seed * 91.0));
			if (r.x > bubbles) {
				continue;
			}
			vec2 at = (id + 0.5 + (r - 0.5) * 0.5) * cell;
			float life = fract(t * (0.35 + 0.4 * r.y) + r.x * 7.0);
			float size = bubble_px * (0.45 + 0.55 * r.y) * smoothstep(0.0, 0.75, life) * step(life, 0.9);
			float d = length(p - at);
			float room = smoothstep(8.0, 20.0, e);
			float skin = (1.0 - smoothstep(size - 0.5, size + 0.8, d)) * step(1.0, size) * room;
			c = mix(c, light_col.rgb, skin * 0.45);
			c = mix(c, deep_col.rgb, skin * smoothstep(size - 2.6, size - 0.4, d) * smoothstep(-0.6, 0.7, dot(p - at, vec2(0.6, 0.8)) / max(size, 1.0)) * 0.8);
			a = max(a, skin * min(cover + 0.15, 1.0));
			bright += skin * (1.0 - smoothstep(size * 0.12, size * 0.26, length(p - at + size * vec2(0.34, 0.4)))) * 0.9;
			float burst = (life - 0.9) * 10.0;  // 터짐: 짧은 테
			bright += step(0.0, burst) * (1.0 - burst) * exp(-pow((d - bubble_px * (0.6 + 0.6 * burst)) / 1.6, 2.0)) * room * 0.5;
		}
	}
	if (ripples > 0.0) {
		for (int i = 0; i < 2; i++) {
			float k = float(i);
			float beat = floor(t * 0.5 + k * 0.5);
			vec2 at = (hash2(vec2(beat, k * 3.7 + floor(seed * 50.0))) - 0.5) * radius * 1.1;
			float age = fract(t * 0.5 + k * 0.5);
			vec2 d = (p - at) * vec2(1.0, 1.5);
			float wave = length(d) - age * 62.0;
			float arc = smoothstep(0.32, 0.6, vn(normalize(d + 0.01) * 1.6 + k * 7.0 + beat));  // 끊긴 물결 (둥근 고리가 아니게)
			bright += (exp(-pow(wave / 1.5, 2.0)) + 0.5 * exp(-pow((wave + 9.0) / 1.3, 2.0))) * arc * (1.0 - age) * ripples * 0.5 * smoothstep(3.0, 12.0, e);
		}
	}
	// 밟은 자리: 눌려 옅어지고, 끈적하면 발에서 실이 늘어지고 묽으면 방울이 튄다
	vec2 fp = (p - foot) * vec2(1.0, 1.4);
	float fd = length(fp);
	float press = exp(-step_age * 3.2);
	a *= 1.0 - 0.55 * press * (1.0 - smoothstep(10.0, 30.0, fd));
	float out_px = 26.0 + 34.0 * (1.0 - exp(-step_age * 6.0));
	float fa = atan(fp.y, fp.x);
	float drops = 0.0;
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		float da = abs(mod(fa - k * 1.05 - hash1(vec2(k, floor(seed * 40.0))) * 0.8 + 3.14159, 6.28318) - 3.14159) * fd;
		float reach = out_px * (0.7 + 0.5 * hash1(vec2(k, 3.0)));
		drops = max(drops, 1.0 - smoothstep(2.0, 3.6, length(vec2(da, fd - reach)) * mix(1.0, 1.3, step_age)));
		drops = max(drops, sticky * (1.0 - smoothstep(0.8, 2.2, da + 1.6 * step_age)) * step(fd, reach) * step(da, 9.0));
	}
	drops *= smoothstep(0.55, 0.2, step_age) * smoothstep(0.0, 4.0, e);
	c = mix(c, light_col.rgb, drops * 0.8);
	a = max(a, drops * 0.9);
	// 개구리밥: 둥근 잎에 쐐기 하나, 물결에 살짝 떠다닌다
	if (weeds > 0.0) {
		vec2 drift = vec2(sin(t * 0.7 + p.y * 0.02), cos(t * 0.6 + p.x * 0.02)) * 2.0;
		vec2 w = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * (p + drift) / 19.0;
		vec2 base = floor(w);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) - step(fract(w), vec2(0.5));
			vec2 r = hash2(id + floor(seed * 37.0));
			if (r.x > weeds * smoothstep(0.35, 0.7, n(id * 0.055 + seed * 9.0)) * 1.6) {  // 끼리끼리 모여 뜬다
				continue;
			}
			vec2 d = (w - id - 0.5 - (hash2(id + 7.0) - 0.5) * 0.9) * 19.0;
			float size = 3.5 + 5.5 * r.y * r.y;
			float rr = length(d);
			float ang = abs(mod(atan(d.y, d.x) - r.x * 40.0 + 3.14159, 6.28318) - 3.14159);
			float leaf = (1.0 - smoothstep(size - 1.0, size, rr)) * smoothstep(0.22, 0.34, ang + step(rr, 1.2)) * smoothstep(6.0, 14.0, e);
			vec3 lc = mix(vec3(0.27, 0.38, 0.17), vec3(0.5, 0.6, 0.29), clamp(0.55 - d.y / size * 0.4 - d.x / size * 0.2, 0.0, 1.0));
			c = mix(c, lc, leaf);
			a = max(a, leaf * 0.9);
			bright *= 1.0 - leaf;
		}
	}
	bright = clamp(bright, 0.0, 1.0);
	c = mix(c, shine_col.rgb, bright);
	a = max(a, bright * 0.85);
	// 젖은 끝선: 가는 선 하나, 굵기만 살짝 숨 쉰다 (판정의 끝)
	float wet = 1.1 + 1.3 * vn(p * 0.035 + seed * 5.0);
	float rim = smoothstep(-1.2, 0.2, e) * (1.0 - smoothstep(wet, wet + 2.2, e)) * mix(0.55, 1.0, vn(p * 0.022 + seed * 9.0));
	c = mix(c, mix(deep_col.rgb, ink_col.rgb, 0.5), rim * 0.8);
	a = max(a, rim * line);
	COLOR = vec4(c, clamp(a, 0.0, 1.0) * smoothstep(-1.2, 0.2, e) * (1.0 - smoothstep(0.75, 1.0, dry)));
}
