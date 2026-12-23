shader_type canvas_item;
render_mode unshaded;
// 밧줄 한 줄 (12-23 사용자 "밧줄 완전 구려" → 그림 없이): 띠 그물의 UV.x = 줄을 따라간 길이(px), UV.y = 가로 0~1.
// 굵기 고른 삼줄 + 먹 테 + 비스듬한 꼬임 붓결. 색 = 꼭짓점 색 (검정 = 바닥 그림자). UV.x < -1 이면 흙먼지 한 덩이 (UV = -2 - 가로, 세로).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hemp : source_color = vec4(0.80, 0.69, 0.50, 1.0);
uniform vec4 pale : source_color = vec4(0.97, 0.91, 0.76, 1.0);
uniform vec4 groove : source_color = vec4(0.27, 0.17, 0.10, 1.0);
uniform vec4 ink : source_color = vec4(0.07, 0.045, 0.035, 1.0);
uniform float ply_px = 15.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	if (UV.x < -1.0) {
		vec2 p = vec2(-UV.x - 2.0, UV.y);
		float d = length(p - 0.5) * 2.0;
		float g = texture(noise_tex, p * 0.35 + tint.rg).r;
		COLOR = vec4(tint.rgb, tint.a * smoothstep(1.0, 0.25, d + (g - 0.5) * 1.3));
	} else {
		float v = UV.y * 2.0 - 1.0;
		float av = abs(v);
		float rough = texture(noise_tex, vec2(UV.x * 0.021, 0.3 + v * 0.05)).r - 0.5;
		float hair = texture(noise_tex, vec2(UV.x * 0.09, v * 0.4)).r - 0.5;
		float body = 1.0 - smoothstep(0.60, 0.70, av + hair * 0.10);
		float edge = 1.0 - smoothstep(0.84, 0.98, av + rough * 0.22 + hair * 0.12);
		float ply = fract(UV.x / ply_px + v * 0.62 + v * av * 0.25);  // 가닥이 비스듬히 넘어간다
		float grain = texture(noise_tex, vec2(UV.x * 0.05 + v * 0.35, v * 0.9 + UV.x * 0.012)).r;
		float cut = 1.0 - smoothstep(0.06, 0.20, min(ply, 1.0 - ply) + (grain - 0.5) * 0.10);
		float lit = smoothstep(0.24, 0.40, ply) * (1.0 - smoothstep(0.50, 0.72, ply)) * smoothstep(0.55, -0.35, v);
		vec3 c = mix(hemp.rgb, groove.rgb, smoothstep(0.05, 0.75, v) * 0.45);
		c = mix(c, pale.rgb, lit * smoothstep(0.32, 0.55, grain));
		c = mix(c, groove.rgb, cut * 0.9);
		c = mix(ink.rgb, c, body);
		COLOR = vec4(c * tint.rgb, edge * tint.a);
	}
}
