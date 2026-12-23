shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 필살의 접히는 종이 면 (PilsalPaper): 자리와 기울기 밝기, 큰 얼룩은 꼭짓점에서, 픽셀은 종이 결 한 번만 읽는다. 다 불투명이라 섞지 않는다.
// 화면 읽기 없음 (gl_compatibility).

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 paper : source_color = vec4(0.94, 0.9, 0.79, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.075, 1.0);
uniform vec2 light = vec2(-0.45, 0.89);
uniform vec2 shade_back = vec2(0.46, 0.8);  // 기울기 그늘 세기 · 뒷면 밝기
uniform float crease = 0.5;

#include "res://shaders/pilsal_paper.gdshaderinc"

void vertex() {
	float a;
	int side;
	int i;
	vec2 on;
	VERTEX = fold_at(VERTEX, a, side, i, on);
	UV = vec2((on.x + 1.0) * 0.5 * span.z / span.w, on.y);
	vec2 up = vec2(-sin(a) * out_of(side).y, cos(a));  // 면의 기울기 (화면 아래쪽 몫, 높이)
	float lit = 1.0;
	if (up.y < 0.0) {  // 넘어가면 뒷면이 위로 온다
		up = -up;
		lit = (i % 2 == 1) ? shade_back.y : 1.0;
	}
	lit *= 1.0 - shade_back.x * (1.0 - clamp(dot(up, light), 0.0, 1.0));
	float stain = textureLod(noise_tex, UV * vec2(0.7, 0.5) + 0.37, 0.0).r;
	COLOR = vec4(paper.rgb * lit * (0.9 + 0.16 * stain), 1.0);
}

void fragment() {
	float fine = texture(noise_tex, UV * vec2(5.0, 1.6)).r;
	vec3 c = COLOR.rgb * (0.93 + 0.12 * fine);
	c *= 1.0 - crease * 0.82 * exp(-UV.y * 11.6);
	c = mix(c, ink.rgb, smoothstep(0.94, 1.0, UV.y + (fine - 0.5) * 0.12) * 0.75);  // 닳은 가장자리에 밴 먹
	COLOR = vec4(c, 1.0);
}
