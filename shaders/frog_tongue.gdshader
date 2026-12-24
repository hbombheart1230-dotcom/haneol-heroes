shader_type canvas_item;
render_mode unshaded;
// 오이당 혀 (FrogTongue, 30): 젖은 살 한 줄. UV.x = 가로 -1~1 (빛 쪽 = -1), UV.y = 혀를 따라간 길이 px.
// COLOR.r = 끝자리 0~1 (둥글게 끝나고, 넓게 붙으면 가장자리가 고르지 않다), COLOR.g = 0 살 · 0.5 끈적한 실 · 1 어두운 입안·그늘, COLOR.b = 늘어난 정도 (팽팽할수록 창백), COLOR.a.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot_col : source_color = vec4(1.0, 0.95, 0.88, 1.0);
uniform vec4 core_col : source_color = vec4(0.95, 0.73, 0.62, 1.0);
uniform vec4 body_col : source_color = vec4(0.83, 0.5, 0.44, 1.0);
uniform vec4 deep_col : source_color = vec4(0.46, 0.23, 0.22, 1.0);
uniform vec4 ink_col : source_color = vec4(0.13, 0.06, 0.06, 1.0);
uniform vec4 slime_col : source_color = vec4(0.70, 0.80, 0.42, 1.0);  // 끈끈한 침 (오이당의 연두)
uniform vec4 slime_lit : source_color = vec4(0.95, 0.98, 0.78, 1.0);
uniform float t = 0.0;
uniform float flash = 0.0;  // 붙은 순간 한 번 밝게

varying vec4 k;

void vertex() {
	k = COLOR;
}

void fragment() {
	float x = UV.x;
	float ax = abs(x);
	if (k.g > 0.75) {  // 입안·그늘: 가장자리로 풀리는 어둠
		COLOR = vec4(ink_col.rgb, k.a * smoothstep(1.0, 0.55, ax));
	} else if (k.g > 0.25) {  // 끈적한 실: 맑은 침, 왼쪽에 윤기
		float n = sqrt(max(1.0 - ax * ax, 0.0));
		vec3 c = mix(slime_col.rgb * 0.72, slime_col.rgb, n);
		c = mix(c, slime_lit.rgb, smoothstep(0.4, 0.0, abs(x + 0.3)));
		COLOR = vec4(c, k.a * smoothstep(1.0, 0.8, ax) * (0.6 + 0.4 * (1.0 - n)));
	} else {
		float wob = texture(noise_tex, vec2(UV.y * 0.012, 0.37)).r - 0.5;
		float q = ax + wob * 0.10;
		float lobe = 0.45 + 0.55 * sqrt(max(1.0 - ax * ax, 0.0)) + 0.16 * (texture(noise_tex, vec2(x * 0.9, 0.71)).r - 0.5);
		float tip = k.r / lobe;
		float rim = max(q, tip);
		float n = sqrt(max(1.0 - rim * rim, 0.0));
		float hair = texture(noise_tex, vec2(UV.y * 0.006, x * 0.55 + 0.2)).r - 0.5;  // 길이로 흐르는 살결
		float bump = texture(noise_tex, vec2(UV.y * 0.045, x * 1.7)).r;  // 돌기
		float lamb = clamp(0.22 + 0.62 * n - 0.42 * x + hair * 0.55, 0.0, 1.0);
		vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.08, 0.50, lamb));
		c = mix(c, core_col.rgb, smoothstep(0.50, 0.92, lamb + k.b * 0.22));
		float mid = x + 0.10 * wob;
		c = mix(c, deep_col.rgb, exp(-mid * mid / 0.006) * 0.42 * smoothstep(1.0, 0.5, tip));  // 가운데 골: 뿌리부터 끝까지 한 줄
		c = mix(c, core_col.rgb, smoothstep(0.62, 0.78, bump) * 0.45 * smoothstep(0.0, 0.4, k.r));
		float wet = texture(noise_tex, vec2(UV.y * 0.010 - t * 0.5, x * 0.35)).r;  // 번들거림: 끊기며 흐르는 윤기 한 줄과 반대쪽 짧은 점
		float line = smoothstep(0.20, 0.06, abs(x + 0.44 + 0.14 * (hair + wob))) * smoothstep(0.34, 0.46, wet);
		float spot = smoothstep(0.12, 0.03, abs(x - 0.34)) * smoothstep(0.52, 0.60, wet);
		c = mix(c, hot_col.rgb, clamp(line * 0.95 + spot * 0.6, 0.0, 1.0));
		float slick = smoothstep(0.56, 0.68, texture(noise_tex, vec2(UV.y * 0.007 + 0.4, x * 0.5 - t * 0.2)).r);  // 군데군데 묻은 침
		c = mix(c, mix(slime_col.rgb, slime_lit.rgb, n * 0.6), slick * 0.32);
		c = mix(c, hot_col.rgb, flash * 0.55 * (0.4 + 0.6 * n));
		c = mix(c, ink_col.rgb, smoothstep(0.78 - 0.10 * smoothstep(-0.4, 0.8, x), 0.90, rim));  // 테는 그늘 쪽이 굵다
		COLOR = vec4(c, k.a * smoothstep(1.02, 0.96, rim));
	}
}
