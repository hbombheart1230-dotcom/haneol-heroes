shader_type spatial;
// 부푸는 배 (Live3DBelly, 27 오이당 배 튕기기). 정점은 뼈대가 움직인 뒤의 자리(뼈대 단위)로 들어온다. puff 0 = 원래 재질과 같다.
// 꼴: 배 가운데에서 앞쪽으로 둥글게 밀되 가장자리로 갈수록 덜 밀고, 겹친 옷의 앞뒤 차례는 남긴다 (r의 몫) → 옷과 갑옷이 함께 밀려 벌어진다.
// 면: 화소마다 공 방향으로 법선을 새로 세워 각이 안 보인다. 벌어진 자리는 맨배 한 장 (찢긴 그림 조각을 덮음), 둘레와 옆 끝은 먹선.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float rough = 0.6;
uniform float spec = 0.5;
uniform float puff = 0.0;
uniform vec3 mid = vec3(0.0);     // 배 가운데
uniform vec3 front = vec3(0.0, 0.0, 1.0);
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform float ball = 1.0;         // 다 부푼 반지름
uniform float dim = 1.0;          // 번쩍이는 동안 배를 눌러 하얗게 날아가지 않게
uniform vec4 skin_col : source_color = vec4(0.84, 0.80, 0.63, 1.0);
uniform vec4 low_col : source_color = vec4(0.42, 0.47, 0.24, 1.0);
uniform vec4 ink_col : source_color = vec4(0.07, 0.07, 0.05, 1.0);

varying vec3 off_v;
varying float push_v;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 off = VERTEX - mid;
	float r = length(off);
	vec3 dir = off / max(r, 0.0001);
	float size = ball * puff;
	float w = smoothstep(-0.25, 0.7, dot(dir, front)) * (1.0 - smoothstep(size * 1.05, size * 2.1, r)) * smoothstep(0.0, 0.2, puff);
	float to = max(r, size * 0.86 + r * 0.2);
	off = dir * mix(r, to, w);
	VERTEX = mid + off;
	off_v = off;
	push_v = w;
}

// 붓 주름 하나: 가운데가 굵고 양 끝이 가늘어지며, 털이 군데군데 갈라진다.
float fold(vec2 p, float y, float bow, float len, float wide) {
	float k = clamp(1.0 - (p.x * p.x) / (len * len), 0.0, 1.0);
	float d = abs(p.y - y - bow * p.x * p.x);
	return (1.0 - smoothstep(wide * k * 0.6, wide * k + 0.008, d)) * step(0.02, k) * smoothstep(0.2, 0.5, noise2(vec2(p.x * 26.0, y * 40.0)) + 0.25);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float shine = spec;
	if (puff > 0.01 && push_v > 0.01) {
		vec3 d = normalize(off_v);
		float at = dot(d, front);
		vec2 p = vec2(dot(d, cross(up, front)), dot(d, up));
		vec3 nv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(d, 0.0)).xyz);
		float near = 1.0 - smoothstep(1.06, 1.16, length(off_v) / max(ball * puff, 0.001));  // 공보다 멀리 있는 옷·손은 제 그림 그대로
		float round_k = smoothstep(0.15, 0.6, push_v);
		NORMAL = normalize(mix(NORMAL, nv, round_k * near));
		float fuzz = noise2(p * 5.0 + 3.0) * 0.7 + noise2(p * 19.0) * 0.3 - 0.5;
		float bare = at - mix(1.02, 0.42, smoothstep(0.05, 0.85, puff)) + fuzz * 0.07;  // 0 위 = 맨배
		float skin = smoothstep(-0.012, 0.012, bare) * near;
		float g = noise2(p * 9.0) * 0.6 + noise2(p * 31.0) * 0.4;
		vec3 s = mix(skin_col.rgb, low_col.rgb, smoothstep(0.1, 0.95, -p.y * 0.75 + (1.0 - at) * 0.8 + (g - 0.5) * 0.3));
		s = mix(s, low_col.rgb, smoothstep(0.55, 0.85, noise2(p * 8.0 + 4.0)) * smoothstep(0.95, 0.5, at) * 0.5);  // 점
		float tight = smoothstep(0.35, 0.8, puff);
		float ink = max(max(fold(p, -0.44, 0.42, 0.42, 0.022), fold(p, -0.6, 0.36, 0.26, 0.016)), fold(p, 0.4, -0.3, 0.3, 0.014)) * tight * 0.75;
		s = mix(s, ink_col.rgb, ink);
		c = mix(c, s, skin);
		float line = (1.0 - smoothstep(0.012, 0.034 + 0.02 * fuzz, abs(bare))) * smoothstep(0.1, 0.3, puff) * near;  // 벌어진 옷깃 먹선
		float side = (1.0 - smoothstep(0.16, 0.34 + 0.1 * fuzz, dot(nv, VIEW))) * round_k * step(-0.02, bare) * near;  // 옆 끝 먹선
		float l = max(line, side);
		c = mix(c, ink_col.rgb, l);
		shine = mix(spec, 0.35 * (1.0 - l), skin);
		c *= mix(1.0, dim, max(skin, l));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = shine;
}
