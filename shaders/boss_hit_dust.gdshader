shader_type canvas_item;
render_mode unshaded;
// 맞는 순간 밀려나는 먼지 한 뭉치 (BossHitFx, 30). UV.x = -2 - 가로, UV.y = 세로 (RopeStrand.puff의 네모 그대로).
// 밧줄의 잔먼지 식을 크게 쓰면 잡음이 네모 끝까지 번져 상자 모서리가 보였다 → 끝은 늘 네모 안에서 0으로 (안쪽 원 마스크).

uniform sampler2D noise_tex : repeat_enable, filter_linear;

varying vec4 tint;
varying flat vec2 shift;

void vertex() {
	tint = COLOR;
	shift = fract(vec2(float(VERTEX_ID / 4) * 0.37, float(VERTEX_ID / 4) * 0.61));  // 뭉치마다 다른 결
}

void fragment() {
	vec2 p = vec2(-UV.x - 2.0, UV.y) - 0.5;
	float d = length(p) * 2.0;
	float big = texture(noise_tex, p * 0.42 + shift).r;
	float fine = texture(noise_tex, p * 1.1 + shift.yx).r;
	float body = 1.0 - smoothstep(0.25, 0.95, d + (0.5 - big) * 0.75 + (0.5 - fine) * 0.3);
	float a = body * (1.0 - smoothstep(0.62, 0.98, d));
	COLOR = vec4(tint.rgb * (0.88 + 0.24 * big), tint.a * a);
}
