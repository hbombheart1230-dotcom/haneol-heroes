shader_type canvas_item;
render_mode blend_mix;
// 사임당 벌레 갈래: 쌓임이 문턱을 넘으면 붙은 벌레 무리의 바깥 가장자리가 은은히 빛난다 (SaPileGlow, 28). 고리·원 없음.
// 벌레 그림을 조금 크게 한 빛깔로 칠해 벌레들 바로 뒤에 깐다: 안쪽은 벌레가 덮고 바깥 테만 새어 나온다.

uniform vec4 tint : source_color = vec4(0.86, 0.62, 1.0, 1.0);

varying float k;

void vertex() {
	k = COLOR.a;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	COLOR = vec4(tint.rgb, a * k);
}
