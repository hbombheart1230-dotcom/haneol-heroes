shader_type canvas_item;
// 영웅 가림 붓 윤곽 (HeroOcclusion, 사용자 12-18 '가림효과는 붓윤곽만'): 큰 적 몸에 가린 영웅의 가장자리 가운데
// 머리·무기(몸 가운데 줄에서 멀리 나간 곳)·나아가는 쪽만 한지색 끊긴 붓획으로 남긴다. 채움 없음 (적은 불투명 그대로).
// 적 스프라이트 아이로 그려지고 적의 지금 칸 텍스처를 직접 읽어 적 몸이 있는 곳에만 보인다 (clip_children은 적 셰이더를 꺼 버려 안 씀).
// 값은 OcclusionData (HeroOcclusion이 넣는다). 자리 값(feet·body_h·front)은 이 그림의 로컬 px.

uniform vec4 edge : source_color = vec4(0.95, 0.92, 0.84, 0.95);
uniform float edge_px = 3.0;
uniform vec2 feet = vec2(0.0, 100.0);
uniform float body_h = 160.0;
uniform vec2 front = vec2(1.0, 0.0);
uniform float head_from = 0.72;
uniform float weapon_reach = 0.2;
uniform float front_dot = 0.35;
uniform float dash_px = 11.0;
uniform float dash_on = 0.6;
uniform float head_dash_on = 0.9;
// 가면: 적 칸 텍스처(아틀라스 통째)와, 이 그림 로컬 → 적 로컬 변환(열 x·y·원점), 적 로컬의 칸 사각형, 아틀라스 안 UV 사각형, 좌우 뒤집기.
uniform sampler2D mask_tex : filter_linear;
uniform vec2 mask_x = vec2(1.0, 0.0);
uniform vec2 mask_y = vec2(0.0, 1.0);
uniform vec2 mask_o = vec2(0.0);
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 mask_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float mask_flip = 0.0;
varying vec2 mask_p;
varying vec2 local_v;

float xh(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float xn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(xh(i), xh(i + vec2(1, 0)), f.x), mix(xh(i + vec2(0, 1)), xh(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	local_v = VERTEX;
	mask_p = mask_x * VERTEX.x + mask_y * VERTEX.y + mask_o;
}

void fragment() {
	vec2 f = (mask_p - mask_rect.xy) / mask_rect.zw;
	f.x = mix(f.x, 1.0 - f.x, mask_flip);
	float inside = step(0.0, f.x) * step(0.0, f.y) * step(f.x, 1.0) * step(f.y, 1.0);
	float m = texture(mask_tex, mask_uv.xy + f * mask_uv.zw).a * inside;
	vec4 tex = texture(TEXTURE, UV);
	// 몸 안쪽 가장자리 띠 (붓결: 두께를 자리마다 0.6~1.4배로)
	float w = edge_px * (0.6 + 0.8 * xh(floor(UV / TEXTURE_PIXEL_SIZE / 6.0)));
	vec2 o = TEXTURE_PIXEL_SIZE * w;
	float n = texture(TEXTURE, UV + vec2(o.x, 0.0)).a + texture(TEXTURE, UV - vec2(o.x, 0.0)).a
		+ texture(TEXTURE, UV + vec2(0.0, o.y)).a + texture(TEXTURE, UV - vec2(0.0, o.y)).a
		+ texture(TEXTURE, UV + o * 0.7071).a + texture(TEXTURE, UV - o * 0.7071).a
		+ texture(TEXTURE, UV + vec2(o.x, -o.y) * 0.7071).a + texture(TEXTURE, UV + vec2(-o.x, o.y) * 0.7071).a;
	float band = clamp(step(0.5, tex.a) * (1.0 - n / 8.0) * 2.0, 0.0, 1.0);
	// 어디를 남기나: 머리 · 무기(옆으로 멀리) · 나아가는 쪽
	vec2 rel = local_v - feet;
	float h = -rel.y / max(body_h, 1.0);
	float head = smoothstep(head_from - 0.04, head_from + 0.04, h);
	float weapon = smoothstep(weapon_reach, weapon_reach + 0.06, abs(rel.x) / max(body_h, 1.0));
	vec2 c = feet + vec2(0.0, -0.5 * body_h);
	float fr = dot(normalize(local_v - c + vec2(1e-3)), front);
	float ahead = smoothstep(front_dot, front_dot + 0.2, fr);
	float keep = max(head, max(weapon, ahead));
	// 끊긴 붓획: 잡음 토막
	float on = mix(dash_on, max(dash_on, head_dash_on), head);  // 머리는 덜 끊는다
	float dash = smoothstep(1.0 - on - 0.08, 1.0 - on + 0.08, xn(local_v / max(dash_px, 1.0)));
	COLOR = vec4(edge.rgb, edge.a * band * keep * dash * m);
}
