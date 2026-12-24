shader_type canvas_item;
render_mode unshaded;
// 밧줄 한 줄 (12-23 사용자 "밧줄 완전 구려" → 그림 없이): 띠 그물의 UV.x = 줄을 따라간 길이(px), UV.y = 가로 0~1.
// 굵기 고른 삼줄 + 먹 테 + 비스듬한 꼬임 붓결 + 둥근 단면 명암 (12-24: 빛 쪽 = 가로 0). UV.y 2~3 = 번지는 띠 (그림자·자국). 색 = 꼭짓점 색 (검정 = 바닥 그림자). UV.x < -1 이면 흙먼지 한 덩이 (UV = -2 - 가로, 세로).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hemp : source_color = vec4(0.74, 0.61, 0.42, 1.0);
uniform vec4 pale : source_color = vec4(0.97, 0.91, 0.76, 1.0);
uniform vec4 groove : source_color = vec4(0.27, 0.17, 0.10, 1.0);
uniform vec4 ink : source_color = vec4(0.07, 0.045, 0.035, 1.0);
uniform float ply_px = 15.0;
// 전장 물들임 (StageLook.object_light·object_shade, RopeStrand.material()가 넣는다): 몸에 곱하는 빛 색 · 그늘 쪽 테 색.
uniform vec4 world_light : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 world_shade : source_color = vec4(0.07, 0.045, 0.035, 1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	if (UV.x < -1.0) {
		vec2 p = vec2(-UV.x - 2.0, UV.y);
		float d = length(p - 0.5) * 2.0;
		float g = texture(noise_tex, p * 0.35 + tint.rg).r;
		COLOR = vec4(tint.rgb, tint.a * smoothstep(1.0, 0.25, d + (g - 0.5) * 1.3));
	} else if (UV.y > 1.5 && UV.y < 3.5) {
		// 번지는 띠 (바닥 그림자·쓸린 자국): 꼭짓점 색 그대로, 가장자리로 옅게. UV.x = 뜬 높이(px) — 뜰수록 더 번진다.
		float sv = abs((UV.y - 2.0) * 2.0 - 1.0);
		float g = texture(noise_tex, FRAGCOORD.xy * 0.011).r - 0.5;
		float soft = clamp(UV.x / 90.0, 0.0, 1.0);
		COLOR = vec4(tint.rgb, tint.a * smoothstep(1.0, mix(0.45, 0.05, soft), sv + g * 0.18));
	} else {
		// 가로 0 = 빛 쪽. UV.y + 4 = 줄이 돌아 빛 쪽이 뒤집힌 도막 (꼬임 무늬는 줄에 붙은 pv로, 명암은 빛 쪽 v로).
		bool flip = UV.y > 3.5;
		float v = (UV.y - (flip ? 4.0 : 0.0)) * 2.0 - 1.0;
		float pv = flip ? -v : v;
		float av = abs(v);
		float rough = texture(noise_tex, vec2(UV.x * 0.021, 0.3 + pv * 0.05)).r - 0.5;
		float hair = texture(noise_tex, vec2(UV.x * 0.09, pv * 0.4)).r - 0.5;
		// 테는 줄 자신의 짙은 갈색: 빛 쪽은 거의 없고 그늘 쪽만 굵다 (12-24: 고르게 두른 먹 테는 스티커처럼 보였다).
		float shade_side = smoothstep(-0.35, 0.6, v);
		float rim = mix(0.86, 0.58, shade_side);
		float body = 1.0 - smoothstep(rim, rim + 0.10, av + hair * 0.10);
		float edge = 1.0 - smoothstep(0.84, 0.98, av + rough * 0.22 + hair * 0.12);
		float ply = fract(UV.x / ply_px + pv * 0.62 + pv * abs(pv) * 0.25);  // 가닥이 비스듬히 넘어간다
		float grain = texture(noise_tex, vec2(UV.x * 0.05 + pv * 0.35, pv * 0.9 + UV.x * 0.012)).r;
		float cut = 1.0 - smoothstep(0.06, 0.20, min(ply, 1.0 - ply) + (grain - 0.5) * 0.10);
		// 둥근 단면: 몸 너비(0.7)를 반지름으로 본 원기둥에 왼쪽 위 빛. 가닥마다도 볼록 (가닥 가운데가 밝다).
		float rv = clamp(v / 0.7, -1.0, 1.0);
		float nz = sqrt(1.0 - rv * rv);
		float bulge = sin(ply * 3.14159);
		float lamb = clamp(-rv * 0.60 + nz * 0.62 + (bulge - 0.6) * 0.22, 0.0, 1.0);
		vec3 c = mix(groove.rgb * 1.15, hemp.rgb, smoothstep(0.12, 0.72, lamb));
		c = mix(c, pale.rgb, smoothstep(0.80, 0.98, lamb) * smoothstep(0.30, 0.55, grain) * 0.85);
		c = mix(c, groove.rgb, cut * 0.9);
		vec3 rim_col = mix(groove.rgb * 0.62, world_shade.rgb, 0.45);
		c = mix(rim_col, c * world_light.rgb, body);
		COLOR = vec4(c * tint.rgb, edge * tint.a);
	}
}
