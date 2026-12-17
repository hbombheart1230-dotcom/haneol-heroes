shader_type canvas_item;
// 여러 장 효과 (FlipbookFx) 위 붓 층: ink_stroke와 같은 칠함·마름 식을 칸 안 UV로 (Sprite2D hframes면 UV가 아틀라스 전체라서
// 칸 사각 cell로 0~1에 다시 맞춘다). 칸이 넘어가며 모양이 바뀌고, 이 층은 처음 칠해짐·끝 마름만 맡는다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.06, 0.08, 0.11, 1.0);
// 지금 칸의 아틀라스 UV 사각 (x, y, w, h).
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reveal = 1.0;
uniform float erode = 0.0;
uniform vec2 axis = vec2(1.0, 0.0);
uniform float soft = 0.12;
uniform float jitter = 0.18;
uniform float front_ink = 0.45;
uniform float noise_uv = 2.3;
uniform float erode_gain = 2.0;
// 흐름 섞기 (FlipbookData.flow, 방법 3): 지금 칸을 흐름 쪽으로 blend만큼, 다음 칸을 거꾸로 (1 − blend)만큼 밀어 섞는다.
uniform bool use_flow = false;
uniform sampler2D flow_tex : filter_linear, repeat_disable;
uniform vec4 next_cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float blend = 0.0;
uniform float flow_scale = 0.0;

void fragment() {
	vec4 c = COLOR;
	vec2 luv = (UV - cell.xy) / max(cell.zw, vec2(0.0001));
	if (use_flow) {
		vec2 f = (texture(flow_tex, UV).rg - vec2(0.5)) * 2.0 * flow_scale;
		vec4 a = texture(TEXTURE, cell.xy + clamp(luv - f * blend, 0.0, 1.0) * cell.zw);
		vec4 b = texture(TEXTURE, next_cell.xy + clamp(luv + f * (1.0 - blend), 0.0, 1.0) * next_cell.zw);
		vec4 m = mix(a, b, blend);
		c = m;  // modulate는 흰색 기준 (FlipbookData.modulate 쓰는 효과는 흐름 없이)
	}
	float n = texture(noise_tex, luv * noise_uv).r;
	float u = clamp(dot(luv - vec2(0.5), normalize(axis)) + 0.5, 0.0, 1.0);
	float front = reveal * (1.0 + soft) + (n - 0.5) * jitter;
	float shown = 1.0 - smoothstep(front - soft, front, u);
	float wet = smoothstep(front - soft * 2.5, front - soft * 0.3, u) * shown * (1.0 - step(0.999, reveal));
	c.rgb = mix(c.rgb, ink.rgb, wet * front_ink);
	float thr = clamp(erode * erode_gain, 0.0, erode_gain + 0.2);
	float keep = smoothstep(thr * n, thr * n + 0.08, c.a);
	c.a *= shown * keep;
	COLOR = c;
}
