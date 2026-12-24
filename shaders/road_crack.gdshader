shader_type canvas_item;
render_mode blend_premul_alpha;
// 길게 달리며 갈라지는 얼음 금 (RoadFx, 이만주 먼 돌진 30): 이만주 칼 베기의 금과 같은 말. 가운데 금이 앞으로 달리고 마디마다 가지가 띠 끝까지 뻗는다.
// 양옆 조각은 금이 지나간 뒤 차례로 솟았다가 면마다 갈라져 부서진다.
// 네모: UV = px 자리 (y = 0이 띠 가운데). 조각: UV.x <= -10 (RoadFx._shard).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size_px = vec2(600.0, 110.0);
uniform float age = 0.0;
uniform float run = 0.2;
uniform float life = 0.62;
uniform float seed = 0.0;
uniform vec2 up = vec2(0.0, -1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.5, 0.8, 0.9, 1.0);
uniform vec4 deep : source_color = vec4(0.2, 0.5, 0.6, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.16, 0.22, 1.0);

const float CELL = 58.0;

varying vec2 px;
varying flat float face;
varying flat float gone;
varying flat vec4 tone;

float h1(float v) {
	return fract(sin(v) * 43758.5453);
}

void vertex() {
	px = UV;
	face = 0.0;
	gone = 0.0;
	tone = COLOR;
	if (UV.x < -9.5) {
		face = floor(-UV.x - 10.0 + 0.5) + 1.0;
		float t = age - 0.02 - UV.y * run;             // 금이 이 자리를 지난 뒤
		float stay = 0.12 + 0.05 * COLOR.g;
		float grow = t <= 0.0 ? 0.0 : min(t / 0.05, 1.0) * (1.0 + 0.2 * sin(clamp((t - 0.05) / 0.09, 0.0, 1.0) * PI));
		float b = max(t - stay, 0.0);                  // 부서진 뒤
		gone = clamp(b / 0.2, 0.0, 1.0);
		float a = COLOR.r * TAU;
		VERTEX += up * COLOR.a * 100.0 * grow * (1.0 - 0.75 * gone);
		VERTEX += (vec2(cos(a), sin(a)) * (60.0 + 90.0 * COLOR.b) + up * 70.0) * b - up * 420.0 * b * b;
		if (t <= 0.0 || gone >= 1.0) {
			VERTEX = vec2(0.0);
		}
	}
}

float node(float i, float s, float half_w) {
	return (h1(i * 12.99 + s * 78.2) - 0.5) * 0.42 * half_w;
}

// 금 한 줄을 세 겹 (먹·깊은 빛·흰 심)의 진하기로.
vec3 vein(float off, float w) {
	return w < 0.5 ? vec3(0.0) : vec3(1.0 - smoothstep(w * 0.5, w * 0.62 + 0.8, off), 1.0 - smoothstep(w * 0.38, w * 0.5 + 0.8, off), 1.0 - smoothstep(w * 0.1, w * 0.24 + 0.8, off));
}

void fragment() {
	if (face > 0.5) {
		vec3 c = face < 1.5 ? ink.rgb : (face < 2.5 ? mix(deep.rgb, body.rgb, 0.25 + 0.35 * tone.g) : mix(core.rgb, hot.rgb, tone.g));
		float a = 1.0 - gone * gone;
		COLOR = vec4(c * a, a);
	} else {
		float lanes = max(floor(size_px.y / 150.0 + 0.5), 1.0);  // 넓은 띠는 금 두 줄로
		float lane_w = size_px.y / lanes;
		float li = clamp(floor((px.y + size_px.y * 0.5) / lane_w), 0.0, lanes - 1.0);
		float y = px.y + size_px.y * 0.5 - (li + 0.5) * lane_w;
		float half_w = lane_w * 0.5;
		float sd = seed + li * 3.7;
		float s = px.x / size_px.x;
		float head = 1.05 * (1.0 - pow(1.0 - min(age / run, 1.0), 1.6));
		float k = floor(px.x / CELL);
		float dead = smoothstep(life * 0.5, life * 0.96, age - s * 0.1 + 0.05);  // 지나온 쪽부터 아문다
		bool bare = dead >= 1.0 || px.x > head * size_px.x + CELL * 3.0;  // 아직 안 왔거나 다 아문 자리는 셈하지 않는다 (폰)
		float y0 = node(k, sd, half_w);
		float y1 = node(k + 1.0, sd, half_w);
		float tilt = (y1 - y0) / CELL;
		float w = 11.0 * (0.65 + 0.5 * h1(k * 3.1 + sd)) * clamp((head - s) * 9.0, 0.0, 1.0) * smoothstep(0.0, 0.03, 1.0 - s);
		vec3 best = vein(abs(y - y0 - tilt * (px.x - k * CELL)) / sqrt(1.0 + tilt * tilt), w);
		for (int q = 0; q < 4 && !bare; q++) {
			float j = k - float(q);
			if (j < 0.0 || j * CELL > head * size_px.x) {
				continue;
			}
			float yy = node(j, sd, half_w);
			float side = y > yy ? 1.0 : -1.0;
			float r1 = h1(j * 12.99 + side * 5.0 + sd * 11.1);
			float r2 = h1(j * 39.3 + side * 3.0 + sd * 7.7);
			float r3 = h1(j * 73.1 + side + sd * 3.3);
			float d = (y - yy) * side;
			float born = clamp((head - j * CELL / size_px.x) * 7.0, 0.0, 1.0);  // 가지는 마디에서 자란다
			float reach = (half_w - side * yy) * (0.62 + 0.38 * r1) * step(0.22, r3) * born;
			float knee = reach * (0.35 + 0.25 * r2);
			float k1 = 0.35 + 0.7 * r2;
			float k2 = k1 * 1.7 + 0.7;
			float off = d < knee ? k1 * d : k1 * knee + k2 * (d - knee);
			float now = d < knee ? k1 : k2;
			float bw = 6.5 * (1.0 - clamp(d / max(reach, 1.0), 0.0, 1.0)) + 0.8;
			best = max(best, vein(abs(px.x - j * CELL - off) / sqrt(1.0 + now * now), bw) * step(d, reach) * step(1.0, reach));
		}
		vec3 c = mix(mix(ink.rgb, deep.rgb, best.y), hot.rgb, best.z);
		float a = best.x * (1.0 - dead);
		COLOR = vec4(c * a, a);
	}
}
