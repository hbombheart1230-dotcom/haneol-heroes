shader_type canvas_item;
// 순신 칼바람 물결 획 (37): 한 획 그림(wave_strip) 안의 붓결만 손본다 — 덧그리는 조각 없이.
// 물결 흐름(UV.x)을 따라 길게 끌린 결, 깊은 골은 쪽빛으로·물마루는 더 희게, 마를 때는 결대로 갈라진다(갈필).
// 정점 색: rgb = 밝기, a = 남은 정도 (1 = 온전).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 hair = vec2(0.55, 5.5);  // 결 무늬: 길이 쪽 · 굵기 쪽 배율 (길게 끌린 털 자국)
uniform float hair_k = 0.22;  // 결이 밝기를 가르는 세기
uniform float crest = 0.45;  // 물마루를 희게 올리는 세기
uniform float lift = 0.3;  // 중간 물빛을 올려 어두운 바닥에서도 읽히게
uniform vec4 deep : source_color = vec4(0.10, 0.22, 0.29, 1.0);  // 골의 쪽빛: 먹으로 까매지지 않게 바닥값 (29의 물빛 안)

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float h = texture(noise_tex, UV * hair).r;
	float fine = texture(noise_tex, UV * hair * vec2(1.7, 2.3) + vec2(0.0, 0.37)).r;
	float g = clamp((h * 0.6 + fine * 0.4 - 0.5) * 2.2 + 0.5, 0.0, 1.0);
	float lum = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = t.rgb * COLOR.rgb * (1.0 + lift * smoothstep(0.12, 0.3, lum) * (1.0 - smoothstep(0.45, 0.7, lum)));
	col = max(col, deep.rgb * smoothstep(0.02, 0.22, lum + 0.05));
	col *= 1.0 + crest * smoothstep(0.38, 0.85, lum) * (0.4 + 0.6 * g);
	col *= 1.0 + (g - 0.5) * hair_k * 2.0;
	float life = clamp(COLOR.a, 0.0, 1.0) * 1.12;
	float keep = smoothstep(g * 0.94, g * 0.94 + 0.12, life);
	COLOR = vec4(col, t.a * keep);
}
