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

void fragment() {
	vec4 c = COLOR;
	vec2 luv = (UV - cell.xy) / max(cell.zw, vec2(0.0001));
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
