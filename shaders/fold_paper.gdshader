shader_type canvas_item;
// 접히는 종이 면 (FoldPaper): 밝기는 마디마다 면의 기울기로 이미 정점 색에 있고, 여기선 종이 결과 물들임, 접힌 선의 그늘을 픽셀마다.
// UV.x = 길이 (한지 결이 되풀이), UV.y = 접힌 선 0 → 가장자리 1. 화면 읽기 없음 (gl_compatibility).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float crease = 0.5;  // 접힌 선 그늘 세기
uniform float fold = 0.0;  // 접힌 정도 0~1: 접힐수록 그늘이 좁고 짙다
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.075, 1.0);

void fragment() {
	float fine = texture(noise_tex, UV * vec2(5.0, 1.6)).r;
	float stain = texture(noise_tex, UV * vec2(0.7, 0.5) + 0.37).r;
	vec3 c = COLOR.rgb * (0.93 + 0.12 * fine) * (0.9 + 0.16 * stain);
	float near = exp(-UV.y * mix(5.0, 16.0, fold));
	c *= 1.0 - crease * near * mix(0.55, 1.0, fold);
	float worn = smoothstep(0.94, 1.0, UV.y + (fine - 0.5) * 0.12);  // 닳은 가장자리에 밴 먹
	c = mix(c, ink.rgb, worn * 0.75);
	COLOR = vec4(c, COLOR.a);
}
