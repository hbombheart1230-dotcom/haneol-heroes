shader_type canvas_item;
render_mode blend_premul_alpha;
// 광개토 낙뢰의 번개 (GwStorm, 27): 갈래 그물은 한 번만 만들고, 꽂힘·깜빡임·사라짐은 여기서 나이로만 정한다.
// 한 번에 먹 테(덮음)와 금빛 번짐(더함)을 그린다: 덮는 몫만 알파에, 빛은 색에만.
// 그물: UV.x = 옆 (-1~1) + 4 × 갈래 벌, UV.y = 꼭대기 0 → 땅 1, COLOR.rg = 옆 방향(×2), b = 굵기 몫, a = 잔가지 0 / 줄기 1 / 벽력돌파의 곁벼락 0.1 × 몇째 장 (종류 4의 소수 자리가 같은 것만 그린다) · 완성의 가지 0.45 / 큰 기둥의 곁줄기 0.30 + 0.05 × 차례.
// INSTANCE_CUSTOM: x = 태어난 때, y = 갈래 벌, z = 종류 (0 작은 벼락 · 1 큰 기둥 · 2 땅을 기는 전기 · 3 적 사이 사슬 · 4 길을 달리는 벼락, 이때 씨앗의 정수 몫 / 4 = 굵기 배율, + 32 = 번쩍인 뒤 줄기만 가는 줄로 남음, + 64 = 끝의 쾅), w = 씨앗
// 종류 5 = 길에 밴 벼락의 줄기 (벼락 밴 길): 달려간 획이 pulse초마다 다시 번쩍인다. w = 번쩍이는 수 (마지막은 굵게) + 8 × 굵기 단계 (남은 벼락: 사이의 줄도 또렷하다. 0이면 희미한 불씨).
//   굵기 단계 0 (꽂히는 벼락의 불씨)은 끝에서부터 걷혀 뒤로 모인다.
// 종류 6 = 적과 적을 잇는 줄 (튀는 벼락): w의 정수 몫 1 보통 · 2 마지막, + 4면 몸 위로 지나가는 것 (환한 동안만).
// 종류 7 = 길의 그 획이 뒤에서 앞으로 달려와 적에게 창처럼 박히는 것 (꽂히는 벼락).
// (큰 기둥은 씨앗 대신 곁줄기 수 + 굵기 배율 / 8).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform float core = 0.0;  // 0 = 가 (금빛 몸에 먹 결), 1 = 나 (뜨거운 심)
uniform vec4 gold : source_color = vec4(1.0, 0.93, 0.3, 1.0);
uniform vec4 deep : source_color = vec4(1.0, 0.8, 0.16, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.99, 0.9, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.035, 0.02, 1.0);
uniform vec4 half_px = vec4(9.5, 46.0, 3.6, 5.0);  // 종류마다 줄기 반 굵기
uniform float run_px = 21.0;  // 길을 달리는 벼락 (벽력돌파) 반 굵기
uniform float fall = 0.06;  // 하늘에서 땅까지
uniform vec2 hero = vec2(1e6);  // 영웅 자리: 큰 기둥이 영웅을 덮으면 그 둘레만 옅게
uniform vec2 ebb = vec2(0.05, 0.11);  // 완성의 벼락 (벌 6부터): 번쩍인 뒤 이 사이(초)에 가지까지 통째로 0.7배로 가늘어진다
uniform float gather_time = 0.24;  // 종류 7이 길 끝으로 몰려오는 초
uniform float pulse = 0.35;  // 종류 5가 다시 번쩍이는 사이
uniform float stand = 0.0;  // 0보다 크면 큰 기둥이 이만큼 서 있다 (StandBoltFx): stand_beat초마다 굵게 뛰고 끝에는 grow배로 굵다
uniform float stand_beat = 0.12;
uniform float grow = 1.0;
uniform float heart = 0.0;  // 1 = 벼락 기둥: 칠 때마다 가운데 흰 심이 굵어진다 (기둥 굵기는 그대로)
uniform vec2 part = vec2(-1.0, 9.0);  // 꽂힌 뒤 이 사이(초)에만 그린다 (몸 앞 겹과 뒤 겹이 때를 나눈다)
uniform float last_blow = 0.0;  // 벼락 기둥 (38): 꽂힌 뒤 이 초에 마지막으로 친다. 0.1초 앞서 숨을 죽이듯 가늘어졌다가 치는 순간 가장 굵게, 몸 앞에서 (0 = 없음)
uniform float gather = 0.075;  // 큰 벼락: 맞은 뒤 곁줄기가 기둥으로 끌려드는 초

// 거꾸로 된 끝(a > b)도 되는 smoothstep: 엔진 것은 그때 값을 약속하지 않는다 (폰마다 다를 수 있음).
float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

varying flat vec4 inst;
varying flat float age;
varying float u;
varying float s;
varying float body;
varying float ext;
varying float trunk;
varying vec2 world;

// 길에 밴 벼락의 밝기 (번쩍인 뒤 q초): 0.1초 희게 → 0.1초 금빛으로 식음 → 가는 불씨. 마지막이면 불씨 없이 끝.
float ember_at(float q, bool last) {
	if (q < 0.1) {
		return 1.0;
	}
	float cool = mix(0.75, last ? 0.0 : 0.13, sm(0.1, 0.2, q));
	return last ? cool : cool * (0.8 + 0.2 * sin(q * 70.0));
}

// x = 밝기, y = 마지막 번쩍임인가.
vec2 live_at(float k, float t, float w) {
	if (k > 6.5) {
		float in_foe = t + 0.03 - gather_time;  // 박힌 뒤 지난 초
		return vec2(in_foe < 0.0 ? 0.85 : ember_at(in_foe - 0.12, true), 0.0);  // 박힌 채 0.22초 (37: 0.15초는 눈에 남지 않았다)
	}
	if (k > 5.5) {
		if (w >= 8.0) {  // 튀는 벼락의 줄: 그물이 번쩍일 때까지 남는다
			return vec2(t < 0.1 ? 1.0 : mix(0.7, 0.0, sm(0.38, 0.5, t)), 0.0);
		}
		bool top = w >= 4.0;
		return vec2(t < 0.0 ? 1.0 : ember_at(t - 0.06, true) * (top ? step(t, 0.16) : 1.0), step(2.0, mod(floor(w), 4.0)));  // 마지막 번쩍임은 0.16초 (37)
	}
	float beats = mod(floor(w), 8.0);
	float n = clamp(floor(max(t, 0.0) / pulse), 0.0, beats - 1.0);
	bool last = n > beats - 1.5;
	float now_lit = t < 0.0 ? 1.0 : ember_at(t - n * pulse, last);
	return vec2(w >= 8.0 && !last ? max(now_lit, 0.42) : now_lit, last ? 1.0 : 0.0);
}

// 길을 달리는 벼락이 번쩍인 뒤 다음 타까지 가는 줄로 남은 몫 (0 번쩍임 → 1 가는 줄).
float held(float k, float t) {
	vec2 q = inst.y > 5.5 ? ebb : vec2(0.02, 0.05);
	return k > 3.5 && k < 4.5 && mod(floor(inst.w), 64.0) >= 32.0 ? sm(q.x, q.y, t) : 0.0;
}

// 벽력돌파의 치는 순간 (넓은 벼락 패, 완성의 끝 쾅): 맞는 틀 두셋 동안만 1, 그 뒤 갈래로 마른다 (37: 그 순간이 29보다 약했다).
float burst_at(float k, float t) {
	bool on = k > 3.5 && k < 4.5 && inst.y > 2.5 && (inst.y < 5.5 || inst.w >= 64.0);
	return on ? step(-0.012, t) * (1.0 - sm(0.036, 0.075, t)) : 0.0;
}

float kind_of(float z) {
	return floor(z + 0.5);
}

// 선 기둥이 방금 친 뒤 지난 초: 마지막 타 뒤로는 더 뛰지 않는다.
float since_blow(float t) {
	return last_blow > 0.0 && t >= last_blow ? t - last_blow : mod(t, stand_beat);
}

// 마지막 타의 굵기 배율: 숨 (1 → 0.45) → 치는 순간 1.4 → 1.15로 서 있다가 여느 끝처럼 가늘어진다.
float last_k(float t) {
	if (last_blow <= 0.0 || t < last_blow - 0.1) {
		return 1.0;
	}
	return t < last_blow - 0.015 ? mix(1.0, 0.45, sm(last_blow - 0.1, last_blow - 0.05, t)) : mix(1.4, 1.15, sm(last_blow + 0.05, last_blow + 0.13, t));
}

// 맞은 뒤 밝기: 번쩍 → 꺼질 듯 → 다시 번쩍 → 사라짐.
float light_at(float k, float t) {
	if (stand <= 0.0 && k == 1.0 && t > fract(inst.z)) {  // 벼락 길: 다음 벼락이 떨어질 때 앞의 것은 반으로 식는다
		if (fract(inst.z) > 0.001) {
			return mix(1.0, 0.5, clamp((t - fract(inst.z)) / 0.06, 0.0, 1.0));
		}
	}
	if (stand > 0.0) {
		bool front = last_blow > 0.0 && t >= last_blow - 0.015 && t < last_blow + 0.1;  // 마지막 타의 순간은 다시 몸 앞 겹이 맡는다 (한 번에 한 겹)
		if (part.x < 0.0 ? t >= part.y && !front : t < part.x || front) {
			return 0.0;
		}
		return t < 0.0 ? 1.0 : (0.74 + 0.26 * exp(-since_blow(t) * 16.0)) * clamp(1.0 - (t - stand - 0.07) / 0.07, 0.0, 1.0);  // 먼저 가늘어지고(vertex의 gone) 그 다음 어두워진다
	}
	if (t < 0.0) {
		return 1.0;
	}
	if (k > 3.5 && mod(floor(inst.w), 64.0) >= 32.0) {
		return mix(1.0, inst.y > 5.5 ? 0.75 : 0.42, held(k, t));
	}
	if (k < 0.5) {
		return t < 0.034 ? 1.0 : (t < 0.055 ? 0.22 : max(0.85 * (1.0 - (t - 0.055) / 0.085), 0.0));
	}
	if (k < 1.5 || k > 3.5) {
		float f = t < 0.1 ? 1.0 : (t < 0.13 ? 0.35 : (t < 0.2 ? 1.0 : (t < 0.225 ? 0.3 : 0.8 * (1.0 - (t - 0.225) / 0.2))));
		return max(f, 0.0);
	}
	return max(1.0 - t / 0.2, 0.0);
}

void vertex() {
	inst = INSTANCE_CUSTOM;
	age = mod(now - inst.x + 8.0, 4.0);
	float k = kind_of(inst.z);
	float set = floor((UV.x + 2.0) / 4.0);
	u = UV.x - set * 4.0;
	s = UV.y;
	trunk = COLOR.a;
	bool road = k > 3.5 && k < 4.5;  // 벽력돌파: inst.y = 그물의 벌 + 3 × (0장 0 · 넓은 벼락 패 1 · 완성 2)
	float on = step(abs(set - (road ? mod(inst.y + 0.5, 3.0) - 0.5 : inst.y)), 0.5);
	float lit = light_at(k, age - fall);
	if (k > 1.5 && k < 2.5) {
		lit = 1.0;
	}
	vec2 live = live_at(k, age - (k > 5.5 ? 0.03 : fall), inst.w);
	if (k > 4.5) {
		lit = live.x;
	}
	float base = k < 1.5 ? half_px.y : (k < 2.5 ? half_px.z : (k > 3.5 ? run_px * max(mod(floor(inst.w), 32.0), 1.0) * (inst.y > 2.5 ? 0.0625 : 0.25) : half_px.w));
	if (k > 3.5 && k < 4.5 && inst.w >= 64.0) {  // 거듭 친 끝의 쾅: 0.1초만 굵게 (한 뼘)
		base *= mix(1.1, 1.0, sm(0.09, 0.15, age - fall));
	}
	bool fork = road && fract(inst.z) > 0.05;  // 넓은 벼락 패의 곁벼락 하나 (GwStroke.fork)
	if (fork) {
		on *= step(abs(trunk - fract(inst.z)), 0.04);
	} else if (road && trunk > 0.05 && trunk < 0.75) {  // 완성은 굵은 가지 넷 (0.45), 그 밖에는 줄기의 벌만
		on *= inst.y > 5.5 ? step(0.43, trunk) : 0.0;
	}
	float thin = held(k, age - fall);
	base = inst.y > 5.5 && k > 3.5 && k < 4.5 ? base * mix(1.0, 0.7, thin) : mix(base, min(base, run_px * 0.25), thin);
	on *= trunk > 0.5 || inst.y > 5.5 ? 1.0 : step(thin, 0.99);  // 가지는 걷히고 가운데 줄기만 (완성은 통째로 조금 가늘어질 뿐이라 폭이 비지 않는다)
	if (k < 0.5) {
		base = half_px.x * (inst.w >= 1.0 ? inst.w : 0.42);  // 씨앗 1 이상 = 뚜렷한 줄기 (굵기 배율), 아래 = 가는 줄기
	}
	if (k > 4.5) {
		float come = clamp(age / gather_time, 0.0, 1.0);
		base = k > 6.5 ? run_px * (come < 1.0 ? mix(0.7, 1.6, come) : mix(3.8, 3.0, sm(0.03, 0.12, age - gather_time))) : run_px * (k > 5.5 ? 0.5 * mix(1.0, 1.25, live.y) * (inst.w >= 8.0 && age < 0.1 ? 1.4 : 1.0) : (inst.w >= 8.0 ? floor(inst.w / 8.0) * 0.25 : 0.8 * mix(1.0, 1.7, live.y)));
	}
	float strand = trunk > 0.25 && trunk < 0.75 && k > 0.5 && k < 1.5 ? floor((trunk - 0.3) / 0.05 + 0.5) : -1.0;
	float pull = 0.0;
	if (k > 0.5 && k < 1.5) {
		base *= fract(inst.w) * 8.0 * (stand > 0.0 ? mix(1.0, grow, clamp((age - fall) / stand, 0.0, 1.0)) * last_k(age - fall) : 1.0);
		if (strand >= 0.0) {
			pull = sm(0.0, gather, age - fall);
			on *= step(strand + 0.5, floor(inst.w)) * step(pull, 0.999);  // 수만큼만, 다 끌려들면 기둥의 것
			base /= max(fract(inst.w) * 8.0, 0.1);
		}
	}
	float share = COLOR.b;
	// 완성·변형의 마지막 번쩍임이 꺼질 때는 가지마다 끝에서부터 가늘어지며 뿌리로 걷힌다 (가는 끝이 먼저 0이 된다). 통째로 옅어지기만 하지 않게 (메인 12-28)
	float gone = 0.0;
	if (road) {  // 벽력돌파 완성
		gone = inst.y > 5.5 && mod(floor(inst.w), 64.0) < 32.0 ? sm(0.1, 0.4, age - fall) : 0.0;
	} else if (k > 0.5 && k < 1.5) {  // 낙뢰: 선 기둥은 다 선 뒤, 튀는 벼락의 굵은 것은 0.1초만 서니 그 끝에. 0장(굵기 1)은 그대로
		gone = stand > 0.0 ? sm(stand, stand + 0.13, age - fall) : (fract(inst.w) * 8.0 > 1.05 ? sm(0.065, 0.115, age - fall) : 0.0);
	}
	float dry = road && inst.y > 2.5 && inst.y < 5.5 && mod(floor(inst.w), 64.0) < 32.0 ? sm(0.0, 0.4, clamp((age - fall - 0.1) / 0.28, 0.0, 1.0) * 1.4 - s) : 0.0;  // 넓은 벼락 패: 꼬리부터 앞으로 말라 걷힌다 (37)
	share *= 1.0 - dry;
	share = max(share - (trunk < 0.75 ? 0.75 : (road ? 0.55 : 0.85)) * gone, 0.0);
	gone = max(gone, dry);
	body = base * share * mix(0.45, 1.0, lit) * (age > fall && age < fall + 0.035 ? 1.3 : 1.0);
	if (k > 4.5) {
		body *= mix(0.3, 1.0, sm(0.1, 0.7, lit));  // 불씨는 가는 선
	}
	ext = body * 2.6 + 12.0 * (k < 1.5 && k > 0.5 ? 2.2 : 1.0) * (0.35 + 0.65 * share);
	ext *= 1.0 + (trunk > 0.75 && inst.y < 5.5 ? 0.25 : 0.1) * burst_at(k, age - fall);
	ext *= mix(1.0, min(share * 12.0, 1.0), min(gone * 4.0, 1.0));
	vec2 n = (COLOR.rg * 2.0 - 1.0) * 2.0;
	if (k < 1.5 && trunk > 0.9) {  // 땅에 닿는 끝은 뾰족하게 모인다 (뚝 잘린 직선이 아니게)
		bool thick = k > 0.5 && fract(inst.w) * 8.0 > 1.05;  // 굵어진 큰 기둥은 폭만큼 위에서부터: 마지막 한 마디에서만 좁히면 그 마디가 비스듬한 직선으로 섰다 (33)
		float foot = sm(1.0, thick ? 1.0 - clamp(ext / (last_blow > 0.0 && age - fall >= last_blow - 0.015 ? 1000.0 : 1800.0), 0.045, 0.3) : 0.955, s);
		body *= mix(0.12, 1.0, sqrt(foot));
		ext *= mix(thick ? 0.2 : 0.45, 1.0, foot);
	}
	if (k > 6.5) {  // 창: 마디보다 폭이 훨씬 넓어 꺾이는 데마다 띠가 접히며 빛이 곧은 조각으로 갈라졌다. 모든 마디가 길에 똑바로 벌어지면 접히지 않는다 (33)
		n = vec2(0.0, 1.0);
	}
	if (k > 1.5) {
		n /= max(length(MODEL_MATRIX[0].xy), 0.001);  // 길이 1 그물을 늘려 놓는 것 (기는 전기·사슬): 굵기는 px 그대로
		if (k > 3.5) {
			n.y *= length(MODEL_MATRIX[0].xy) / max(length(MODEL_MATRIX[1].xy), 0.001);  // 옆으로 벌린 길도 굵기는 그대로
		}
	}
	if (strand >= 0.0 && fract(inst.w) * 8.0 > 1.05) {  // 굵은 기둥의 곁줄기: 제 휨을 지닌 채 자리만 기둥으로 모이며 가늘어진다. 통째로 눌러 모으면 휨까지 펴져 자로 그은 세로줄이 나란히 섰다 (메인 12-28)
		VERTEX.x -= pull * (mod(strand, 2.0) < 0.5 ? 1.0 : -1.0) * (83.0 + 38.0 * strand) * (2.0 - s);  // GwStormMesh._big의 자리
		body *= 1.0 - 0.6 * pull;
		ext *= 1.0 - 0.6 * pull;
	} else {
		VERTEX.x *= 1.0 - pull;
	}
	VERTEX.y = mix(VERTEX.y, min(VERTEX.y, 0.0), pull);
	VERTEX = on > 0.5 && lit > 0.0 ? VERTEX + n * u * ext : vec2(0.0);
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float k = kind_of(inst.z);
	float seed = fract(inst.w) * 7.13 + inst.y * 0.37;
	float t = age - fall;
	float lit = light_at(k, t);
	float head = clamp(age / fall, 0.0, 1.0);
	float show = sm(head + 0.004, head - 0.004, s);
	bool thick = k > 0.5 && k < 1.5 && fract(inst.w) * 8.0 > 1.05;  // 패로 굵어진 큰 기둥 (0장은 29 그대로)
	if (k > 0.5 && k < 1.5 && !thick) {  // 큰 기둥이 내려오는 동안 앞끝은 뾰족하게 (숨 멈춤에 선 채로 뚝 잘린 네모로 보였다, 31)
		show *= 1.0 - (1.0 - step(1.0, head)) * sm(head - abs(u) * 0.16 - 0.01, head - abs(u) * 0.16 + 0.01, s);
	}
	float tip = t < 0.0 ? exp(-abs(head - s) * 26.0) : 0.0;  // 꽂히는 앞끝이 가장 밝다
	if (k > 1.5 && k < 2.5) {  // 땅을 기는 전기: 짧은 토막이 밖으로 달려가며 지직인다
		float run = age * 1.9 - fract(inst.w * 5.3) * 0.35;
		show = sm(run, run - 0.06, s) * sm(run - 0.55, run - 0.35, s);
		float beat = fract(sin(dot(vec2(floor(age * 24.0), inst.w * 91.7), vec2(12.99, 78.23))) * 43758.5);
		lit = step(0.35, beat) * max(1.0 - age / 0.75, 0.0);
		tip = 0.0;
	}
	bool side = k > 3.5 && k < 4.5 && fract(inst.z) > 0.05;  // 넓은 벼락 패의 곁벼락
	bool wider = k > 3.5 && k < 4.5 && inst.y > 2.5 && inst.y < 5.5;  // 넓은 벼락 패
	bool filled = k > 3.5 && k < 4.5 && inst.y > 5.5;  // 벽력돌파 완성
	float fresh = t < 0.0 ? 0.0 : exp(-t * (filled ? 12.0 : 26.0));  // 완성은 타마다 폭 전체가 확 밝아졌다 가라앉는다 (4장보다 어두웠다, 메인 12-27)
	float cut = 0.0;  // 길에 밴 벼락: 금빛 땅에서 떨어져 보이게 먹 테를 또렷이
	if (k > 4.5) {
		t = age - (k > 5.5 ? 0.03 : fall);
		lit = live_at(k, t, inst.w).x;
		fresh = sm(0.7, 1.0, lit) * 0.5;  // 가운데만 희게, 둘레는 금빛
		if (k > 6.5) {  // 창이 박히는 순간이 이 기술에서 가장 밝다
			fresh = max(fresh, 0.95 * sm(0.21, 0.11, age - gather_time) * step(gather_time - 0.02, age));
		}
		cut = 1.0;
		tip = 0.0;
		if (k > 5.5 && k < 6.5) {
			float to = clamp(age / 0.05, 0.0, 1.0);
			show = sm(to + 0.004, to - 0.004, s);
		}
		if (k < 5.5 && inst.w < 8.0) {  // 꽂히는 벼락의 불씨: 길에 남지 않고 온 쪽으로 걷혀 모인다 (활을 당기듯, 다음에 창이 되어 달려온다). 길에 남는 '남은 벼락'과 갈린다 (33)
			float back = 1.0 - 0.92 * sm(0.03, 0.2, t);
			show = sm(back + 0.004, back - 0.05, s);
			tip = exp(-max(back - s, 0.0) * 14.0) * step(0.03, t);
			lit = max(lit, 0.75 * show);
		}
	}
	float along = s * (k > 0.5 && k < 1.5 ? 6.0 : 4.0);
	if (stand > 0.0 && t > 0.0) {  // 서 있는 동안: 가장자리가 지직이고, 뛸 때마다 희게
		along -= floor(t * 16.0) * 0.37;
		fresh = max(fresh, 0.7 * exp(-since_blow(t) * 20.0));
	}
	float n1 = texture(noise_tex, vec2(along * 1.3 + seed, seed * 0.7)).r;
	float n2 = texture(noise_tex, vec2(along * 4.7 - seed, seed + 0.31)).r;
	float d = abs(u) * ext;
	float b = body * (0.55 + 0.5 * n1 + 0.35 * n2);  // 붓 가장자리: 굵기가 결대로 들쭉날쭉
	float fill = 0.0;
	float line = min(k > 0.5 && k < 1.5 ? 5.5 : 3.0, body * 0.28 + 0.6);  // 먹 테: 가는 가지는 가늘게
	line += cut * min(body * 0.12 + 0.6, 2.0);
	line *= filled ? 1.9 : 1.0;  // 완성의 벼락: 밝은 땅에서도 가지의 꼴이 먹 테로 읽히게 (노란 빛 덩이로 뭉개졌다, 33)
	line *= wider ? 1.5 : 1.0;  // 넓은 벼락: 갈래 사이가 먹 테로 갈린다
	line *= stand > 0.0 ? 1.5 : 1.0;  // 선 기둥은 노란 땅에서도 도드라지게 테를 굵게 (빛은 그대로)
	float ends = 1.0;
	if (k > 6.5) {  // 창: 앞끝은 뾰족하고 바로 뒤가 가장 굵고, 꼬리로 갈수록 가늘다
		float come = clamp(age / gather_time, 0.0, 1.0);
		float in_foe = age - gather_time;
		float tipp = come * come;  // 갈수록 빠르게
		float tail = in_foe < 0.0 ? max(tipp - 0.6, 0.0) : mix(0.25, 0.8, sm(0.17, 0.31, in_foe));
		show = step(tail, s) * step(s, tipp) * step(0.5, trunk);
		float q = clamp((s - tail) / max(tipp - tail, 0.001), 0.0, 1.0);
		ends = pow(q, 0.7) * min((1.0 - q) / 0.22, 1.0);
		b *= ends;
		line *= ends * 1.8;  // 밝은 땅과 적의 옷 위에서도 창의 꼴이 보이게 먹 테를 굵게 (33)
	} else if (cut > 0.5 && trunk > 0.5) {  // 줄기의 두 끝, 가지의 뿌리와 끝은 뾰족하게 모인다 (뚝 잘린 네모가 아니게)
		ends = sqrt(sm(0.0, 0.13, s) * sm(1.0, 0.88, s));
		b *= ends;
		line *= ends;
	}
	if (k > 3.5 && k < 4.5 && inst.y > 2.5 && (trunk > 0.5 || side)) {  // 굵어진 길의 벼락: 달리는 앞끝도 다 달린 끝도 뾰족하게 (네모로 잘려 보였다)
		ends = clamp((head - s) / 0.05, 0.0, 1.0) * mix(0.25, 1.0, clamp(s / 0.1, 0.0, 1.0));
		b *= ends;
		line *= ends;
	}
	if (thick) {  // 굵은 기둥은 앞끝도, 다 내려온 곁줄기의 끝도 몸과 빛이 함께 가늘어진다: 빛만 남아 밑동이 곧은 선으로 잘려 보였다 (33)
		float left = min(head - s + step(1.0, head), trunk > 0.25 && trunk < 0.75 ? 1.0 - s : 1.0);  // 곁줄기만: 땅에서 터지는 갈래(0)는 s가 1에 붙어 있어 통째로 꺼졌다
		ends = sm(0.0, 0.2, left);
		b *= ends;
		line *= ends;
	}
	fill = sm(b + 0.9, b - 0.9, d) * step(0.02, ends);
	float rim = sm(b + line + 0.9, b + line - 0.9, d) * max(sm(0.12, 0.3, n2 + 0.25), cut);
	vec3 col = mix(deep.rgb, gold.rgb, sm(b, b * 0.35, d));
	float at = u * ext;
	float burst = burst_at(k, t);
	float flash = max(fresh, burst);
	if (core < 0.5) {  // 가: 금빛 몸 안에 길게 흐르는 먹 결 둘 (붓이 갈라진 자국, 굵은 줄기만)
		float n3 = texture(noise_tex, vec2(along * 0.45 + seed * 1.7, 0.83)).r;
		float a1 = (n3 - 0.5) * b * 2.4 + b * 0.32;
		float a2 = (n1 - 0.5) * b * 1.2 - b * 0.42;
		float vein = sm(b * 0.13 + 0.4, b * 0.03, abs(at - a1)) * sm(0.36, 0.5, n3)
			+ sm(b * 0.09 + 0.4, b * 0.02, abs(at - a2)) * sm(0.52, 0.62, n1);
		col = mix(col, hot.rgb, max(tip * 0.7, flash * 0.75) * sm(b, b * 0.3, d));
		col = mix(col, ink.rgb, min(vein, 1.0) * 0.9 * sm(3.0, 6.0, body) * (1.0 - flash * 0.7));
	} else {  // 나: 가운데만 뜨겁게
		float c = sm(b * mix(0.6, 0.95, flash), b * 0.16, d);
		if (heart > 0.5) {
			float till = last_blow > 0.0 ? last_blow : stand;
			float hits = clamp(floor(max(t, 0.0) / stand_beat + 0.05) / max(floor(till / stand_beat + 0.05), 1.0), 0.0, 1.0);
			float w = b * mix(0.1, 0.9, hits) * (1.0 + 0.25 * flash);
			c = sm(w + 1.5, w * 0.7, d);
		}
		col = mix(col, hot.rgb, max(c, tip * 0.8));
	}
	bool slim = filled && mod(floor(inst.w), 32.0) < 20.0;  // 꽂히는 벼락의 가는 줄기 (ThunderTrailSkill.FAINT): 치는 순간의 번짐을 더 준다
	float glow = exp(-max(d - b, 0.0) / ((body * 0.75 + 3.0) * (1.0 + (filled && !slim ? 0.15 : 0.8) * burst))) * (1.0 - sm(ext * 0.6, ext, d)) * ends;
	if (wider) {  // 갈래마다 제 둘레만 환하다: 번짐이 이어지면 노란 덩어리가 된다 (37)
		glow *= mix((side ? 0.5 : 0.7) * sm(ext * 0.62, ext * 0.3, d), (side ? 0.7 : 1.1) * sm(ext * 0.9, ext * 0.3, d), burst);  // 치는 순간도 제 둘레까지만 (더 밝히면 폭을 넘는 노란 네모가 되었다)
	}
	glow *= filled ? mix(0.7, slim ? 1.0 : 0.8, burst) : 1.0;  // 가지 사이가 빛으로 메워지지 않게
	if ((filled || wider) && trunk > 0.75) {  // 번짐의 폭도 길의 두 끝으로 갈수록 좁아진다 (가운데의 바깥 빛도 조금 준다): 몸만 가늘어지고 빛은 그물 폭 그대로 서서, 마지막 쾅의 끝이 곧게 잘린 네모로 보였다 (33)
		float wide = ext * sqrt(sm(0.0, 0.24, s) * sm(1.0, 0.76, s)) + 0.01;
		glow *= mix(1.0, sm(wide, wide * 0.3, d), filled ? 1.0 : burst);  // 넓은 벼락 패는 치는 순간만 (툭 바뀌지 않게 함께 옅어진다)
	}
	if (k > 6.5) {  // 창의 빛도 꼬리와 앞끝으로 갈수록 몸과 함께 좁아진다: 폭 그대로 서서 꼬리가 비스듬한 직선으로 잘려 보였다 (33)
		float wide = ext * ends + 0.01;
		glow *= sm(wide, wide * 0.3, d);
	}
	float cover = max(fill, rim) * show * sm(0.0, 0.3, lit);
	vec3 paint = mix(ink.rgb, col, fill) * cover;
	paint += mix(deep.rgb, gold.rgb, 0.45) * glow * (1.0 - fill) * show * lit * (0.55 + 0.5 * flash);
	paint += gold.rgb * tip * fill * show * 0.5;
	if (k > 0.5 && k < 1.5) {
		float near = sm(105.0, 48.0, length((world - hero + vec2(0.0, 34.0)) * vec2(1.0, 0.72)));
		paint *= 1.0 - near * 0.88;
		cover *= 1.0 - near * 0.88;
	}
	if (k > 6.5) {  // 창이 영웅을 지나갈 때 영웅 몸이 조금 비친다 (더 비치면 창이 두 토막으로 끊겨 보인다)
		float body_near = sm(62.0, 30.0, length((world - hero + vec2(0.0, 34.0)) * vec2(1.0, 0.72)));
		paint *= 1.0 - body_near * 0.25;
		cover *= 1.0 - body_near * 0.25;
	}
	COLOR = vec4(paint, cover);
}
