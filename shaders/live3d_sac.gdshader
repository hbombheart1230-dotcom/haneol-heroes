shader_type spatial;
// 울음주머니 시안 (27 오이당, belly_puff_shot): 턱 밑에서 부푸는 얇은 살 공. 몸에 박혀 있어 턱과 가슴이 자연히 가린다.
render_mode diffuse_burley, specular_schlick_ggx;

uniform float puff = 0.0;
uniform vec4 skin_col : source_color = vec4(0.80, 0.76, 0.56, 1.0);
uniform vec4 low_col : source_color = vec4(0.40, 0.46, 0.24, 1.0);
uniform vec4 ink_col : source_color = vec4(0.07, 0.07, 0.05, 1.0);

varying vec3 d;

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
	d = normalize(VERTEX);
}

void fragment() {
	float a = atan(d.x, -d.y);  // 아래 끝에서 부챗살로 오르는 주름
	float g = noise2(d.xy * 6.0) * 0.6 + noise2(d.xy * 21.0) * 0.4;
	float ndv = dot(NORMAL, VIEW);
	vec3 c = mix(skin_col.rgb, low_col.rgb, smoothstep(0.75, 0.2, ndv + (g - 0.5) * 0.25));
	float ray = abs(fract(a * 1.75 + (g - 0.5) * 0.25) - 0.5);
	float vein = smoothstep(0.045, 0.0, ray) * smoothstep(0.25, 0.7, length(d.xy)) * smoothstep(0.35, 0.55, noise2(vec2(a * 9.0, d.y * 7.0)) + 0.15);
	c = mix(c, low_col.rgb * 0.55, vein * 0.7 * smoothstep(0.3, 0.9, puff));
	c = mix(c, ink_col.rgb, 1.0 - smoothstep(0.14, 0.32 + 0.12 * (g - 0.5), ndv));
	ALBEDO = c;
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
}
