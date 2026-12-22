shader_type canvas_item;
// 광폭 기운 (FrenzyContour): 몸 그림(TEXTURE 알파)의 윤곽에서 위로 자라는 마른 붓결.
// 빈 화소마다 자라는 길을 거꾸로 더듬어 몸에 닿는 자리(뿌리)를 찾는다. 결 무늬는 뿌리 자리에 묶여 늘 몸에 붙어 있고,
// 뿌리에서 멀수록 갉아 먹혀 끝이 갈라져 사라진다. 길이가 뿌리마다 달라 고른 두께의 후광이 되지 않는다.
// 길 = 위로 rise.y, 움직이면 끌림(drag) 쪽으로 휜다. 길이는 모두 세계 px. TEXTURE는 함수에 넘기지 않는다 (gl_compatibility).

uniform vec2 uv_px = vec2(0.004);
uniform vec2 rise = vec2(8.0, 40.0);
uniform float low_share = 0.12;
uniform vec4 ink : source_color = vec4(0.05, 0.043, 0.047, 0.92);
uniform vec4 ember : source_color = vec4(0.75, 0.33, 0.09, 0.85);
uniform float grain = 0.34;
uniform float flow = 1.6;
uniform float sway = 0.08;
uniform float seconds = 0.0;
uniform float grow = 1.0;
uniform vec2 drag = vec2(0.0);

const int STEPS = 14;

varying float fade;

void vertex() {
	fade = COLOR.a > 1.5 ? 1.0 : COLOR.a;  // 번쩍임이 modulate 알파에 실려 온다 (enemy_live.gdshader와 같은 약속)
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float inside(vec2 p) {
	return step(0.0, p.x) * step(0.0, p.y) * step(p.x, 1.0) * step(p.y, 1.0);
}

void fragment() {
	COLOR = vec4(0.0);
	float pull = clamp(length(drag) / 50.0, 0.0, 1.0);
	vec2 up = vec2(0.0, -rise.y * grow * (1.0 - 0.7 * pull));
	vec2 side = drag * mix(1.0, grow, 0.5);
	float here = texture(TEXTURE, UV).a * inside(UV);
	float t = -1.0;
	if (here < 0.5) {
		for (int i = 1; i <= STEPS; i++) {
			float q = float(i) / float(STEPS);
			vec2 at = UV - (up * q + side * q * q) * uv_px;
			if (texture(TEXTURE, at).a * inside(at) > 0.5) {
				t = q;
				break;
			}
		}
	}
	if (t > 0.0) {
		float lo = t - 1.0 / float(STEPS);
		for (int j = 0; j < 3; j++) {  // 뿌리 자리를 곱게 (칸 무늬가 안 지게)
			float m = (lo + t) * 0.5;
			vec2 at = UV - (up * m + side * m * m) * uv_px;
			if (texture(TEXTURE, at).a * inside(at) > 0.5) {
				t = m;
			} else {
				lo = m;
			}
		}
		vec2 path = up * t + side * t * t;
		float h = length(path);
		vec2 uv0 = UV - path * uv_px;
		vec2 root = uv0 / uv_px;
		float full = max(length(up + side), 1.0);
		float low = mix(mix(1.0, low_share, smoothstep(0.45, 0.85, uv0.y)), 1.0, pull);
		float n = vnoise(vec2(root.x * 0.055 + 3.0, seconds * 0.9 + root.y * 0.012));
		float n2 = vnoise(vec2(root.x * 0.16 + 40.0, seconds * 1.7 + root.y * 0.03));
		float len = mix(min(rise.x * grow, full), full, pow(clamp(n * 0.8 + n2 * 0.6 - 0.2, 0.0, 1.0), 1.4)) * low;
		float r = h / max(len, 1.0);
		if (r < 1.0) {
			vec2 b = root + vec2(sin(h * 0.11 - seconds * 4.0 + root.x * 0.03) * h * sway, 0.0);
			float s = vnoise(vec2(b.x + b.y * 0.35, 0.0) * grain + vec2(0.0, h * 0.04 - seconds * flow)) * 0.6
				+ vnoise(vec2(b.x + b.y * 0.35, 0.0) * grain * 2.6 + vec2(9.0, h * 0.09 - seconds * flow * 1.5)) * 0.4;
			float cut = 0.14 + 0.6 * pow(r, 0.8);
			float solid = smoothstep(cut - 0.05, cut + 0.06, s);
			float rim = (1.0 - smoothstep(0.0, 0.14, s - cut)) * smoothstep(0.12, 0.45, r);
			COLOR = vec4(mix(ink.rgb, ember.rgb, rim * ember.a), solid * ink.a * fade);
		}
	}
}
