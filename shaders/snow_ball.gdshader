shader_type canvas_item;
// 눈덩이와 눈 가루 (SnowBalls, 30 갈다합 필살): 눈덩이는 정말로 구른다 — 겉의 잡음을 굴러간 만큼 돌린 공 위에서 읽는다.
// UV: x = 0~1 + 2 × 종류 (0 눈덩이 · 1 가루 · 2 땅 그늘), y = 0~1. COLOR: r = 돈 바퀴, g = 씨, b = 번쩍, a = 남은 몫.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.93, 0.965, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.72, 0.83, 0.95, 1.0);
uniform vec4 deep : source_color = vec4(0.45, 0.58, 0.78, 1.0);
uniform vec4 ink : source_color = vec4(0.1, 0.17, 0.3, 1.0);
uniform vec2 way = vec2(0.0, 1.0);  // 구르는 쪽

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

// 공 겉의 거칢 (돌린 자리).
float skin(vec3 m, float s) {
	float a = texture(noise_tex, m.xy * 0.34 + s * 7.3).r;
	float b = texture(noise_tex, m.zy * 0.34 + s * 3.1 + 0.4).r;
	return mix(a, b, m.x * m.x / max(m.x * m.x + m.z * m.z, 0.001));
}

void fragment() {
	float kind = floor(UV.x * 0.5);
	vec2 p = (UV - vec2(kind * 2.0, 0.0)) * 2.0 - 1.0;
	float s = tone.g;
	float len = max(length(p), 0.0001);
	if (kind > 1.5) {
		float a = (1.0 - smoothstep(0.35, 1.0, len + (texture(noise_tex, p * 0.3 + s).r - 0.5) * 0.4)) * 0.42 * tone.a;
		COLOR = vec4(ink.rgb, a);
	} else {
		float turn = tone.r * TAU;
		float cs = cos(turn);
		float sn = sin(turn);
		vec2 side = vec2(-way.y, way.x);
		vec2 l = vec2(dot(p, way), dot(p, side));
		vec2 lim = l / len;
		float edge_n = skin(vec3(lim.x * cs, lim.y, lim.x * sn), s);
		float lump = kind > 0.5 ? 0.62 + 0.4 * texture(noise_tex, p * 0.35 + s * 5.0).r : 0.8 + 0.2 * smoothstep(0.25, 0.7, edge_n);  // 둘레도 구르며 바뀐다
		float r = len / lump;
		float z = sqrt(max(1.0 - r * r, 0.0));
		vec2 lt = normalize(vec2(-0.45, -0.8));
		vec2 ll = vec2(dot(lt, way), dot(lt, side)) * 0.1;
		vec3 m = vec3(l.x * cs - z * sn, l.y, l.x * sn + z * cs);
		vec3 m2 = vec3((l.x + ll.x) * cs - z * sn, l.y + ll.y, (l.x + ll.x) * sn + z * cs);
		float n = skin(m, s);
		float bump = (n - skin(m2, s)) * (kind > 0.5 ? 1.0 : 2.6);
		float lam = dot(vec3(p / lump, z), normalize(vec3(-0.45, -0.8, 0.62)));
		float t = lam + bump + (n - 0.5) * 0.35;
		vec3 col;
		float a;
		if (kind > 0.5) {
			col = mix(body.rgb, core.rgb, smoothstep(-0.25, 0.3, t));
			col = mix(col, hot.rgb, smoothstep(0.35, 0.7, t));
			float gone = 1.0 - tone.a;
			a = smoothstep(gone, gone + 0.22, (1.0 - r * r) * 0.75 + (n - 0.35) * 0.6) * 0.92 * min(tone.a * 3.0, 1.0);
		} else {
			col = mix(deep.rgb, body.rgb, smoothstep(-0.55, -0.05, t));
			col = mix(col, core.rgb, smoothstep(0.08, 0.34, t));
			col = mix(col, hot.rgb, smoothstep(0.46, 0.7, t));
			float rim = smoothstep(0.86, 0.96, r) * smoothstep(0.2, -0.25, lam);  // 그늘 쪽에만 가는 먹
			col = mix(col, ink.rgb, rim * 0.6);
			a = (1.0 - smoothstep(0.95, 1.0, r)) * min(tone.a * 4.0, 1.0);
		}
		COLOR = vec4(mix(col, hot.rgb, tone.b * 0.7), a);
	}
}
