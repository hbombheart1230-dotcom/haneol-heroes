shader_type canvas_item;
render_mode blend_premul_alpha;
// 갈고리 당기기 (RoadFx, 모용희 30): 먼저 읽히는 것은 줄과 쇠갈고리. 눈바람 네 줄기가 길 끝에서 대장 손으로 모여들고, 끌린 자리에는 발자국 두 줄이 대장 쪽으로 난다.
// x = 0이 대장. 네모: UV = px 자리. 눈송이: UV.x <= -1000 (RoadFx._draw).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size_px = vec2(480.0, 90.0);
uniform float age = 0.0;
uniform float run = 0.3;   // 끌려오는 초
uniform float life = 0.75;
uniform float seed = 0.0;
uniform float bold = 1.0;  // 등급: 줄·갈고리·바람결 굵기 (RoadFx.heavier)
uniform int winds = 4;     // 등급: 바람결 줄기
uniform vec2 up = vec2(0.0, -1.0);
uniform float hook_x = 300.0;  // 걸린 자리
uniform float drag_px = 220.0; // 끄는 거리
uniform float caught = 1.0;
uniform vec2 hand = vec2(0.0);   // 줄을 쥔 손 (px, 매 틀)
uniform vec4 rope : source_color = vec4(0.62, 0.53, 0.4, 1.0);
uniform vec4 iron : source_color = vec4(0.55, 0.62, 0.7, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.97, 0.98, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.86, 0.92, 0.96, 1.0);
uniform vec4 deep : source_color = vec4(0.6, 0.74, 0.85, 1.0);

const vec3 DARK = vec3(0.03, 0.06, 0.1);  // 줄·쇠의 먹 테와 파인 골 (눈 팔레트의 먹은 옅어 묻힌다)

varying vec2 px;
varying vec2 spot;
varying flat float flake;
varying flat float lit;

void vertex() {
	px = UV;
	spot = vec2(0.0);
	flake = 0.0;
	lit = 0.0;
	if (UV.x < -999.5) {
		flake = 1.0;
		int k = int(floor(-UV.x - 1000.0 + 0.5));
		float t = clamp((age - 0.16 * COLOR.r) / (0.3 + 0.16 * COLOR.g), 0.0, 1.0);
		float go = t * t;                               // 점점 빨리 빨려 든다
		spot = vec2(k == 0 || k == 3 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
		float r = mix(1.8, 6.5, pow(COLOR.a, 2.5)) * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.85, 1.0, t));
		VERTEX = mix(VERTEX, hand, go) + spot * vec2(r * (1.0 + 2.2 * t), r);  // 빨라질수록 길게
		lit = COLOR.b;
	}
}

vec4 over(vec4 under, vec3 c, float a) {
	return vec4(c * a + under.rgb * (1.0 - a), a + under.a * (1.0 - a));
}

float nz(vec2 q) {
	return texture(noise_tex, q).r;
}

void fragment() {
	if (flake > 0.5) {
		float a = 1.0 - smoothstep(0.45, 1.0, length(spot));
		COLOR = vec4(mix(core.rgb, hot.rgb, lit) * a, a);
	} else {
		float s = (px.x - hand.x) / (size_px.x - hand.x);  // 0 = 손
		float go = clamp(age / run, 0.0, 1.0);  // 영웅은 고른 빠르기로 끌린다 (CcGuard.pull)
		vec4 o = vec4(0.0);
		// 끌린 자국: 걸린 자리에서 대장 쪽으로 파인 두 줄과 밀린 눈
		float end = hook_x - go * drag_px;
		if (caught > 0.5) {
			float on = step(px.x, hook_x) * smoothstep(end - 1.0, end + 10.0, px.x) * (1.0 - smoothstep(life * 0.7, life, age));
			for (int i = 0; i < 2; i++) {
				float y = px.y - (i == 0 ? -11.0 : 12.0) - 3.0 * sin(px.x * 0.05 + float(i) * 2.0 + seed * 6.0);
				o = over(o, DARK, (1.0 - smoothstep(2.6, 4.6, abs(y))) * on * 0.75);
				o = over(o, core.rgb, (1.0 - smoothstep(1.2, 3.2, abs(y - 5.0))) * on * smoothstep(0.4, 0.5, nz(vec2(px.x / 190.0, float(i) * 0.4 + seed))));
			}
		}
		// 바람결: 머리가 대장 손으로, 갈수록 한 점에 모인다
		bool windy = abs(px.y - hand.y * (1.0 - smoothstep(0.0, 0.7, s))) < size_px.y * 0.42 + 16.0 && s > 0.0;  // 바람이 닿지 않는 자리는 셈하지 않는다 (폰)
		for (int j = 0; j < winds && windy; j++) {
			float jf = float(j);
			float t = age - 0.05 * jf + 0.06;
			float head = 1.0 - smoothstep(0.0, 0.24, t);
			float tail = 1.15 - smoothstep(0.12, 0.5, t) * 1.2;
			float amp = size_px.y * (0.42 - 0.06 * jf) * pow(smoothstep(0.0, 0.9, max(s, 0.0)), 1.1);
			float y = abs(px.y - hand.y * (1.0 - smoothstep(0.0, 0.7, s)) - amp * sin(s * 5.2 + jf * 1.65 + age * 7.0 + seed * 6.0));
			float along = clamp((s - head) / max(tail - head, 0.05), 0.0, 1.0);
			float w = bold * (13.0 - 2.0 * jf) * pow(1.0 - along, 0.8) * (0.55 + 0.6 * max(s, 0.0)) * step(0.0, s) * smoothstep(0.0, 0.035, s - head + 0.004);
			float hair = nz(vec2(px.x / 420.0 + age * 1.6 + jf * 0.3, px.y / 90.0 + jf * 0.37)) + 0.24 * (1.0 - along);
			float a = w < 0.6 ? 0.0 : (1.0 - smoothstep(w * 0.45, w, y)) * step(head, s) * step(s, tail) * smoothstep(0.36, 0.56, hair);
			o = over(o, mix(mix(deep.rgb, body.rgb, 0.7), hot.rgb, (1.0 - along) * (1.0 - smoothstep(0.0, w * 0.7 + 0.01, y))), a * 0.92);
		}
		// 줄과 쇠갈고리: 걸린 것과 함께 끌려온다
		float kx = hook_x + 34.0 - go * (caught > 0.5 ? drag_px : hook_x - 40.0);
		kx = max(kx, hand.x + 24.0);  // 헛친 갈고리도 손보다 뒤로는 안 간다
		float keep = 1.0 - smoothstep(run + 0.14, run + 0.3, age);
		float span = max(kx - hand.x, 20.0);
		float line = step(px.x, kx - 13.0) * step(hand.x, px.x) * keep;
		float cord = abs(px.y - hand.y * (1.0 - clamp((px.x - hand.x) / span, 0.0, 1.0))) / sqrt(1.0 + hand.y * hand.y / (span * span));  // 손에서 갈고리까지 곧은 줄
		o = over(o, DARK, (1.0 - smoothstep(5.0 * bold, 5.0 * bold + 1.2, cord)) * line);
		o = over(o, rope.rgb * (0.62 + 0.38 * step(0.0, sin(px.x * 0.55 + px.y * 0.9))), (1.0 - smoothstep(3.4 * bold, 3.4 * bold + 1.0, cord)) * line);
		vec2 q = vec2(px.x - kx + 5.0, px.y - 12.0);
		float r = length(q);
		float turn = atan(q.y, q.x);
		float arc = step(-1.75, turn) * keep;
		float thick = 6.6 * bold * clamp((3.3 - turn) / 3.2, 0.12, 1.0);  // 끝으로 갈수록 뾰족
		o = over(o, DARK, (1.0 - smoothstep(thick + 1.6, thick + 2.8, abs(r - 17.0))) * arc);
		o = over(o, iron.rgb, (1.0 - smoothstep(thick - 1.0, thick, abs(r - 17.0))) * arc);
		o = over(o, hot.rgb, (1.0 - smoothstep(0.8, 1.8, abs(r - 19.0))) * arc * step(turn, 0.8));
		COLOR = o;
	}
}
