shader_type spatial;
// 굽기 포인트 색 (AccentPart): 꼭짓점 COLOR.r이 1인 부분만 포인트 색으로, 나머지는 원래 텍스처 그대로.
// 원래 밝기를 조금 남겨 입체감(빛·그림자)이 그대로 얹힌다.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 accent : source_color = vec4(0.25, 0.38, 1.0, 1.0);
uniform float accent_mix = 0.85;

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.4) {
		discard;
	}
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	vec3 painted = accent.rgb * (0.55 + 0.8 * l);
	ALBEDO = mix(t.rgb, painted, clamp(COLOR.r, 0.0, 1.0) * accent_mix);
	ROUGHNESS = 0.5;
	SPECULAR = 0.5;
}
