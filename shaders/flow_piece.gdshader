shader_type canvas_item;
// 부딪치는 순간의 조각 하나 (12-23 '적당히 섞어 보기도', FlowPieceFx): 이미 있는 그림의 한 부분만 잠깐 찍고 안쪽부터 찢는다.
// 색은 그 원소의 색 벌로 다시 입혀 그래픽 띠와 한 몸이 되게 하고, 바깥은 잡음으로 뜯어 잘린 네모가 안 보인다.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 part_at = vec2(0.5);    // 그림에서 쓰는 부분의 가운데·반 폭 (UV)
uniform vec2 part_half = vec2(0.5);
uniform float own_colour = 0.0;      // 1 = 그림의 제 색
uniform float gain = 1.0;            // 밝기
uniform float torn = 0.0;            // 찢긴 몫
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec2 p = (UV - part_at) / part_half;
	vec4 a = texture(TEXTURE, UV);
	float lum = dot(a.rgb, vec3(0.333));
	float r = length(p);
	float m = soft_n(p * 0.22 + vec2(seed, seed * 3.0)) * 0.6 + n(p * 0.16 + vec2(seed * 2.0, 0.0)) * 0.4;
	float outer = smoothstep(0.0, 0.10, 0.88 - r + (m - 0.5) * 0.5) * step(max(abs(p.x), abs(p.y)), 0.99);
	float tear = smoothstep(0.0, 0.06, r * 0.8 + (m - 0.5) * 1.1 + 0.28 - 1.55 * smoothstep(0.4, 1.0, torn));
	vec3 c = mix(ink_col.rgb, heat_col(0.04 + lum * 0.95 * gain), smoothstep(0.03, 0.22, lum));
	c = mix(c, min(a.rgb * gain, vec3(1.0)), own_colour);
	COLOR = vec4(c, a.a * outer * tear) * vcol;
}
