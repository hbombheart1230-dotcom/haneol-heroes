shader_type canvas_item;
render_mode blend_premul_alpha;
// 광개토 낙뢰가 땅에 남기는 갈라짐 (GwStorm, 27): 가운데에서 밖으로 벌어지고, 틈으로 금빛이 새어 나오다 식어 먹 금만 남고, 끝부터 아문다.
// z = 4는 갈라진 틈에서 솟는 금빛 막 (적 위에 더하는 빛이라 발밑에서도 보인다, UV.y = 땅 0 → 위 1).
// z = 2는 벼락이 땅을 비추는 빛 웅덩이, 3은 큰 벼락에 그을린 땅 (네모 한 장, w = 수명).
// 그물·INSTANCE_CUSTOM은 gw_bolt와 같다 (UV.y = 가운데 0 → 끝 1, z = 0 작은 벼락 · 1 큰 벼락, w = 수명 초).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform float core = 0.0;
uniform vec4 gold : source_color = vec4(1.0, 0.9, 0.3, 1.0);
uniform vec4 deep : source_color = vec4(1.0, 0.74, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.86, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.035, 0.025, 1.0);
uniform float rise_px = 78.0;  // 솟는 높이
uniform float line_px = 0.0;  // 0보다 크면 반 굵기를 px로 (길이 1 그물을 길이만큼 늘려 놓는 길 금, 벽력돌파)
uniform vec2 half_px = vec2(0.034, 0.088);  // 반경에 대한 반 굵기 (작은 · 큰)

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

void vertex() {
	inst = INSTANCE_CUSTOM;
	age = mod(now - inst.x + 8.0, 4.0);
	float big = step(0.5, inst.z);
	float set = floor((UV.x + 2.0) / 4.0);
	u = UV.x - set * 4.0;
	s = UV.y;
	float open = min(age / mix(0.04, 0.07, big), 1.0);
	body = mix(half_px.x, half_px.y, big) * COLOR.b * (0.4 + 0.6 * open);
	ext = body * 3.2 + mix(0.02, 0.05, big) * COLOR.b;
	if (line_px > 0.0) {
		body = line_px * mix(0.5, 1.0, big) * COLOR.b * (0.4 + 0.6 * open) / max(length(MODEL_MATRIX[0].xy), 0.001);
		ext = body * 3.4;
	}
	vec2 n = (COLOR.rg * 2.0 - 1.0) * 2.0;
	if (line_px > 0.0) {
		n.y *= length(MODEL_MATRIX[0].xy) / max(length(MODEL_MATRIX[1].xy), 0.001);  // 옆으로 벌린 길도 굵기는 그대로
	}
	if (inst.z > 1.5) {
		n = vec2(0.0);
	}
	if (inst.z > 3.5) {
		float jet = sm(0.0, 0.1, age) * (1.0 - sm(0.35, 0.95, age / inst.w));
		VERTEX.y -= s * rise_px * jet * (1.15 - COLOR.a * 0.75) / max(length(MODEL_MATRIX[1].xy), 0.001);
	}
	VERTEX = abs(set - inst.y) < 0.5 && age < inst.w ? VERTEX + n * u * ext : vec2(0.0);
}

void fragment() {
	float big = step(0.5, inst.z);
	float k = age / max(inst.w, 0.01);
	if (inst.z > 3.5) {  // 솟는 빛
		float r = (u + 1.0) * 0.5;
		float out_to = 1.0 - pow(1.0 - min(age / 0.16, 1.0), 3.0);
		float comb = texture(noise_tex, vec2(r * 3.1 + inst.y * 0.4, age * 0.9 - s * 0.35)).r;  // 솟구치는 결
		float a = pow(1.0 - s, 1.7) * sm(0.3, 0.75, comb + 0.18 * (1.0 - s)) * sm(out_to + 0.04, out_to - 0.04, r) * (1.0 - r * 0.55);
		a *= 1.0 - sm(0.3, 1.0, k);
		COLOR = vec4(mix(deep.rgb, mix(gold.rgb, hot.rgb, core * 0.5), 1.0 - s) * a * 0.9, 0.0);
	} else if (inst.z > 2.5) {  // 그을음: 들쭉날쭉한 먹 자리 — 그 위에서 틈의 금빛이 돋보인다
		vec2 p = vec2(u, s * 2.0 - 1.0);
		float r = length(p) + (texture(noise_tex, p * 0.35 + 0.2).r - 0.5) * 0.75 + (texture(noise_tex, p * 1.1).r - 0.5) * 0.3;
		float a = sm(0.85, 0.3, r) * min(age / 0.05, 1.0) * sm(1.0, 0.55, k) * 0.78;
		if (inst.z > 3.2) {  // 벽력돌파의 길: 뭉친 먹이 아니라 길을 따라 갈라지는 마른 붓결
			float bend = p.y + (texture(noise_tex, p * 0.23 + inst.x).r - 0.5) * 0.5;  // 자로 그은 줄이 아니게
			float hair = texture(noise_tex, vec2(p.x * 0.26 + inst.x, bend * 0.85)).r * 0.75 + texture(noise_tex, vec2(p.x * 0.6, bend * 2.4 + 0.3)).r * 0.25;
			a *= sm(0.47, 0.64, hair) * 0.8 * sm(1.0, 0.35, abs(p.y));
		}
		COLOR = vec4(ink.rgb * a, a);
	} else if (inst.z > 1.5) {
		float r = length(vec2(u, s * 2.0 - 1.0));
		float g = pow(max(1.0 - r, 0.0), 2.2) * pow(max(1.0 - k, 0.0), 1.6) * (age < 0.035 ? 1.0 : (age < 0.055 ? 0.4 : 0.8));
		COLOR = vec4(mix(deep.rgb, gold.rgb, 0.55) * g * 0.75, 0.0);
	} else {
	float seed = inst.y * 0.43 + 0.17;
	float grow = 1.0 - pow(1.0 - min(age / mix(0.07, 0.14, big), 1.0), 3.0);
	float show = sm(grow + 0.02, grow - 0.02, s);
	float n1 = texture(noise_tex, vec2(s * 2.6 + seed, seed)).r;
	float n2 = texture(noise_tex, vec2(s * 6.0 - seed, seed + 0.4)).r;
	float d = abs(u) * ext;
	float b = body * (0.72 + 0.32 * n1 + 0.16 * n2);  // 땅이 쪼개진 날카로운 가장자리 (너덜하면 솔가지로 읽힌다)
	float aa = fwidth(d) + 0.0001;
	float fill = sm(b + aa, b - aa, d);
	float heat = exp(-max(age - mix(0.02, 0.16, big) - 0.2 * big * (1.0 - s), 0.0) * mix(8.0, 2.6, big));  // 끝부터 식는다
	heat *= 1.0 - 0.5 * step(1.2, inst.z) * sm(0.08, 0.16, age);  // z = 1.3: 빛만 일찍 반으로 (튀는 벼락의 첫 줄이 보이게)
	float seam = sm(b * 0.72, b * 0.3, d);
	vec3 lava = mix(mix(deep.rgb, gold.rgb, seam), hot.rgb, sm(b * 0.4, 0.0, d) * mix(0.35, 0.8, core) * heat);
	float keep = sm(0.0, 0.12, (1.0 - k) * 1.35 - s * 0.35 - n2 * 0.2);  // 끝부터 아묾
	float cover = fill * show * keep * 0.92;
	vec3 paint = mix(ink.rgb, lava, seam * clamp(heat * 1.4, 0.0, 1.0)) * cover;
	float glow = exp(-max(d - b, 0.0) / (body * 0.9 + 0.004)) * (1.0 - sm(ext * 0.55, ext, d));
	paint += mix(deep.rgb, gold.rgb, 0.4) * glow * (1.0 - fill) * show * heat * mix(0.35, 0.7, big);
	COLOR = vec4(paint, cover);
	}
}
