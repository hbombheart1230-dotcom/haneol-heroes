shader_type canvas_item;
// 구르며 커지는 눈덩이와 그것이 남기는 것 (EventSlide, 35 4군 눈사태). 공 하나를 띄우는 대신: 울퉁불퉁하게 뭉친 덩이가 굴러간 만큼 돌고,
// 앞에서 눈이 두 갈래로 갈라지고, 지나간 데는 점점 넓어지는 고랑이 파이고, 부딪히면 낮은 눈안개가 깔린다. 한 그물, 그리기 한 번 (SnowRollMesh).
// UV: x = 0~1 + 2 × 종류 (0 덩이 · 1 갈라지는 눈발 · 2 고랑 · 3 눈안개 · 4 땅 그늘), y.
// COLOR: 덩이 (돈 바퀴, 씨, 둥근 몫, 남은 몫) · 눈발 (흐른 몫, 씨, -, 세기) · 고랑 (삭은 몫, 씨, -, 세기) · 안개 (지난 몫, 씨, -, 진하기) · 그늘 (-, 씨, -, 진하기).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.93, 0.965, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.72, 0.83, 0.95, 1.0);
uniform vec4 deep : source_color = vec4(0.45, 0.58, 0.78, 1.0);
uniform vec4 ink : source_color = vec4(0.1, 0.17, 0.3, 1.0);
uniform vec4 soil : source_color = vec4(0.42, 0.31, 0.22, 1.0);  // 고랑 바닥에 드러난 젖은 땅

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

float soft(vec2 p) {
	return smoothstep(0.26, 0.74, texture(noise_tex, p).r);
}

// 뭉친 눈의 높낮이 (덩이에 붙은 자리에서 읽어 덩이와 같이 돈다). x = 큰 굴곡, y = 잔 결.
vec2 lumps(vec3 m, float s) {
	float w = m.x * m.x / max(m.x * m.x + m.z * m.z, 0.001);
	float big = mix(soft(m.xy * 0.13 + s * 7.3), soft(m.zy * 0.13 + s * 3.1 + 0.4), w);
	float fine = mix(soft(m.xy * 0.42 + s * 5.7), soft(m.zy * 0.42 + s * 2.3 + 0.7), w);
	return vec2(big, fine);
}

void fragment() {
	float kind = floor(UV.x * 0.5);
	vec2 uv = UV - vec2(kind * 2.0, 0.0);
	vec2 p = uv * 2.0 - 1.0;
	float s = tone.g;
	vec3 c = core.rgb;
	float a = 0.0;
	if (kind < 0.5) {  // 덩이: 아래로 구른다 (도는 축 = 가로)
		float turn = tone.r * TAU;
		float cs = cos(turn);
		float sn = sin(turn);
		float len = max(length(p), 0.0001);
		vec2 lim = p / len;
		vec2 le = lumps(vec3(lim.y * cs, lim.x, lim.y * sn), s);
		float edge = mix(0.56, 0.7, tone.b) + mix(0.42, 0.29, tone.b) * (0.75 * le.x + 0.25 * le.y);  // 둘레도 돌면서 불룩불룩 바뀐다
		float r = len / edge;
		float z = sqrt(max(1.0 - r * r, 0.0));
		vec2 q = p / edge;
		vec3 m = vec3(q.y * cs - z * sn, q.x, q.y * sn + z * cs);
		vec2 lt = vec2(-0.045, -0.085);
		vec3 m2 = vec3((q.y + lt.y) * cs - z * sn, q.x + lt.x, (q.y + lt.y) * sn + z * cs);
		vec2 h = lumps(m, s);
		vec2 h2 = lumps(m2, s);
		float bump = (h.x - h2.x) * 2.4 + (h.y - h2.y) * 1.1;
		float lam = dot(vec3(q, z), normalize(vec3(-0.42, -0.78, 0.55)));
		float t = lam * 0.85 + bump + (h.y - 0.5) * 0.22;
		float fold = 1.0 - smoothstep(0.0, 0.1, abs(h.x - 0.46));  // 말려 붙은 눈 켜의 틈
		t -= fold * 0.42 * (0.4 + 0.6 * h.y);
		c = mix(deep.rgb, body.rgb, smoothstep(-0.5, -0.05, t));
		c = mix(c, core.rgb, smoothstep(0.08, 0.3, t));
		c = mix(c, hot.rgb, smoothstep(0.42, 0.62, t));
		float under = smoothstep(0.25, 0.95, q.y) * smoothstep(0.55, 1.0, r);
		c = mix(c, mix(deep.rgb, ink.rgb, 0.35), under * 0.55);
		a = (1.0 - smoothstep(0.9, 1.0, r + 0.1 * (h.y - 0.5))) * smoothstep(0.0, 0.25, tone.a);
	} else if (kind < 1.5) {  // 앞에서 갈라져 뒤로 말리는 눈발: y 0 = 덩이 앞, 1 = 꼬리 · x = 0 안쪽 1 바깥
		float u = uv.y;
		float strand = soft(vec2(uv.x * 0.3 + s * 5.0, u * 0.5 - tone.r * 1.1 + s * 3.0));
		float grain = soft(vec2(uv.x * 0.9 + s * 9.0, u * 1.5 - tone.r * 2.3));
		float lip = smoothstep(0.0, 0.18, uv.x) * (1.0 - smoothstep(0.5 + 0.4 * strand, 0.72 + 0.4 * strand, uv.x));
		float dry = u * 1.05 + (1.0 - tone.a) * 0.6;
		a = lip * smoothstep(dry - 0.3, dry + 0.05, 0.25 + strand * 0.55 + grain * 0.35) * min(tone.a * 2.0, 1.0);
		a *= smoothstep(0.3, 0.55, strand * 0.55 + grain * 0.5) * smoothstep(0.0, 0.16, u);  // 이어진 고리가 아니라 끊긴 혀
		float lit = 0.75 + 0.5 * (strand - 0.5) - 0.45 * uv.x * u + 0.2 * (grain - 0.5);
		c = mix(body.rgb, core.rgb, smoothstep(0.2, 0.5, lit));
		c = mix(c, hot.rgb, smoothstep(0.55, 0.75, lit));
	} else if (kind < 2.5) {  // 고랑: x 가로, y 길이 (100px = 1)
		float v = p.x;
		float wob = soft(vec2(uv.y * 0.42 + s * 3.0, 0.2 + step(0.0, v) * 0.5));
		float scrape = soft(vec2(v * 0.35 + s * 7.0, uv.y * 0.22 + s));
		float crumb = soft(vec2(v * 0.9 + s * 2.0, uv.y * 1.3 + s * 5.0));
		float rim = 0.7 - 0.16 * wob;
		float av = abs(v);
		float in_k = 1.0 - smoothstep(rim - 0.12, rim, av);
		float wall = smoothstep(0.15, 0.95, -v / rim) * in_k;  // 빛(왼쪽 위)을 등진 왼벽이 그늘진다
		float shade = in_k * (0.34 + 0.5 * wall + 0.5 * (scrape - 0.5));
		float left_snow = smoothstep(0.52, 0.72, scrape * 0.55 + crumb * 0.5) * (1.0 - 0.6 * wall);  // 긁히고 남은 눈
		c = mix(soil.rgb * 1.25, soil.rgb * 0.62, smoothstep(0.3, 0.85, shade));
		c = mix(c, body.rgb, left_snow * 0.85);
		float bank = smoothstep(rim - 0.06, rim + 0.08, av) * (1.0 - smoothstep(0.72 + 0.24 * crumb, 0.8 + 0.26 * crumb, av));  // 밀려 올라간 둑
		c = mix(c, v > 0.0 ? hot.rgb : mix(core.rgb, body.rgb, 0.35), bank);
		a = max(in_k * mix(0.72, 0.94, left_snow), bank) * tone.a * (1.0 - smoothstep(0.0, 1.0, tone.r * 1.5 - 0.5 * scrape));
	} else if (kind < 3.5) {  // 눈안개: 낮고 넓게, 아래는 고르고 위는 뭉게
		float n1 = soft(p * vec2(0.2, 0.17) + vec2(s * 7.0 - tone.r * 0.05, s * 3.0 + tone.r * 0.12));
		float n2 = soft(p * vec2(0.5, 0.42) + vec2(s * 4.0, s * 8.0 + tone.r * 0.2));
		float d = length(p * vec2(1.0, p.y > 0.0 ? 1.25 : 1.0));
		float f = (1.0 - d) * 1.25 + (n1 - 0.5) * 0.9 + (n2 - 0.5) * 0.3;
		float gone = tone.r * tone.r * 0.85;
		a = smoothstep(gone + 0.05, gone + 0.5, f) * (1.0 - smoothstep(0.8, 1.0, d)) * tone.a;
		float lit = n1 * 0.6 + n2 * 0.25 - p.y * 0.35 - p.x * 0.12;
		c = mix(body.rgb, core.rgb, smoothstep(0.0, 0.3, lit));
		c = mix(c, hot.rgb, smoothstep(0.32, 0.62, lit));
	} else {
		float d = length(p) + (texture(noise_tex, p * 0.3 + s).r - 0.5) * 0.3;
		a = (1.0 - smoothstep(0.3, 1.0, d)) * 0.5 * tone.a;
		c = mix(ink.rgb, deep.rgb, 0.25);
	}
	COLOR = vec4(c, a);
}
