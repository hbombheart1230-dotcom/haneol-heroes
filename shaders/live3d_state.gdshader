shader_type spatial;
// 상태별 몸 재질 (12-20 사용자: 그림을 붙이지 말고 몸의 색·질감으로). Live3DStateLook이 모델 메시에 덮어 씌운다.
// 원래 그림(albedo)의 무늬·명암은 살리고 상태 색으로 기울인다 → 결(노이즈) → 깨진 금(보로노이 가장자리, 빛) → 차가운/뜨거운 테(프레넬).
// reveal: 발끝(y_min)에서 머리(y_max)로 번져 오름, 경계는 붓결 노이즈로 들쭉날쭉 (사임당식 그어짐).
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float amount = 1.0;
uniform float reveal = 1.0;
uniform float y_min = 0.0;
uniform float y_max = 2.0;
// 정점 단위 → m (뼈대 메시는 뼈대 단위(cm)로 들어온다, Live3DStateLook이 맞춤). y_min·y_max는 m.
uniform float pos_scale = 1.0;
uniform float reveal_soft = 0.06;
uniform float reveal_brush = 0.14;
uniform vec4 front_color : source_color = vec4(1.0);
uniform float front_glow = 0.0;

uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.5;
uniform float keep_shade = 0.8;

uniform vec4 grain_color : source_color = vec4(1.0);
uniform float grain_amount = 0.2;
uniform float grain_scale = 20.0;
uniform vec3 grain_stretch = vec3(1.0);

uniform vec4 crack_color : source_color = vec4(1.0);
uniform float crack_scale = 5.0;
uniform float crack_width = 0.04;
uniform float crack_cover = 0.5;
uniform float crack_glow = 0.0;
uniform float pulse_hz = 0.0;
uniform float pulse_min = 1.0;

uniform vec4 rim_color : source_color = vec4(1.0);
uniform float rim_amount = 0.0;
uniform float rim_power = 3.0;
uniform float spec = 0.5;
uniform float rough = 1.0;

varying vec3 mpos;

void vertex() {
	mpos = VERTEX * pos_scale;
}

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash3(i).x; float n100 = hash3(i + vec3(1, 0, 0)).x;
	float n010 = hash3(i + vec3(0, 1, 0)).x; float n110 = hash3(i + vec3(1, 1, 0)).x;
	float n001 = hash3(i + vec3(0, 0, 1)).x; float n101 = hash3(i + vec3(1, 0, 1)).x;
	float n011 = hash3(i + vec3(0, 1, 1)).x; float n111 = hash3(i + vec3(1, 1, 1)).x;
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y), mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return 0.5 * vnoise(p) + 0.3 * vnoise(p * 2.03) + 0.2 * vnoise(p * 4.11);
}

// 보로노이 가장자리 거리 (F2 - F1): 0 근처 = 깨진 금.
float cell_edge(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 r = g + hash3(i + g) - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	float h = (mpos.y - y_min) / max(y_max - y_min, 0.001);
	float edge = reveal * (1.0 + reveal_soft + reveal_brush);
	float hb = h + (fbm(mpos * vec3(9.0, 2.5, 9.0)) - 0.5) * 2.0 * reveal_brush;
	float on = (1.0 - smoothstep(edge - reveal_soft, edge, hb)) * amount;
	float front = (smoothstep(edge - reveal_soft * 2.5, edge - reveal_soft, hb) - smoothstep(edge - reveal_soft, edge, hb)) * step(reveal, 0.999) * amount;

	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(base, tint.rgb * mix(1.0, lum * 1.8, keep_shade), tint_amount);
	col = mix(col, grain_color.rgb, clamp(grain_amount * fbm(mpos * grain_scale * grain_stretch) * 1.6 - grain_amount * 0.4, 0.0, 1.0) * grain_color.a);
	float c = 1.0 - smoothstep(0.0, crack_width, cell_edge(mpos * crack_scale + vec3(0.0, 0.0, 0.0)));
	c *= smoothstep(1.0 - crack_cover - 0.1, 1.0 - crack_cover + 0.1, vnoise(mpos * crack_scale * 0.6 + 7.0));  // 금이 몸 전체 그물이 아니라 군데군데
	col = mix(col, crack_color.rgb, c * crack_color.a);
	float pulse = mix(pulse_min, 1.0, 0.5 + 0.5 * sin(6.2831853 * pulse_hz * TIME + vnoise(mpos * 2.0) * 6.0));

	ALBEDO = mix(base, col, on);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = (crack_color.rgb * c * crack_glow * pulse + rim_color.rgb * fr * rim_amount) * on + front_color.rgb * front * front_glow;
	SPECULAR = mix(0.5, spec, on);
	ROUGHNESS = mix(1.0, rough, on);
}
