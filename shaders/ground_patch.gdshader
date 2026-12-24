shader_type canvas_item;
// 바닥 장판 (PatchFloor, 27): 점액·독진흙·연못·물웅덩이·흙·얼음·연기를 값만 바꿔 그린다. 꼭짓점 = 가운데에서의 px. 네모 하나, 그리기 한 번.
// 모양: 붓이 번진 들쭉날쭉한 가장자리(안쪽으로만 — 끝 = 판정 끝) → 볼록한 턱의 빛 → 안의 결과 흐름 → 방울·거품·파문·개구리밥.
uniform vec4 deep_col : source_color = vec4(0.12, 0.2, 0.08, 1.0);
uniform vec4 body_col : source_color = vec4(0.3, 0.45, 0.18, 1.0);
uniform vec4 light_col : source_color = vec4(0.6, 0.72, 0.35, 1.0);
uniform vec4 shine_col : source_color = vec4(0.97, 1.0, 0.86, 1.0);
uniform vec4 ink_col : source_color = vec4(0.07, 0.09, 0.05, 1.0);
uniform float cover = 0.85;
uniform float ragged = 0.14;
uniform float thick = 26.0;
uniform float grain_px = 120.0;
uniform float flow = 0.12;
uniform float grain = 0.5;
uniform float gloss = 0.9;
uniform float sharp = 26.0;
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
	float ang = atan(p.y, p.x);
	vec2 rim_dir = vec2(cos(ang), sin(ang));
	// 마른 붓털: 가장자리 몇 px가 가는 결로 갈라져 번진다 (안쪽으로만)
	float hair = vn(rim_dir * 15.0 + seed * 50.0) * 0.55 + vn(rim_dir * 41.0 + length(p) * 0.05) * 0.45;
	float feather = 13.0 * smoothstep(0.52, 0.85, vn(rim_dir * 2.6 + seed * 70.0));  // 둘레의 몇 군데만 붓털이 갈라진다 (톱니처럼 고르지 않게)
	float cut_e = e - smoothstep(0.25, 0.75, hair) * feather;
	if (cut_e < -1.5) {
		discard;
	}
	vec2 q = p / grain_px + seed * 13.0;
	vec2 warp = vec2(n(q * 0.6 + vec2(t * flow * 0.3, 0.0)), n(q * 0.6 + vec2(0.37, -t * flow * 0.25))) - 0.5;
	float g1 = n(q * vec2(0.8, 1.25) + warp * 0.55 + vec2(t * flow * 0.12, 0.0));
	float g2 = fine(q * 1.7 - warp * 0.4);
	// 높이: 볼록한 턱 + 결
	float lip = smoothstep(0.0, thick, e);
	float h = lip * thick * 0.8 + (g1 * 0.75 + g2 * 0.25) * grain * 26.0;
	// 밟은 자리: 움푹 + 밀려난 테 (끈적한 것은 천천히)
	float fd = length((p - foot) * vec2(1.0, 1.35));
	float press = exp(-step_age * 3.2);
	h -= press * 13.0 * (1.0 - smoothstep(6.0, 26.0, fd));
	h += press * 9.0 * exp(-pow((fd - 32.0 - step_age * 26.0) / 9.0, 2.0));
	float pop = 0.0;
	float dome = 0.0;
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
			float room = smoothstep(4.0, 14.0, e);
			float k = clamp(1.0 - d / max(size, 0.01), 0.0, 1.0) * room;
			dome = max(dome, k);
			h += sqrt(clamp(1.0 - pow(d / max(size, 0.01), 2.0), 0.0, 1.0)) * size * 0.9 * room * step(d, size);
			float burst = (life - 0.9) * 10.0;  // 터짐: 짧은 테
			pop = max(pop, step(0.0, burst) * (1.0 - burst) * exp(-pow((d - bubble_px * (0.6 + 0.6 * burst)) / 1.8, 2.0)) * room);
		}
	}
	float wave = 0.0;
	if (ripples > 0.0) {
		for (int i = 0; i < 4; i++) {
			float k = float(i);
			float beat = floor(t * 0.55 + k * 0.29);
			vec2 at = (hash2(vec2(beat, k * 3.7 + floor(seed * 50.0))) - 0.5) * radius * 1.3;
			float age = fract(t * 0.55 + k * 0.29);
			float d = length((p - at) * vec2(1.0, 1.25));
			wave += sin((d - age * 70.0) * 0.42) * exp(-pow((d - age * 70.0) / 15.0, 2.0)) * (1.0 - age);
		}
		h += wave * ripples * 5.5;
	}
	vec2 grad = vec2(dFdx(h), dFdy(h)) / max(length(vec2(dFdx(p.x), dFdy(p.y))) * 0.7071, 0.001);
	vec3 nrm = normalize(vec3(-grad * 0.55, 1.0));
	vec3 sun = normalize(vec3(-0.5, -0.62, 0.6));
	float lit = dot(nrm, sun);
	float spec = pow(max(dot(reflect(-sun, nrm), vec3(0.0, 0.0, 1.0)), 0.0), sharp) * gloss;

	float tone = clamp(0.5 + (g1 - 0.5) * 1.5 * grain + (lit - 0.6) * 0.65, 0.0, 1.0);
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.1, 0.5, tone));
	c = mix(c, light_col.rgb, smoothstep(0.52, 0.95, tone));
	c = mix(c, light_col.rgb, dome * 0.35 + pop * 0.8);
	float a = cover * mix(0.92, 1.0, g1) * smoothstep(-1.0, 1.5, cut_e);
	a = mix(a, min(a * 1.2, 1.0), 1.0 - lip);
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
			float leaf = (1.0 - smoothstep(size - 1.0, size, rr)) * smoothstep(0.22, 0.34, ang + step(rr, 1.2)) * smoothstep(2.0, 8.0, e);
			vec3 lc = mix(vec3(0.24, 0.38, 0.13), vec3(0.56, 0.68, 0.26), clamp(0.55 - d.y / size * 0.4 - d.x / size * 0.2, 0.0, 1.0));
			lc = mix(lc, ink_col.rgb, smoothstep(size - 2.4, size - 0.6, rr) * 0.75);
			c = mix(c, lc, leaf);
			a = max(a, leaf);
			spec *= 1.0 - leaf;
		}
	}
	c = mix(c, shine_col.rgb, clamp(spec, 0.0, 1.0));
	// 붓이 멎은 가장자리: 한쪽만 짙고 군데군데 끊긴 먹 (고리가 아니다)
	float side = 0.5 + 0.5 * dot(normalize(p + 0.001), vec2(0.55, 0.83));
	float broken = smoothstep(0.4, 0.62, n(p / 150.0 + seed * 5.0));
	float edge = (1.0 - smoothstep(1.0, 3.0 + 6.0 * side * broken, e)) * broken * mix(0.25, 0.9, side);
	c = mix(c, ink_col.rgb, edge);
	a = max(a, edge * 0.85 * smoothstep(-1.0, 1.0, cut_e));
	COLOR = vec4(c, a * (1.0 - smoothstep(0.75, 1.0, dry)));
}
