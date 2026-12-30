shader_type canvas_item;
// 바닥 장판 (PatchFloor, 27): 같은 재질의 장판을 한 층에서 함께 그린다 (그리기 한 번). 꼭짓점 = 전장 자리(px), UV.x = 몇 번째 장판의 네모인가.
// 바닥에 스민 물감이다: 가장자리로 갈수록 옅고, 끝(= 판정 끝, 들쭉날쭉은 안쪽 10% 안)은 굵기가 바뀌고 군데군데 끊긴 젖은 붓선 하나, 그 안쪽에 물감이 몰린 옅은 띠.
// 겹친 장판은 한 덩어리로 이어진다: 자리마다 가장 깊이 들어온 장판 하나만 칠한다 (안쪽 선도 두 번 칠함도 없다). 무늬는 모두 전장 자리를 따라 이어진다.
// 재질: 고인 결 · 흐르는 빛 붓결 · 방울 · 물결 · 개구리밥 · 갈라진 금(얼음·잉걸) · 알갱이(눈·모래) · 얼룩 그늘(잎). 값이 0이면 셈하지 않는다.
uniform vec4 spot[16];  // 자리 xy · 반지름 · 씨
uniform vec4 life[16];  // 퍼짐 0~1 · 마름 0~1
uniform int count = 0;
uniform int lod = 0;  // 재는 용도: 1 붓결 끔 · 2 + 거품·풀 끔 · 3 + 잔 잡음 끔
uniform vec4 deep_col : source_color = vec4(0.12, 0.2, 0.08, 1.0);
uniform vec4 body_col : source_color = vec4(0.3, 0.45, 0.18, 1.0);
uniform vec4 light_col : source_color = vec4(0.6, 0.72, 0.35, 1.0);
uniform vec4 shine_col : source_color = vec4(0.97, 1.0, 0.86, 1.0);
uniform vec4 ink_col : source_color = vec4(0.07, 0.09, 0.05, 1.0);
uniform vec4 crack_col : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float cover = 0.65;
uniform float ragged = 0.08;
uniform float bleed = 34.0;
uniform float line = 0.6;
uniform float tide = 0.35;
uniform float grain_px = 120.0;
uniform float stretch = 1.0;
uniform float flow = 0.12;
uniform float grain = 0.6;
uniform float gloss = 0.9;
uniform float sky = 0.0;
uniform float sticky = 0.0;
uniform float bubbles = 0.0;
uniform float bubble_px = 13.0;
uniform float foam = 0.0;
uniform float ripples = 0.0;
uniform float weeds = 0.0;
uniform float cracks = 0.0;
uniform float crack_px = 60.0;
uniform float glow = 0.0;
uniform float specks = 0.0;
uniform float dapple = 0.0;
uniform float shatter = 0.0;  // 깨진 얼음판: 둘레가 모난 조각으로 끊기고, 겹친 판은 한 장으로 잇는다 (33)
uniform float hollow = 0.0;  // 가운데가 비침: 테두리 조각만 남고 안쪽은 살얼음
uniform float fray = 0.0;  // 붓으로 번진 가장자리 (39): 물감 몸이 반지름의 이 몫까지 결 따라 들쭉날쭉 물러나고, 판정 끝까지는 옅은 번짐만
uniform float t = 0.0;
uniform vec2 foot = vec2(1e6);
uniform float step_age = 9.0;

varying vec2 pos;  // UV는 반정밀이라 먼 자리에서 계단진다 → 꼭짓점 자리 그대로
varying flat int mine;

void vertex() {
	pos = VERTEX;
	mine = int(UV.x + 0.5);
}

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 장판 i의 가장자리에서 안쪽으로 px (음수 = 바깥).
float inside(int i, vec2 world) {
	vec2 p = world - spot[i].xy;
	float r = length(p);
	float radius = spot[i].z;
	if (r > radius + 2.0) {
		return -99.0;
	}
	vec2 c = p / max(r, 0.01);
	float s = spot[i].w;
	float lobes = vn(c * 1.6 + s * 37.0 + 17.0) * 0.6 + vn(c * 4.4 + s * 23.0) * 0.4;
	float g = 1.0 - pow(1.0 - life[i].x, 3.0);
	float finger = vn(c * 3.6 + s * 11.0);
	if (shatter > 0.0) {  // 고르지 않은 모서리를 곧은 변으로 잇는다 (둥근 혹이 아니라)
		float turn = (atan(p.y, p.x) / 6.28318 + 0.5) * 13.0 + s * 13.0;
		float k = floor(turn);
		float x = (turn - k) * 0.48332;
		float r0 = 1.0 - 0.6 * ragged * hash1(vec2(mod(k, 13.0), s * 91.0));
		float r1 = 1.0 - 0.6 * ragged * hash1(vec2(mod(k + 1.0, 13.0), s * 91.0));
		float nick = turn * 2.6 + 0.8 * vn(vec2(turn * 0.9, s * 53.0));  // 잔 이빨: 한쪽은 가파르고 한쪽은 길게
		float bite = fract(nick) * hash1(vec2(floor(nick), s * 71.0));
		lobes = 0.25 + (1.0 - r0 * r1 * 0.46472 / max(r0 * sin(x) + r1 * sin(0.48332 - x), 0.01) + 0.6 * ragged * bite) / max(1.9 * ragged, 0.001);
	}
	float size = radius * (1.0 - clamp((lobes - 0.25) * 1.9, 0.0, 1.0) * ragged) * mix(0.3 + 0.7 * finger, 1.0, g);
	size -= radius * life[i].y * (0.75 + 0.75 * vn(world / 55.0));  // 마를 때: 가장자리가 고르지 않게 물러나 다 사라진다
	return size - r;
}

void fragment() {
	vec2 p = pos;
	float own = inside(mine, p);
	if (own < -1.5) {
		discard;
	}
	float e = own;
	float shared_in = -99.0;  // 이웃 장판 안으로 들어온 깊이 (붓 끝이 이은 자리에 안 생기게)
	for (int i = 0; i < count; i++) {
		if (i == mine) {
			continue;
		}
		float o = inside(i, p);
		if (o > own || (o == own && i < mine)) {
			discard;  // 더 깊이 들어온 장판이 칠한다
		}
		shared_in = max(shared_in, o);
		float h = max(16.0 - abs(own - o), 0.0) / 16.0;  // 만나는 목은 부드럽게 이어진다
		e = max(e, own + h * h * 4.0);
		e = max(e, own + max(o, 0.0) * step(0.001, shatter));  // 한 장: 이은 자리에 테가 안 남는다
	}
	vec2 q = p * vec2(1.0, 1.0) / grain_px;
	vec2 warp = vec2(vn(q * 2.4 + vec2(t * flow, 3.0)), vn(q * 2.4 + vec2(7.0, -t * flow))) - 0.5;
	float g1 = vn(q * vec2(3.2 / stretch, 4.6) + warp * 2.6 + vec2(t * flow * 0.5, 0.0));
	float g2 = lod >= 3 ? 0.5 : vn(q * vec2(13.0 / stretch, 15.0) - warp * 3.0) * 0.65 + vn(q * vec2(31.0 / stretch, 33.0)) * 0.35;
	float pool = clamp(0.5 + ((g1 * 0.7 + g2 * 0.3) - 0.5) * 2.0 * grain, 0.0, 1.0);  // 물감이 고인 데
	vec3 c = mix(light_col.rgb, body_col.rgb, smoothstep(0.05, 0.5, pool));
	c = mix(c, deep_col.rgb, smoothstep(0.5, 1.0, pool));
	float soak = smoothstep(-0.25, 1.0, e / (bleed * (0.55 + 0.9 * g2)));  // 스밈: 폭은 자리마다 다르게
	float a = cover * mix(0.88, 1.1, pool) * mix(0.34, 1.0, soak);
	float bright = 0.0;
	if (sky > 0.0) {  // 하늘빛: 납작하게 누운 넓은 반사
		float s = smoothstep(0.52, 0.78, vn(p * vec2(0.011, 0.034) + vec2(t * 0.06, warp.x * 1.2)));
		c = mix(c, shine_col.rgb * vec3(0.72, 0.9, 1.0), s * sky);
		a = max(a, s * sky * 0.75 * soak);
	}
	if (gloss > 0.0 && e > 8.0 && lod < 1) {  // e<=8이면 아래 곱(smoothstep 8..22)이 0이라 같은 그림  // 빛: 흐르는 짧은 붓결 (자리마다 하나, 장판 하나에 두셋)
		vec2 cell = vec2(118.0, 96.0);
		vec2 base = floor(p / cell);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) - step(fract(p / cell), vec2(0.5));
			vec2 r = hash2(id + 3.0);
			vec2 at = (id + 0.5 + (r - 0.5) * 0.4) * cell;
			at.x += sin(t * flow * 3.0 + r.x * 6.0) * 7.0;
			float tip = -0.18 - 0.22 * r.y;
			vec2 d = mat2(vec2(cos(tip), sin(tip)), vec2(-sin(tip), cos(tip))) * (p - at);
			float s = d.x / (18.0 + 20.0 * r.y);
			if (abs(s) > 1.0) {
				continue;  // 붓결 밖: 아래 곱(step)이 0이라 같은 그림
			}
			float y = d.y + 4.0 * s * s + 2.0 * sin(s * 3.0 + t * 1.3 + r.x * 9.0);
			float w = (1.4 + 2.6 * r.x) * (1.0 - s * s) * (1.0 - 0.45 * s);
			if (abs(y) >= w + 0.8) {
				continue;  // 붓결 굵기 밖: smoothstep이 1이라 곱이 0
			}
			float hair = smoothstep(0.22, 0.6, vn(vec2(d.x * 0.05 - t * 0.5, y * 0.7 + r.y * 40.0)));
			bright += step(abs(s), 1.0) * (1.0 - smoothstep(w - 0.6, w + 0.8, abs(y))) * hair * (0.6 + 0.4 * sin(t * 0.9 + r.x * 20.0));
		}
		bright *= gloss * smoothstep(8.0, 22.0, e);
	}
	if (specks > 0.0) {  // 알갱이: 눈·모래의 반짝이는 낟알
		vec2 id = floor(p / 8.0);
		vec2 r = hash2(id);
		float dot_k = 1.0 - smoothstep(0.7, 1.7, length(p - (id + 0.12 + 0.76 * hash2(id + 71.0)) * 8.0));
		float on = step(1.0 - specks * 0.6, r.x) * dot_k;
		c = mix(c, r.y > 0.45 ? shine_col.rgb : deep_col.rgb, on * 0.8);
		a = max(a, on * 0.7 * soak);
	}
	if (dapple > 0.0) {  // 잎 그늘: 사이로 볕이 든다
		vec2 lp = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p + vec2(sin(t * 0.8) * 4.0, 0.0);
		float hole = smoothstep(0.5, 0.78, vn(lp / vec2(34.0, 15.0)) * 0.6 + vn(lp.yx / vec2(27.0, 13.0) + 9.0) * 0.4);
		a *= 1.0 - dapple * hole;
	}
	if (cracks > 0.0 && e > 2.0) {  // e<=2면 금·열기 둘 다 0  // 갈라진 금: 조각의 경계 (얼음은 흰 금, 잉걸은 속이 달아오른 금)
		vec2 w = p * vec2(1.0, 1.35) / crack_px + warp * 0.8 + (vec2(vn(p / 19.0), vn(p / 19.0 + 40.0)) - 0.5) * 0.22;  // 벌집처럼 고르지 않게
		vec2 base = floor(w);
		float d1 = 9.0;
		float d2 = 9.0;
		float plate = 0.0;
		for (int i = 0; i < 9; i++) {
			vec2 id = base + vec2(float(i % 3), float(i / 3)) - 1.0;
			float d = length(w - id - 0.15 - 0.7 * hash2(id + 11.0));
			if (d < d1) {
				d2 = d1;
				d1 = d;
				plate = hash1(id + 47.0);
			} else {
				d2 = min(d2, d);
			}
		}
		float gap = (d2 - d1) * crack_px;
		if (hollow > 0.0) {
			float deep_in = e / max(spot[mine].z, 1.0);
			float shelf = (1.0 - smoothstep(0.75, 1.0, deep_in / (0.05 + 0.62 * plate * plate))) * mix(0.35, 1.0, smoothstep(0.1, 0.4, plate));  // 조각마다 다른 깊이까지, 몇은 거의 떨어져 나갔다
			c = mix(c, mix(deep_col.rgb, light_col.rgb, plate), 0.45 * shatter);
			a *= mix(1.0 - hollow, 1.0, shelf);
			a *= 1.0 - shatter * shelf * (1.0 - smoothstep(1.5, 4.5, gap)) * step(0.45, plate);  // 떨어져 나간 틈으로 바닥이 보인다
		}
		float keep = smoothstep(0.36, 0.58, vn(p / 44.0 + 5.0));
		float thin = (1.0 - smoothstep(0.8, 2.6 + 1.6 * g2, gap)) * keep * smoothstep(2.0, 12.0, e) * (1.0 - 0.516 * step(0.001, hollow) * smoothstep(0.2, 0.5, e / max(spot[mine].z, 1.0)));
		float heat = glow * (1.0 - smoothstep(0.0, 13.0, gap)) * (0.6 + 0.4 * sin(t * 2.6 + g1 * 9.0)) * smoothstep(4.0, 20.0, e);
		c = mix(c, crack_col.rgb, max(thin * cracks, heat * 0.7));
		c += crack_col.rgb * thin * glow * 0.35;
		a = max(a, max(thin * cracks * 0.9, heat * 0.8));
	}
	if (bubbles > 0.0 && e > 8.0 && lod < 2) {  // e<=8이면 room=0
		float cell = bubble_px * mix(3.6, 2.1, foam);
		vec2 base = floor(p / cell);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) - step(fract(p / cell), vec2(0.5));
			vec2 r = hash2(id + 91.0);
			if (r.x > bubbles) {
				continue;
			}
			vec2 at = (id + 0.5 + (r - 0.5) * 0.5) * cell;
			float k = fract(t * (0.35 + 0.4 * r.y) + r.x * 47.0);
			float size = bubble_px * (0.45 + 0.55 * r.y) * smoothstep(0.0, 0.75, k) * step(k, 0.9);
			float d = length(p - at);
			float room = smoothstep(8.0, 20.0, e);
			float skin = (1.0 - smoothstep(size - 0.5, size + 0.8, d)) * step(1.0, size) * room;
			c = mix(c, light_col.rgb, skin * 0.45);
			c = mix(c, deep_col.rgb, skin * smoothstep(size - 2.6, size - 0.4, d) * smoothstep(-0.6, 0.7, dot(p - at, vec2(0.6, 0.8)) / max(size, 1.0)) * 0.8);
			a = max(a, skin * min(cover + 0.15, 1.0));
			bright += skin * (1.0 - smoothstep(size * 0.12, size * 0.26, length(p - at + size * vec2(0.34, 0.4)))) * 0.9;
			float burst = (k - 0.9) * 10.0;  // 터짐: 짧은 테
			bright += step(0.0, burst) * (1.0 - burst) * exp(-pow((d - bubble_px * (0.6 + 0.6 * burst)) / 1.6, 2.0)) * room * 0.5;
		}
	}
	if (ripples > 0.0 && e > 3.0) {  // e<=3이면 물결 0
		float cell = 130.0;
		vec2 base = floor(p / cell);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) - step(fract(p / cell), vec2(0.5));
			float off = hash1(id + 5.0);
			float beat = floor(t * 0.5 + off);
			float age = fract(t * 0.5 + off);
			vec2 d = (p - (id + 0.3 + 0.4 * hash2(id + beat)) * cell) * vec2(1.0, 1.5);
			float wave = length(d) - age * 46.0;
			float arc = smoothstep(0.32, 0.6, vn(normalize(d + 0.01) * 1.6 + off * 27.0 + beat));  // 끊긴 물결 (둥근 고리가 아니게)
			bright += (exp(-pow(wave / 1.5, 2.0)) + 0.5 * exp(-pow((wave + 8.0) / 1.3, 2.0))) * arc * (1.0 - age) * step(0.4, off) * ripples * 0.55 * smoothstep(3.0, 12.0, e);
		}
	}
	// 밟은 자리: 눌려 옅어지고, 끈적하면 발에서 실이 늘어지고 묽으면 방울이 튄다
	if (step_age < 0.9) {
		vec2 fp = (p - foot) * vec2(1.0, 1.4);
		float fd = length(fp);
		a *= 1.0 - 0.55 * exp(-step_age * 3.2) * (1.0 - smoothstep(10.0, 30.0, fd));
		float out_px = 26.0 + 34.0 * (1.0 - exp(-step_age * 6.0));
		float fa = atan(fp.y, fp.x);
		float drops = 0.0;
		for (int i = 0; i < 6; i++) {
			float k = float(i);
			float da = abs(mod(fa - k * 1.05 - hash1(floor(foot) + k) * 0.8 + 3.14159, 6.28318) - 3.14159) * fd;
			float reach = out_px * (0.7 + 0.5 * hash1(vec2(k, 3.0)));
			drops = max(drops, 1.0 - smoothstep(2.0, 3.6, length(vec2(da, fd - reach)) * mix(1.0, 1.3, step_age)));
			drops = max(drops, sticky * (1.0 - smoothstep(0.8, 2.2, da + 1.6 * step_age)) * step(fd, reach) * step(da, 9.0));
		}
		drops *= smoothstep(0.55, 0.2, step_age) * smoothstep(0.0, 4.0, e);
		c = mix(c, light_col.rgb, drops * 0.8);
		a = max(a, drops * 0.9);
	}
	// 개구리밥: 둥근 잎에 쐐기 하나, 물결에 살짝 떠다닌다
	if (weeds > 0.0 && e > 6.0 && lod < 2) {  // e<=6이면 잎 0
		vec2 drift = vec2(sin(t * 0.7 + p.y * 0.02), cos(t * 0.6 + p.x * 0.02)) * 2.0;
		vec2 w = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * (p + drift) / 19.0;
		vec2 base = floor(w);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) - step(fract(w), vec2(0.5));
			vec2 r = hash2(id + 37.0);
			if (r.x > weeds * smoothstep(0.35, 0.7, vn(id * 0.22 + 9.0)) * 1.6) {  // 끼리끼리 모여 뜬다
				continue;
			}
			vec2 d = (w - id - 0.5 - (hash2(id + 7.0) - 0.5) * 0.9) * 19.0;
			float size = 3.5 + 5.5 * r.y * r.y;
			float rr = length(d);
			float ang = abs(mod(atan(d.y, d.x) - r.x * 40.0 + 3.14159, 6.28318) - 3.14159);
			float leaf = (1.0 - smoothstep(size - 1.0, size, rr)) * smoothstep(0.22, 0.34, ang + step(rr, 1.2)) * smoothstep(6.0, 14.0, e);
			c = mix(c, mix(vec3(0.27, 0.38, 0.17), vec3(0.5, 0.6, 0.29), clamp(0.55 - d.y / size * 0.4 - d.x / size * 0.2, 0.0, 1.0)), leaf);
			a = max(a, leaf * 0.9);
			bright *= 1.0 - leaf;
		}
	}
	bright = clamp(bright, 0.0, 1.0);
	c = mix(c, shine_col.rgb, bright);
	a = max(a, bright * 0.85);
	float end_k = 1.0;
	if (fray > 0.0) {  // 반듯한 동그라미가 아니라 넓은 붓을 옆으로 몇 번 문지른 꼴: 획마다 끝나는 데가 다르고 끝은 마른 털로 갈라진다
		float reach = spot[mine].z;
		float seed = spot[mine].w * 57.0;
		float tilt = (spot[mine].w - 0.5) * 0.7;
		vec2 along = vec2(cos(tilt), sin(tilt));
		vec2 o = p - spot[mine].xy;
		float u = dot(o, along);
		float v = o.y * along.x - o.x * along.y + (vn(vec2(u / 70.0 + seed, 5.0)) - 0.5) * 16.0;  // 획이 살짝 휜다
		float room = sqrt(max(reach * reach - v * v, 0.0)) - abs(u);  // 획을 따라 판정 끝까지 남은 길
		float row = v / (reach * 0.3) + seed;
		float turn = smoothstep(0.35, 0.65, fract(row));
		vec4 ends = vec4(hash1(vec2(floor(row), 3.0)), hash1(vec2(floor(row) + 1.0, 3.0)), hash1(vec2(floor(row), 16.0)), hash1(vec2(floor(row) + 1.0, 16.0)));
		float dab = mix(mix(ends.z, ends.w, turn), mix(ends.x, ends.y, turn), smoothstep(-22.0, 22.0, u));  // 붓 한 번의 너비마다 끝이 다르다
		float hair = vn(vec2(v / 3.6, seed + u / 45.0));
		float back = reach * fray * (0.15 + 1.1 * dab);
		float dry = clamp((room - back) / (reach * 0.42), -1.0, 1.0);  // 0 = 획 끝, 안으로 갈수록 젖음
		float wet = smoothstep(-0.10, 0.16, dry + (hair - 0.62) * 0.75 * (1.0 - smoothstep(0.1, 0.9, dry)));
		wet = max(wet, smoothstep(reach * (fray + 0.12), reach * (fray + 0.3), e));
		wet = max(wet, smoothstep(-6.0, 12.0, shared_in));
		a *= mix(0.5, 1.0, wet);
		c = mix(c, mix(deep_col.rgb, ink_col.rgb, 0.4), line * 0.45 * wet * (1.0 - wet) * 4.0);
		if (tide > 0.5) {
			float damp = smoothstep(0.5, 1.0, tide) * wet * max(1.0 - smoothstep(0.0, 0.5, dry + (hair - 0.5) * 0.3), 1.0 - smoothstep(0.0, reach * 0.2, e + (vn(p * 0.06) - 0.3) * 26.0));
			damp *= smoothstep(0.08, 0.42, vn(vec2(u * 0.012, v * 0.045) + seed));  // 젖은 먹빛은 획 끝에 고이고 군데군데 끊긴다 (tide 0.5 넘는 재질만): 바닥과 색이 같아도 자리가 읽힌다
			c = mix(c, mix(deep_col.rgb, ink_col.rgb, 0.5), damp);
			a = max(a, damp * 0.8);
		}
		end_k = 0.8;  // 판정 끝의 선은 조금만 옅게 (맞는 범위가 읽히게)
	}
	// 물감이 몰린 띠: 끝선 바로 안쪽이 살짝 짙다, 폭이 자리마다 다르다
	float band_w = 7.0 + 15.0 * vn(p * 0.021 + 3.0);
	float band = smoothstep(0.0, 3.0, e) * (1.0 - smoothstep(band_w * 0.35, band_w, e)) * (0.35 + 0.65 * vn(p * 0.034 + 21.0)) * end_k;
	c = mix(c, deep_col.rgb, band * tide);
	a = max(a, min(a + band * tide * 0.45, 0.9));
	// 젖은 끝선: 붓이 눌렸다 들린 굵기, 군데군데 끊긴다 (판정의 끝)
	float press_k = vn(p * 0.026 + 5.0) * 0.7 + vn(p * 0.09) * 0.3;
	float wet = mix(0.7, 5.4, smoothstep(0.3, 0.75, press_k));
	float rim = smoothstep(-1.2, 0.2, e) * (1.0 - smoothstep(wet, wet + 1.8, e)) * smoothstep(0.24, 0.36, press_k) * mix(0.5, 1.0, vn(p * 0.15 + 2.0)) * end_k;
	c = mix(c, mix(deep_col.rgb, ink_col.rgb, 0.5), rim * 0.8);
	a = max(a, rim * line);
	COLOR = vec4(c, clamp(a, 0.0, 1.0) * smoothstep(-1.2, 0.2, e));
}
