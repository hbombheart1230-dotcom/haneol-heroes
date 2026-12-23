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

void vertex() {
	vec3 off = VERTEX - mid;
	float r = length(off);
	vec3 dir = off / max(r, 0.0001);
	float size = ball * puff;
	float w = smoothstep(-0.45, 0.25, dot(dir, front)) * (1.0 - smoothstep(size * 0.95, size * 1.35, r)) * smoothstep(0.0, 0.25, puff);
	VERTEX = mid + dir * mix(r, max(r, size), w);
	NORMAL = normalize(mix(NORMAL, dir, w * 0.7));
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
