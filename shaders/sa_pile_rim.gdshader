shader_type canvas_item;
render_mode blend_mix;
// 사임당 벌레 갈래: 쌓임이 문턱을 넘으면 붙은 벌레의 가장자리만 은은히 빛난다 (SaPileGlow, 28). 고리·원 없음.
// 벌레 그림을 grow배 크게 그리되, 원래 벌레가 차지하는 자리는 비운다 (벌레는 그대로 보임).

uniform float grow = 1.24;
uniform vec4 tint : source_color = vec4(0.8, 0.5, 1.0, 1.0);

varying float k;

void vertex() {
	k = COLOR.a;
}

void fragment() {
	float big = texture(TEXTURE, UV).a;
	vec2 q = (UV - vec2(0.5)) * grow + vec2(0.5);
	float own = (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) ? 0.0 : texture(TEXTURE, q).a;
	COLOR = vec4(mix(tint.rgb, vec3(1.0), 0.25 * big), big * (1.0 - own) * k);
}
