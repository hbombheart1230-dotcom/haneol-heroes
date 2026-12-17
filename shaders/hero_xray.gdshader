shader_type canvas_item;
// 영웅 가림 '가' (HeroOcclusion): 큰 적 몸에 가린 영웅을 실루엣으로 비춘다. 적 스프라이트 아이로 그려지고, 적의 지금 칸 텍스처를
// 직접 읽어 적 몸이 있는 곳에만 보인다 (clip_children은 적 셰이더(테두리·먹 윤곽)를 꺼 버려 안 씀, 12-17 시안 1차).
// 채움 = 영웅 색과 한지색 섞기, 가장자리 = 붓 윤곽(안쪽 띠, 자리마다 두께가 흔들림). 값은 OcclusionData.

uniform vec4 fill : source_color = vec4(0.93, 0.89, 0.8, 1.0);
uniform float fill_mix = 0.35;
uniform float body_alpha = 0.6;
uniform float edge_px = 3.0;
uniform vec4 edge : source_color = vec4(0.95, 0.92, 0.84, 0.95);
// 가면: 적 칸 텍스처(아틀라스 통째)와, 이 그림 로컬 → 적 로컬 변환(열 x·y·원점), 적 로컬의 칸 사각형, 아틀라스 안 UV 사각형, 좌우 뒤집기.
uniform sampler2D mask_tex : filter_linear;
uniform vec2 mask_x = vec2(1.0, 0.0);
uniform vec2 mask_y = vec2(0.0, 1.0);
uniform vec2 mask_o = vec2(0.0);
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 mask_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float mask_flip = 0.0;
varying vec2 mask_p;

float xh(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	mask_p = mask_x * VERTEX.x + mask_y * VERTEX.y + mask_o;
}

void fragment() {
	vec2 f = (mask_p - mask_rect.xy) / mask_rect.zw;
	f.x = mix(f.x, 1.0 - f.x, mask_flip);
	float inside = step(0.0, f.x) * step(0.0, f.y) * step(f.x, 1.0) * step(f.y, 1.0);
	float m = texture(mask_tex, mask_uv.xy + f * mask_uv.zw).a * inside;
	vec4 tex = texture(TEXTURE, UV);
	// 붓결: 윤곽 두께를 자리마다 0.6~1.4배로
	float w = edge_px * (0.6 + 0.8 * xh(floor(UV / TEXTURE_PIXEL_SIZE / 6.0)));
	vec2 o = TEXTURE_PIXEL_SIZE * w;
	float n = texture(TEXTURE, UV + vec2(o.x, 0.0)).a + texture(TEXTURE, UV - vec2(o.x, 0.0)).a
		+ texture(TEXTURE, UV + vec2(0.0, o.y)).a + texture(TEXTURE, UV - vec2(0.0, o.y)).a
		+ texture(TEXTURE, UV + o * 0.7071).a + texture(TEXTURE, UV - o * 0.7071).a
		+ texture(TEXTURE, UV + vec2(o.x, -o.y) * 0.7071).a + texture(TEXTURE, UV + vec2(-o.x, o.y) * 0.7071).a;
	float body = step(0.5, tex.a);
	float band = clamp(body * (1.0 - n / 8.0) * 2.0, 0.0, 1.0);  // 몸 안쪽 가장자리 띠
	vec4 col = vec4(mix(tex.rgb, fill.rgb, fill_mix), body * body_alpha);
	COLOR = mix(col, vec4(edge.rgb, edge.a * body), band);
	COLOR.a *= m;
}
