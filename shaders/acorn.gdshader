shader_type canvas_item;
// 도토리 하나를 픽셀마다 실제로 비춰 그린다 (AcornFall, 12-23 '그림이 아닌 그래픽'): 네모 칸 안에서 몸·깍정이·꼭지 타원체에 보는 줄을 쏘아
// 가장 앞면의 기울기로 빛·그늘·먹 테를 준다. 축이 도는 대로 정말 구른다. 그림 파일 없음, 화면 읽기 없음 (gl_compatibility).
// INSTANCE_CUSTOM.xyz = 축 (꼭지 쪽, 화면 오른쪽·아래·보는 쪽), w = 0 바닥 그늘 · 1 도토리.

uniform vec4 nut : source_color = vec4(0.74, 0.42, 0.11, 1.0);
uniform vec4 cap : source_color = vec4(0.34, 0.22, 0.11, 1.0);
uniform vec4 ink : source_color = vec4(0.06, 0.045, 0.03, 1.0);
uniform vec4 glint : source_color = vec4(1.0, 0.9, 0.62, 1.0);

varying flat vec4 body;

void vertex() {
	body = INSTANCE_CUSTOM;
}

// 축 a, 가운데 c, 반길이 l, 반지름 r인 타원체의 앞면 (z, 없으면 -9). 기울기는 n에.
float hit(vec2 p, vec3 a, vec3 c, float l, float r, out vec3 n) {
	vec2 d = p - c.xy;
	float ir = 1.0 / (r * r);
	float k = 1.0 / (l * l) - ir;
	float s = dot(d, a.xy);
	float A = ir + k * a.z * a.z;
	float B = 2.0 * k * a.z * s;
	float C = dot(d, d) * ir + k * s * s - 1.0;
	float q = B * B - 4.0 * A * C;
	n = vec3(0.0, 0.0, 1.0);
	if (q < 0.0) {
		return -9.0;
	}
	float w = (-B + sqrt(q)) / (2.0 * A);
	vec3 v = vec3(d, w);
	n = normalize(v * ir + a * (k * dot(v, a)));
	return c.z + w;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.5;
	vec4 tint = COLOR;
	if (body.w < 0.5) {  // 바닥 그늘: 납작한 먹 번짐
		float s = 1.0 - smoothstep(0.25, 1.05, length(p * vec2(1.0, 1.9)));
		COLOR = vec4(0.0, 0.0, 0.0, s * tint.a);
	} else {
		vec3 a = normalize(body.xyz);
		vec3 n;
		vec3 m;
		vec3 col = nut.rgb;
		float z = hit(p, a, vec3(0.0), 0.92, 0.62, n);
		float t = hit(p, a, -a * 0.9, 0.17, 0.075, m);  // 뾰족한 끝
		if (t > z) { z = t; n = m; col = cap.rgb; }
		t = hit(p, a, a * 0.9, 0.24, 0.085, m);  // 꼭지
		if (t > z) { z = t; n = m; col = cap.rgb * 0.8; }
		t = hit(p, a, a * 0.36, 0.5, 0.72, m);  // 깍정이: 위쪽만
		vec3 at = vec3(p, t) - a * 0.36;
		float h = dot(at, a);
		if (t > z && h > -0.12) {
			z = t;
			n = m;
			vec3 u = normalize(cross(a, abs(a.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
			float ang = atan(dot(at, cross(a, u)), dot(at, u));
			float row = h * 11.0;
			float scale = abs(sin(ang * 7.0 + floor(row) * 1.57)) * smoothstep(0.0, 0.35, fract(row));  // 비늘 결
			col = cap.rgb * (0.62 + 0.6 * scale);
			col = mix(ink.rgb, col, smoothstep(-0.12, -0.04, h));  // 깍정이 가장자리 먹 줄
		}
		if (z < -8.0) {
			discard;
		}
		vec3 light = normalize(vec3(-0.5, -0.68, 0.62));
		float lit = dot(n, light);
		float wash = mix(0.34, 1.0, smoothstep(-0.35, 0.75, lit));  // 붓 농담: 두 단계로 뭉친다
		wash = mix(wash, floor(wash * 4.0 + 0.5) / 4.0, 0.55);
		col *= wash;
		col = mix(col, glint.rgb, pow(max(reflect(-light, n).z, 0.0), 22.0) * 0.8);
		col = mix(ink.rgb, col, smoothstep(0.16, 0.42, n.z));  // 둘레 먹 테
		COLOR = vec4(col, tint.a);
	}
}
