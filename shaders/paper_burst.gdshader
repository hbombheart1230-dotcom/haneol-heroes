shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// 종이 두 쪽이 맞부딪친 선에서 터지는 먹 (PaperBurst, 묵포공 '그림 폭 접기' 30): 가운데 한 줄이 한 번 하얗게 → 먹 줄기가 양쪽으로 튀고 → 뿌리부터 말라 방울만 남는다.
// UV.x = 접힌 선을 따라간 길이 px (영웅 자리 = 0), UV.y = 선에서 -1~1. 네모 한 장, 화면 읽기 없음.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float life = 0.6;
uniform float seed = 0.0;
uniform float half_px = 170.0;  // UV.y 1의 길이
uniform float reach_px = 110.0;  // 줄기가 닿는 거리 (맞는 띠의 반폭)
uniform float near_px = 420.0;  // 가장 센 데의 반 너비 (영웅 둘레)
uniform vec4 ink : source_color = vec4(0.05, 0.05, 0.05, 1.0);
uniform vec4 lit : source_color = vec4(1.0, 0.98, 0.92, 1.0);

uniform vec2 clear_at = vec2(0.0);  // 먹을 비울 자리 (UV.x, 선에서 옆 px)
uniform float clear_px = 0.0;
uniform float flash = 1.0;   // 가운데 흰 번쩍 (다시 터지는 작은 것은 0: 네모가 잿빛 판으로 보였다)
uniform float end_px = 0.0;  // 0보다 크면 선을 따라 ±end_px에서 옅어진다

const float CELL = 64.0;

float rnd(float n) {
	return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453);
}

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

// 먹 줄기 하나: 뿌리는 넓게 웅덩이에 붙고 끝은 가늘게 찢어진다. 끝에서 길쭉한 방울 셋. x = 몸, y = 번진 먹물 (옅은 테).
vec2 jet(float id, vec2 p, float side) {
	float big = rnd(id + side * 31.0);
	float off = id * CELL / near_px;
	float power = mix(0.40, 1.0, exp(-off * off));
	float fat = mix(4.0, 21.0, big * big) * power * 1.25;  // 끝에 뭉친 먹의 가장 큰 반지름
	float reach = max(reach_px * power * (0.42 + 0.70 * big * sqrt(big)) - fat / 0.72, 8.0);
	reach = min(reach, reach_px - fat / 0.72);
	float go = 1.0 - pow(1.0 - clamp((age + 0.022) / mix(0.07, 0.12, rnd(id + 7.0)), 0.0, 1.0), 2.2);
	float lean = clamp(id * 0.12, -0.45, 0.45) + (rnd(id + side * 5.0 + 9.0) - 0.5) * 0.6;  // 영웅 자리에서 바깥으로 부챗살
	float x = p.x - (id + 0.5 + (rnd(id + side * 3.0 + 2.0) - 0.5) * 0.8) * CELL - p.y * lean;
	float head = reach * go;
	float dry = sm(0.22, 0.85, age / life);
	float k = clamp(p.y / max(head, 1.0), 0.0, 1.0);
	float tear = texture(noise_tex, vec2(p.y * 0.016 + id * 0.17, id * 0.31 + seed + x * 0.004)).r;
	float w = mix(44.0, 11.0, pow(k, 0.6)) * mix(0.55, 1.2, big) * power * (0.55 + 0.9 * tear);
	float on = p.y < head ? 1.0 : 0.0;
	float body = on * sm(w, w * 0.62, abs(x)) * sm(head * dry * 1.05 - 10.0, head * dry * 1.05 + 6.0, p.y);
	float ball = fat * (0.6 + 0.4 * tear);  // 끝에 뭉친 먹 (가시가 아니라 튄 먹물)
	body = max(body, sm(ball, ball * 0.72, length(vec2(x, (p.y - head) * 0.72))) * sm(0.96, 0.7, dry));
	float wash = on * sm(w * 1.75 + 3.0, w * 0.8, abs(x)) * (1.0 - dry);
	for (int i = 0; i < 3; i++) {
		float q = rnd(id * 3.0 + float(i) * 7.0 + side * 11.0);
		float r = mix(2.0, 11.0, q * q) * power;
		vec2 d = vec2(x - (rnd(q * 91.0 + id) - 0.5) * 46.0 * go, p.y - head * (1.08 + 0.22 * float(i) + 0.2 * q));
		body = max(body, sm(r, r * 0.6, length(d * vec2(1.0, 0.5))) * sm(reach_px + 25.0, reach_px, p.y));  // 띠를 넘는 방울은 곧 옅어진다
	}
	return vec2(body * sm(half_px, half_px - 18.0, p.y), wash);  // 네모 끝에서 잘려 보이지 않게
}

void fragment() {
	vec2 p = vec2(UV.x, abs(UV.y) * half_px);
	float side = step(0.0, UV.y);
	float at = floor(p.x / CELL);
	vec2 a = vec2(0.0);
	for (int i = -3; i <= 3; i++) {
		a = max(a, jet(at + float(i), p, side));
	}
	float rough = texture(noise_tex, vec2(p.x * 0.0035, seed + side * 0.4)).r;
	float away = p.x / near_px;  // pow에 음수를 넣지 않는다 (폰에서 NaN)
	float near = exp(-away * away);
	float pool = mix(5.0, 44.0, near) * (0.35 + 1.1 * rough) * (1.0 - sm(0.12, 0.6, age / life));  // 접힌 선에 고인 먹
	a.x = max(a.x, pool > 1.0 ? sm(pool, pool * 0.75, p.y) : 0.0);
	float gone = 1.0 - sm(0.70, 1.0, age / life);
	float along = exp(-away * away / 3.61);
	float wide = mix(8.0, 46.0, along * along) * (0.70 + 0.5 * texture(noise_tex, vec2(p.x * 0.0016, seed)).r) * (1.0 - sm(0.03, 0.13, age));
	float core = sm(1.0, 0.55, p.y / max(wide, 0.01)) * (1.0 - sm(0.055, 0.13, age)) * sm(0.05, 0.4, along) * flash;
	float cover = max(a.x, a.y * 0.34) * gone;
	vec3 c = mix(mix(ink.rgb * 3.4, ink.rgb, a.x), lit.rgb, core);
	cover = max(cover, core);
	if (clear_px > 0.0) {
		cover *= sm(clear_px, clear_px * 1.3, length(vec2(UV.x, UV.y * half_px) - clear_at));
	}
	if (end_px > 0.0) {
		cover *= sm(end_px, end_px * 0.35, abs(UV.x));
	}
	COLOR = vec4(c * cover, cover);
}
