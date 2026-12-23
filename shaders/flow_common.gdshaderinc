// 그림 없이 그리는 효과의 공용 속 (12-23): 쓸기(flow_ribbon)와 터짐(flow_burst)이 같은 잡음과 같은 네 단계 색을 쓴다. 색은 FlowPaletteData.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot_col : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 core_col : source_color = vec4(1.0, 0.82, 0.35, 1.0);
uniform vec4 body_col : source_color = vec4(0.94, 0.41, 0.1, 1.0);
uniform vec4 deep_col : source_color = vec4(0.54, 0.27, 0.09, 1.0);
uniform vec4 ash_dark : source_color = vec4(0.48, 0.455, 0.435, 1.0);
uniform vec4 ash_light : source_color = vec4(0.84, 0.82, 0.79, 1.0);
uniform vec4 ink_col : source_color = vec4(0.165, 0.09, 0.07, 1.0);
uniform float seed = 0.0;

// 공용 잡음(InkNoise)은 결이 굵어 1.8배로 읽는다.
float n(vec2 p) {
	return texture(noise_tex, p * 1.8).r;
}

// 잔 결을 거른 잡음 (네 자리 평균, 대비를 되살림): 덩이가 부스러기로 흩어지지 않게.
float soft_n(vec2 p) {
	const float e = 0.022;
	float a = texture(noise_tex, p * 1.8 + vec2(e, 0.0)).r + texture(noise_tex, p * 1.8 - vec2(e, 0.0)).r
			+ texture(noise_tex, p * 1.8 + vec2(0.0, e)).r + texture(noise_tex, p * 1.8 - vec2(0.0, e)).r;
	return clamp((a * 0.25 - 0.5) * 1.45 + 0.5, 0.0, 1.0);
}

// 뜨거움 → 색: 짙은 끝 → 몸 → 노랑 → 하얀 심.
vec3 heat_col(float h) {
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.18, 0.40, h));
	c = mix(c, core_col.rgb, smoothstep(0.48, 0.66, h));
	return mix(c, hot_col.rgb, smoothstep(0.74, 0.90, h));
}

// b를 a 위에 얹는다 (곧은 알파).
vec4 over(vec4 a, vec3 c, float al) {
	float o = al + a.a * (1.0 - al);
	return vec4((c * al + a.rgb * a.a * (1.0 - al)) / max(o, 0.0001), o);
}
