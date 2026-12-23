shader_type canvas_item;
// 부푼 배 (BossFlingView, 27 오이당): 얇고 희멀건 살가죽 공. 빛은 왼쪽 위, 테는 먹, 아래로 갈수록 이끼빛, 팽팽해질수록 핏줄처럼 결이 드러난다.
// UV = 가운데에서의 px.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float size = 0.0;
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * vec2(1.0, 1.08);
	float a = atan(p.y, p.x);
	float wob = 1.0 + 0.022 * sin(a * 3.0 + t * 17.0) + 0.016 * sin(a * 5.0 - t * 23.0);
	float r = length(p) / max(size * wob, 1.0);
	float edge = max(size, 1.0) * (1.0 - r);  // 가장자리까지 px
	vec3 nrm = vec3(p / max(size, 1.0), sqrt(max(1.0 - r * r, 0.0)));
	float lit = clamp(dot(nrm, normalize(vec3(-0.45, -0.7, 0.62))), 0.0, 1.0);
	float g = n(p / 260.0 + seed);
	vec3 col = mix(body_col.rgb, core_col.rgb, smoothstep(0.05, 0.6, lit + (g - 0.5) * 0.25));
	col = mix(col, deep_col.rgb, smoothstep(0.35, 0.95, r) * smoothstep(-0.1, 0.8, nrm.y) * 0.75);
	// 팽팽한 결
	float vein = abs(fract(a * 1.6 + g * 1.4) - 0.5) * 2.0;
	col = mix(col, deep_col.rgb, (1.0 - smoothstep(0.0, 0.12, vein)) * smoothstep(0.35, 0.9, r) * smoothstep(40.0, 110.0, size) * 0.5);
	// 젖은 빛
	col = mix(col, hot_col.rgb, smoothstep(0.86, 0.95, lit + (g - 0.5) * 0.06));
	col = mix(col, hot_col.rgb, (1.0 - smoothstep(2.0, 5.0, abs(edge - 11.0))) * smoothstep(0.1, 0.7, nrm.y) * 0.45);
	float ink = 1.0 - smoothstep(3.0, 6.5, edge + (g - 0.5) * 5.0);
	col = mix(col, ink_col.rgb, ink);
	COLOR = vec4(col, smoothstep(0.0, 1.5, edge) * fade * mix(0.93, 1.0, ink) * smoothstep(6.0, 20.0, size));
}
