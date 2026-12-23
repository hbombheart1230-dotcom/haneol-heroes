// 무대 색 맞추기 (EnemyToneData, 12-14 묵포공: 원래 Meshy 색이 먹 그림 무대와 따로 놀아서). 그림 속 전장 적 누구나 쓸 수 있다.
// 실시간 3D(enemy_live)와 구운 그림(enemy_rim)이 같이 쓴다. tone_on이 꺼져 있으면 아무것도 안 한다 (재질 값 갈래).
// 채도 배율 → 붉은 천(붉은 정도로 가림)·따뜻한 털 색 바꾸기 → 어두운 곳을 먹으로 → 밝은 곳(얼굴·발·꼬리 끝 흰 털) 조금 밝게 → 밝기 더하기.
// 텍스처 원본은 그대로다.
uniform bool tone_on = false;
uniform float tone_sat = 1.0;
uniform vec4 tone_cloth : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform float tone_cloth_mix = 0.0;
uniform vec4 tone_warm : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform float tone_warm_mix = 0.0;
uniform vec4 tone_shadow_color : source_color = vec4(0.07, 0.07, 0.09, 1.0);
uniform float tone_shadow = 0.0;
uniform float tone_high = 0.0;
uniform float tone_lift = 0.0;

// body: 지금까지 만든 몸 색, src: 원래 그림 색 (가림 판단용), a: 원래 알파.
vec3 enemy_tone(vec3 body, vec3 src, float a) {
	float cloth = smoothstep(0.45, 0.6, (src.r - max(src.g, src.b)) / max(src.r, 0.02)) * a;
	float warm = clamp((src.r - src.b) * 2.5, 0.0, 1.0) * (1.0 - cloth);
	float bl = dot(body, vec3(0.299, 0.587, 0.114));
	body = mix(vec3(bl), body, tone_sat);
	body = mix(body, tone_warm.rgb * (bl / max(dot(tone_warm.rgb, vec3(0.299, 0.587, 0.114)), 0.05)), warm * tone_warm_mix);
	body = mix(body, tone_cloth.rgb * (0.55 + bl * 0.9), cloth * tone_cloth_mix);
	body = mix(body, tone_shadow_color.rgb, tone_shadow * (1.0 - smoothstep(0.18, 0.55, bl)));
	body += tone_high * smoothstep(0.45, 0.8, bl);
	return clamp(body + tone_lift, 0.0, 1.0);
}

// 맞은 데만 번쩍 (BossHitSpot, 12-23): 대장 몸에서 맞은 자리 둘레만 한지빛으로 밝아졌다 마른다. 가장자리는 붓처럼 거칠게.
// hit_spot.xy = 스프라이트 안 자리(px, VERTEX와 같은 칸), z = 반지름(px), hit_glow = 세기 (0 = 끔).
uniform vec3 hit_spot = vec3(0.0);
uniform float hit_glow = 0.0;
uniform vec4 hit_color : source_color = vec4(0.96, 0.92, 0.83, 1.0);

float hit_spot_amount(vec2 local) {
	if (hit_glow <= 0.0 || hit_spot.z <= 0.0) {
		return 0.0;
	}
	vec2 d = local - hit_spot.xy;
	vec2 q = floor(local * 0.35);
	float n = fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);  // 붓 가장자리 거칠기
	float r = hit_spot.z * (0.78 + 0.44 * n);
	return (1.0 - smoothstep(r * 0.45, r, length(d))) * hit_glow;
}
