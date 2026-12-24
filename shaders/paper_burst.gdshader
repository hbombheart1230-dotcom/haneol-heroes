shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// 종이 두 쪽이 맞부딪친 선에서 터지는 먹 (PaperBurst, 묵포공 '그림 폭 접기' 30): 가운데 한 줄이 한 번 하얗게 → 먹 줄기가 양쪽으로 튀고 → 뿌리부터 말라 방울만 남는다.
// UV.x = 접힌 선을 따라간 길이 px (영웅 자리 = 0), UV.y = 선에서 -1~1. 네모 한 장, 화면 읽기 없음.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float life = 0.6;
uniform float seed = 0.0;
uniform float half_px = 170.0;  // UV.y 1의 길이
uniform float near_px = 330.0;  // 가장 센 데의 반 너비 (영웅 둘레)
uniform vec4 ink : source_color = vec4(0.05, 0.05, 0.05, 1.0);
uniform vec4 lit : source_color = vec4(1.0, 0.98, 0.92, 1.0);

const float CELL = 34.0;

float rnd(float n) {
	return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453);
}

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

// 먹 줄기 하나: 뿌리는 가늘고 머리는 둥글다. 머리에서 떨어진 방울 하나.
float jet(float id, vec2 p, float side) {
	float big = rnd(id + side * 31.0);
	float power = mix(0.35, 1.0, exp(-pow(id * CELL / near_px, 2.0)));
	float reach = half_px * power * mix(0.30, 0.95, big * big);
	float go = 1.0 - pow(1.0 - clamp(age / mix(0.10, 0.17, rnd(id + 7.0)), 0.0, 1.0), 2.5);
	float x = p.x - (id + 0.5) * CELL - (rnd(id + side * 3.0 + 2.0) - 0.5) * CELL * 0.9;
	x -= p.y * (rnd(id + side * 5.0 + 9.0) - 0.5) * 0.7;  // 비스듬히
	float head = reach * go;
	float root = head * sm(0.10, 0.75, age / life) ;  // 뿌리부터 마른다
	float k = clamp(p.y / max(head, 1.0), 0.0, 1.0);
	float w = mix(3.0, 11.0, big) * power * mix(1.25, 1.0, k) * (1.0 + 0.35 * sm(0.75, 0.95, k));
	w *= 0.72 + 0.75 * texture(noise_tex, vec2(p.y * 0.011 + id * 0.17, id * 0.31 + seed)).r;
	float end = sqrt(max(1.0 - pow(max(p.y - (head - w), 0.0) / max(w, 0.5), 2.0), 0.0));
	float body = p.y < head ? sm(1.0, 0.72, abs(x) / max(w * end, 0.4)) * sm(root - 14.0, root + 4.0, p.y) : 0.0;
	float r = mix(2.0, 6.5, rnd(id + side * 11.0 + 4.0)) * power;
	vec2 drop = vec2(x - (rnd(id + 13.0) - 0.5) * 18.0, p.y - head * mix(1.10, 1.32, rnd(id + side + 21.0)));
	return max(body, sm(r, r * 0.7, length(drop)) * sm(0.0, 0.06, age));
}

void fragment() {
	vec2 p = vec2(UV.x, abs(UV.y) * half_px);
	float side = step(0.0, UV.y);
	float at = floor(p.x / CELL);
	float a = 0.0;
	for (int i = -1; i <= 1; i++) {
		a = max(a, jet(at + float(i), p, side));
	}
	a *= 1.0 - sm(0.72, 1.0, age / life);
	float rough = texture(noise_tex, vec2(p.x * 0.006, seed + age * 2.0)).r;
	float along = exp(-pow(p.x / (near_px * 1.9), 2.0));
	float wide = mix(7.0, 30.0, along) * (0.55 + 0.9 * rough) * (1.0 - sm(0.03, 0.15, age));
	float core = sm(1.0, 0.45, p.y / max(wide, 0.01)) * (1.0 - sm(0.07, 0.15, age)) * sm(0.05, 0.4, along);
	vec3 c = mix(ink.rgb, lit.rgb, core);
	a = max(a, core);
	COLOR = vec4(c * a, a);
}
