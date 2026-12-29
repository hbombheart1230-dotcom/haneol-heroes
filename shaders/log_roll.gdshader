shader_type canvas_item;
// 구르는 통나무 하나 (LogRollFx, 37 '그림이 아닌 그래픽'): 둥근 몸의 기울기로 빛·그늘을 주고, 껍질 결은 먹 잡음을 몸에 둘러 구른 만큼 돈다.
// 화면 아래쪽 끝에는 베인 면과 나이테. 그림 파일 없음, 화면 읽기 없음 (gl_compatibility). UV = 반지름의 배수, COLOR.r 0 = 바닥 그늘.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 bark : source_color = vec4(0.43, 0.27, 0.15, 1.0);
uniform vec4 wood : source_color = vec4(0.93, 0.75, 0.48, 1.0);
uniform vec4 ink : source_color = vec4(0.07, 0.05, 0.035, 1.0);
uniform float half_len = 1.6;
uniform float roll = 0.0;
uniform vec2 axis = vec2(0.0, 1.0);

void fragment() {
	vec2 p = UV;
	vec4 tint = COLOR;
	if (tint.r < 0.5) {  // 그늘: 끝이 풀린 먹 번짐
		vec2 q = vec2(max(abs(p.x) - half_len + 0.35, 0.0), p.y);
		COLOR = vec4(0.0, 0.0, 0.0, tint.a * (1.0 - smoothstep(0.55, 1.15, length(q))));
	} else {
		vec2 side = vec2(axis.y, -axis.x);
		float low = axis.y >= 0.0 ? 1.0 : -1.0;  // 베인 면이 보이는 끝 = 화면 아래쪽
		float open = 0.16 + 0.34 * abs(axis.y);  // 축이 서 있을수록 베인 면이 넓게
		float rough = (texture(noise_tex, vec2(p.y * 0.21, 0.37)).r - 0.5) * 0.14;
		float edge = 1.0 + rough * 0.7;
		float y = p.y / edge;
		float cx = low * (half_len - open);
		vec2 cap = vec2((p.x - cx) / open, y);
		float face = length(cap);
		float back = -low * p.x - half_len - rough + open * (1.0 - sqrt(max(1.0 - y * y, 0.0)));  // 먼 끝은 둥글게
		bool on_body = abs(y) < 1.0 && low * (p.x - cx) < 0.0 && back < 0.0;
		vec3 col;
		float rim;
		if (face < 1.0) {
			float grain = texture(noise_tex, cap * 0.13 + 0.5).r;
			float ring = 0.5 + 0.5 * sin((face + grain * 0.16) * 21.0);
			col = mix(wood.rgb * 0.62, wood.rgb, smoothstep(0.1, 0.6, ring));
			col = mix(bark.rgb * 0.75, col, 1.0 - smoothstep(0.8, 0.9, face));
			rim = 1.0 - smoothstep(0.93, 1.0, face);
		} else if (on_body) {
			float z = sqrt(max(1.0 - y * y, 0.0));
			float ang = asin(clamp(y, -1.0, 1.0)) - roll;
			float n1 = texture(noise_tex, vec2(p.x * 0.055, ang * 0.32)).r;
			float n2 = texture(noise_tex, vec2(p.x * 0.16 + 0.3, ang * 0.75)).r;
			float crack = smoothstep(0.5, 0.36, n1 * 0.6 + n2 * 0.4);
			vec3 n = vec3(side * y, z);
			float lit = smoothstep(-0.3, 0.95, dot(n, normalize(vec3(-0.45, -0.7, 0.6))));
			lit = mix(lit, floor(lit * 4.0 + 0.5) / 4.0, 0.5);  // 붓 농담
			col = mix(bark.rgb * 1.55, bark.rgb * 0.8, n2) * mix(0.42, 1.25, lit);
			col = mix(col, ink.rgb, crack * 0.85);
			float bare = smoothstep(0.62, 0.68, n1) * 0.75;  // 껍질이 벗겨진 속살
			col = mix(col, wood.rgb * mix(0.5, 1.0, lit), bare);
			rim = (1.0 - smoothstep(0.86, 0.98, abs(y))) * smoothstep(0.0, 0.1, -back);
		} else {
			discard;
		}
		COLOR = vec4(mix(ink.rgb, col, rim), tint.a);
	}
}
