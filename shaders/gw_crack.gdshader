shader_type canvas_item;
render_mode blend_premul_alpha;
// 광개토 낙뢰가 땅에 남기는 갈라짐 (GwStorm, 27): 가운데에서 밖으로 벌어지고, 틈으로 금빛이 새어 나오다 식어 먹 금만 남고, 끝부터 아문다.
// z = 2는 벼락이 땅을 비추는 빛 웅덩이, 3은 큰 벼락에 그을린 땅 (네모 한 장, w = 수명).
// 그물·INSTANCE_CUSTOM은 gw_bolt와 같다 (UV.y = 가운데 0 → 끝 1, z = 0 작은 벼락 · 1 큰 벼락, w = 수명 초).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform float core = 0.0;
uniform vec4 gold : source_color = vec4(1.0, 0.9, 0.3, 1.0);
uniform vec4 deep : source_color = vec4(1.0, 0.74, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.86, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.035, 0.025, 1.0);
uniform vec2 half_px = vec2(0.032, 0.115);  // 반경에 대한 반 굵기 (작은 · 큰)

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
	vec2 n = (COLOR.rg * 2.0 - 1.0) * 2.0;
	if (inst.z > 1.5) {
		n = vec2(0.0);
	}
	VERTEX = abs(set - inst.y) < 0.5 && age < inst.w ? VERTEX + n * u * ext : vec2(0.0);
}

void fragment() {
	float big = step(0.5, inst.z);
	float k = age / max(inst.w, 0.01);
	if (inst.z > 2.5) {  // 그을음: 들쭉날쭉한 먹 자리 — 그 위에서 틈의 금빛이 돋보인다
		vec2 p = vec2(u, s * 2.0 - 1.0);
		float r = length(p) + (texture(noise_tex, p * 0.35 + 0.2).r - 0.5) * 0.75 + (texture(noise_tex, p * 1.1).r - 0.5) * 0.3;
		float a = smoothstep(0.85, 0.3, r) * min(age / 0.05, 1.0) * smoothstep(1.0, 0.55, k) * 0.78;
		COLOR = vec4(ink.rgb * a, a);
	} else if (inst.z > 1.5) {
		float r = length(vec2(u, s * 2.0 - 1.0));
		float g = pow(max(1.0 - r, 0.0), 2.2) * pow(max(1.0 - k, 0.0), 1.6) * (age < 0.035 ? 1.0 : (age < 0.055 ? 0.4 : 0.8));
		COLOR = vec4(mix(deep.rgb, gold.rgb, 0.55) * g * 0.75, 0.0);
	} else {
	float seed = inst.y * 0.43 + 0.17;
	float grow = 1.0 - pow(1.0 - min(age / mix(0.07, 0.14, big), 1.0), 3.0);
	float show = smoothstep(grow + 0.02, grow - 0.02, s);
	float n1 = texture(noise_tex, vec2(s * 5.0 + seed, seed)).r;
	float n2 = texture(noise_tex, vec2(s * 13.0 - seed, seed + 0.4)).r;
	float d = abs(u) * ext;
	float b = body * (0.5 + 0.55 * n1 + 0.4 * n2);
	float aa = fwidth(d) + 0.0001;
	float fill = smoothstep(b + aa, b - aa, d);
	float heat = exp(-max(age - mix(0.02, 0.16, big) - 0.2 * big * (1.0 - s), 0.0) * mix(8.0, 2.6, big));  // 끝부터 식는다
	float seam = smoothstep(b * 0.72, b * 0.3, d);
	vec3 lava = mix(mix(deep.rgb, gold.rgb, seam), hot.rgb, smoothstep(b * 0.4, 0.0, d) * mix(0.35, 0.8, core) * heat);
	float keep = smoothstep(0.0, 0.12, (1.0 - k) * 1.35 - s * 0.35 - n2 * 0.2);  // 끝부터 아묾
	float cover = fill * show * keep * 0.92;
	vec3 paint = mix(ink.rgb, lava, seam * clamp(heat * 1.4, 0.0, 1.0)) * cover;
	float glow = exp(-max(d - b, 0.0) / (body * 0.9 + 0.004)) * (1.0 - smoothstep(ext * 0.55, ext, d));
	paint += mix(deep.rgb, gold.rgb, 0.4) * glow * (1.0 - fill) * show * heat * mix(0.35, 0.7, big);
	COLOR = vec4(paint, cover);
	}
}
