shader_type spatial;
// 부푸는 배 (Live3DBelly, 27 오이당 배 튕기기): 배 둘레의 살을 공 겉면까지 밀어낸다 — 제 그림(흰 뱃가죽·갑옷)이 그대로 팽팽해진다.
// 정점은 뼈대가 움직인 뒤의 자리(뼈대 단위)로 들어온다. puff 0 = 원래 재질과 같다.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float rough = 0.6;
uniform float spec = 0.5;
uniform float puff = 0.0;
uniform vec3 mid = vec3(0.0);     // 배 가운데
uniform vec3 front = vec3(0.0, 0.0, 1.0);
uniform float ball = 1.0;         // 다 부푼 반지름

varying float skin;  // 부푼 살인 정도
varying float low;   // 공의 아래쪽

void vertex() {
	vec3 off = VERTEX - mid;
	float r = length(off);
	vec3 dir = off / max(r, 0.0001);
	float size = ball * puff;
	float w = smoothstep(-0.45, 0.25, dot(dir, front)) * (1.0 - smoothstep(size * 0.95, size * 1.35, r)) * smoothstep(0.0, 0.25, puff);
	VERTEX = mid + dir * mix(r, max(r, size), w);
	NORMAL = normalize(mix(NORMAL, dir, w * 0.7));
	skin = w * smoothstep(0.1, 0.6, puff);
	low = 0.5 - 0.5 * dir.y;
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	// 흰 뱃가죽이 빛에 하얗게 날아가지 않게: 누르스름하게 가라앉히고 아래로 갈수록 이끼빛 그늘
	ALBEDO = c * mix(vec3(1.0), mix(vec3(0.74, 0.72, 0.58), vec3(0.4, 0.46, 0.27), smoothstep(0.35, 0.95, low)), skin);
	ROUGHNESS = rough;
	SPECULAR = spec;
}
