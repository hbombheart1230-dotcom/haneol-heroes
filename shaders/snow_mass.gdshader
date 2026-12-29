shader_type canvas_item;
// 쏟아지는 눈의 몸 (30 갈다합: 매달린 처마눈 PilsalSnowView · 밀려오는 눈사태 SnowSlide). 둥근 눈 뭉치들이 겹쳐 앞가장자리가 그대로 울퉁불퉁하다.
// 뭉치마다 위가 희고 아래가 푸른 그늘. 옅어지지 않는다: 꼬리와 끝에서는 뭉치가 작아지며 흩어진다.
// UV = px: x = 옆, y = 앞가장자리에서 뒤로 (0 = 앞 끝, 그 앞은 비어 있다).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.93, 0.965, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.72, 0.83, 0.95, 1.0);
uniform vec4 deep : source_color = vec4(0.45, 0.58, 0.78, 1.0);
uniform vec4 ink : source_color = vec4(0.1, 0.17, 0.3, 1.0);
uniform vec2 cell = vec2(104.0, 84.0);
uniform vec3 light = vec3(-0.4, 0.7, 0.59);  // 화면 왼쪽 위의 빛 (옆, 뒤, 보는 쪽)
uniform float seed = 0.0;
uniform float scroll = 0.0;  // 뭉치가 앞 끝에서 뒤로 처진 px
uniform float depth = 400.0; // 꼬리까지 px
uniform float keep = 1.0;    // 0 = 다 흩어짐
uniform float flash = 0.0;
uniform float under = 0.0;   // 1 = 매달린 처마: 밑단이 그늘진다
uniform vec3 crack_x = vec3(0.0);  // 금 셋의 옆 자리 px
uniform vec3 crack = vec3(0.0);    // 금 셋이 벌어진 몫
uniform vec3 drop = vec3(0.0);     // 금 오른쪽이 내려앉은 px (음수 = 왼쪽보다 덜)

float h1(float v) {
	return fract(sin(v) * 43758.5453);
}

vec3 h3(vec2 c) {
	return fract(sin(vec3(dot(c, vec2(12.9898, 78.233)), dot(c, vec2(39.346, 11.135)), dot(c, vec2(73.156, 52.235))) + seed * 37.7) * 43758.5453);
}

// 금 i의 모난 줄 (b = 밑단에서 위로 px).
float zig(float b, float i) {
	float s = b / 44.0;
	float k = floor(s);
	return (mix(h1(k * 3.7 + i * 17.0), h1((k + 1.0) * 3.7 + i * 17.0), s - k) - 0.5) * 62.0;
}

void fragment() {
	vec2 p = UV;
	float gap = 0.0;  // 1 = 금 속
	float lip = 0.0;
	if (under > 0.5) {
		for (int i = 0; i < 3; i++) {
			float w = crack[i] * (13.0 + 3.0 * float(i)) * (1.0 - 0.75 * smoothstep(0.0, 250.0, UV.y));
			float side = UV.x - crack_x[i] - zig(UV.y, float(i));
			p.y += step(0.0, side) * drop[i] * crack[i];
			gap = max(gap, crack[i] * (1.0 - smoothstep(w - 1.0, w + 0.5, abs(side))));
			lip = max(lip, crack[i] * (1.0 - smoothstep(w + 2.0, w + 8.0, abs(side))));
		}
	}
	p.y -= (1.0 - under) * (30.0 + 19.0 * sin(p.x / 137.0 + seed * 40.0) + 11.0 * sin(p.x / 61.0 + seed * 71.0));  // 앞가장자리가 자로 댄 듯 고르지 않게 (완만하게: 가파르면 뭉치가 얼음산처럼 늘어난다)
	vec2 warp = vec2(texture(noise_tex, p / 260.0 + seed).r, texture(noise_tex, p.yx / 240.0 - seed).r) - 0.5;
	vec2 q = p + warp * 26.0 * smoothstep(0.0, 40.0, p.y);
	vec2 u = (q - vec2(0.0, scroll)) / cell;
	vec2 g = floor(u);
	float best = -9.0;
	vec2 bd = vec2(0.0);
	float br = 1.0;
	float bh = 0.0;
	for (int n = 0; n < 9; n++) {
		vec2 c = g + vec2(float(n % 3) - 1.0, float(n / 3) - 1.0);
		vec3 h = h3(c);
		vec2 at = (c + 0.25 + 0.5 * h.xy) * cell + vec2(0.0, scroll);
		float r = cell.y * mix(0.62, 1.0, h.z);
		r = min(r, at.y);                                                       // 앞 끝을 넘지 않는다: 막 태어난 뭉치는 작다
		r *= 1.0 - smoothstep(depth * 0.45, depth, at.y + (h.x - 0.5) * 110.0);  // 꼬리부터 작아진다
		r *= smoothstep(h.y * 0.55, h.y * 0.55 + 0.45, keep);
		if (r < 4.0) {
			continue;
		}
		vec2 d = (q - at) / r;
		float dd = dot(d, d);
		float score = sqrt(max(1.0 - dd, 0.0)) - at.y / cell.y * 0.4;  // 앞의 것이 뒤의 것을 가린다
		if (dd < 1.0 && score > best) {
			best = score;
			bd = d;
			br = r;
			bh = h.z;
		}
	}
	if (under > 0.5 && p.y < 190.0) {  // 처마 밑단 (37): 크기도 처진 만큼도 저마다 다른 덩이가 매달린다 — 자로 그은 줄이 보이지 않게
		float lane = floor(p.x / 58.0);
		for (int n = 0; n < 5; n++) {
			float c = lane + float(n) - 2.0;
			vec3 h = h3(vec2(c, 91.0));
			float r = mix(34.0, 72.0, h.z * h.z) * smoothstep(h.y * 0.55, h.y * 0.55 + 0.45, keep);
			if (r < 4.0) {
				continue;
			}
			vec2 at = vec2((c + 0.2 + 0.6 * h.x) * 58.0, r + 4.0 + 44.0 * h.y * (1.0 - h.z) - (crack.x + crack.y + crack.z) * 7.0 * h.z);  // 금이 벌어질수록 큰 덩이가 더 처진다
			vec2 d = (p + warp * 16.0 - at) / vec2(r, r * (1.0 + 0.25 * h.z));
			float dd = dot(d, d);
			float score = sqrt(max(1.0 - dd, 0.0)) - at.y / cell.y * 0.4 + 0.5;
			if (dd < 1.0 && score > best) {
				best = score;
				bd = d;
				br = r;
				bh = h.z;
			}
		}
	}
	bool on = best > -8.0;
	float hold = smoothstep(26.0 + under * 44.0, 60.0 + under * 40.0, p.y) * (1.0 - smoothstep(depth * 0.4, depth * 0.62, p.y)) * smoothstep(0.75, 0.95, keep);  // 뭉치 사이의 눈
	float rr = length(bd);
	float lam = on ? dot(vec3(bd, sqrt(max(1.0 - rr * rr, 0.0))), light) : 0.05;
	float grain = (texture(noise_tex, p / 150.0 + 0.3).r - 0.5) * 0.55 + (texture(noise_tex, vec2(p.x / 70.0, p.y / 300.0)).r - 0.5) * 0.3;
	float t = lam * mix(1.0, 0.5, under) + grain + under * 0.42;  // 처마눈은 뭉치보다 켜: 구름처럼 동글동글하지 않게
	vec3 col = mix(deep.rgb, body.rgb, smoothstep(-0.4, 0.02, t));
	col = mix(col, core.rgb, smoothstep(0.12, 0.36, t));
	col = mix(col, hot.rgb, smoothstep(0.5, 0.72, t));
	float dark = on ? smoothstep(1.0 - 5.0 / br, 1.0 - 1.5 / br, rr) * smoothstep(0.25, -0.1, lam) * smoothstep(0.35, 0.55, texture(noise_tex, p / 190.0 + 0.61).r) : 0.0;
	col = mix(col, ink.rgb, dark * 0.5);
	col = mix(col, mix(deep.rgb, body.rgb, 0.45), under * (1.0 - smoothstep(4.0, 60.0, p.y + (texture(noise_tex, vec2(p.x / 240.0, 0.2)).r - 0.5) * 60.0)) * 0.7);  // 처마 밑
	col = mix(col, hot.rgb, max(flash * 0.65, lip * 0.8));
	float a = on ? 1.0 - smoothstep(1.0 - 2.0 / br, 1.0, rr) : 0.0;
	a = max(a, hold);
	col = mix(col, mix(ink.rgb, deep.rgb, 0.3), gap);
	COLOR = vec4(col, a * step(-40.0 * under, p.y));
}
