// 영웅 가림 '나' (HeroOcclusion): 영웅 둘레 타원만 적 몸을 붓결 가장자리로 옅게. hole_alpha가 1이면 건너뛴다 (기본, 재질 값 갈래).
// hole_rect: 스프라이트 로컬 px (VERTEX와 같은 공간) — xy 가운데, zw 가로·세로 반지름. 값은 OcclusionData.
// 쓰는 셰이더: vertex()에서 hole_v = VERTEX; fragment() 끝에서 COLOR.a *= hole_keep(hole_v);
uniform vec4 hole_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float hole_alpha = 1.0;
uniform float hole_soft = 0.45;
uniform float hole_grain = 0.3;
varying vec2 hole_v;

float hole_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float hole_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hole_hash(i), hole_hash(i + vec2(1, 0)), f.x), mix(hole_hash(i + vec2(0, 1)), hole_hash(i + vec2(1, 1)), f.x), f.y);
}

float hole_keep(vec2 p) {
	if (hole_alpha >= 1.0) {
		return 1.0;
	}
	vec2 q = (p - hole_rect.xy) / max(hole_rect.zw, vec2(1.0));
	// 붓결: 각도·거리 따라 가장자리를 흔든다 (두 겹 잡음, 천천히 흐름)
	float ang = atan(q.y, q.x);
	float g = hole_noise(vec2(ang * 2.2, TIME * 0.6)) * 0.65 + hole_noise(q * 6.0 + TIME * 0.3) * 0.35;
	float d = length(q) + (g - 0.5) * hole_grain;
	return mix(hole_alpha, 1.0, smoothstep(1.0 - hole_soft, 1.0, d));
}
