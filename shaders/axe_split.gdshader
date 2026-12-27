shader_type canvas_item;
render_mode unshaded;
// 도끼가 가른 금과 돌 (AxeSplitFx, 33). UV.x = 가장자리 몫 (0 = 속, 1 = 바깥 끝): 바깥은 갈필로 갈라져 끊긴다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 along = vec2(1.0, 0.0);  // 갈필 결의 방향

varying vec2 grain;

void vertex() {
	grain = vec2(dot(VERTEX, along) * 0.006, dot(VERTEX, vec2(-along.y, along.x)) * 0.055);
}

void fragment() {
	float n = texture(noise_tex, grain).r;
	float a = COLOR.a;
	if (UV.x > 0.001) {
		a *= 1.0 - smoothstep(-0.08, 0.08, UV.x - 0.25 - (n - 0.25) * 1.5);
	}
	COLOR = vec4(COLOR.rgb * (0.9 + 0.2 * n), a);
}
