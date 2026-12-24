shader_type canvas_item;
// 꿀 줄기 (HoneyStrands): 위에서 붙는 굵은 줄기와 발에 늘어나는 실. UV.x = 가로 0~1, UV.y = 길이 px. 둥근 단면 명암, 잡음 없음.
uniform vec4 hot_col : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform vec4 core_col : source_color = vec4(1.0, 0.75, 0.25, 1.0);
uniform vec4 body_col : source_color = vec4(0.85, 0.5, 0.08, 1.0);
uniform vec4 deep_col : source_color = vec4(0.45, 0.2, 0.02, 1.0);
uniform float t = 0.0;

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float bead = 0.10 * sin(UV.y / 26.0 - t * 17.0); // 흘러내리는 굵기 물결
	float ax = abs(x) / (0.86 + bead);
	float round_k = sqrt(max(1.0 - ax * ax, 0.0));
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.15, 0.8, round_k));
	c = mix(c, core_col.rgb, smoothstep(0.15, 0.65, x) * (1.0 - smoothstep(0.70, 0.95, ax)) * 0.75);
	float sk = (x + 0.42) / 0.13;
	c = mix(c, hot_col.rgb, exp(-sk * sk) * 0.9);
	COLOR = vec4(c, (1.0 - smoothstep(0.92, 1.0, ax)) * mix(0.96, 0.80, round_k * 0.4) * COLOR.a);
}
