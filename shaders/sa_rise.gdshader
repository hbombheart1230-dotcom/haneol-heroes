shader_type canvas_item;
render_mode blend_premul_alpha;
// 사임당 큰 나비로 모이는 붓 획 (SaButterflyFx, 28): 쌓인 벌레마다 한 획이 휘어 날아올라 한 점에서 만난다 (그어짐 → 진함 → 꼬리부터 마름).
// 그물 (낼 때 한 번 만듦): UV.x = 획 길 0 → 1, UV.y = 옆 -1 → 1, COLOR.r = 늦음(초), g = 씨앗.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float age = 0.0;
uniform float draw = 0.17;
uniform float dry = 0.17;
uniform vec4 light : source_color = vec4(0.86, 0.68, 0.95, 1.0);
uniform vec4 body : source_color = vec4(0.5, 0.24, 0.66, 1.0);
uniform vec4 ink : source_color = vec4(0.07, 0.03, 0.11, 1.0);

varying float s;
varying float v;
varying float t;
varying float sd;

float sm(float a, float b, float x) {
	float k = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return k * k * (3.0 - 2.0 * k);
}

void vertex() {
	s = UV.x;
	v = UV.y;
	t = age - COLOR.r;
	sd = COLOR.g;
}

void fragment() {
	float k = clamp(t / draw, 0.0, 1.0);
	float head = 1.0 - (1.0 - k) * (1.0 - k);
	float tail = clamp((t - draw * 0.55) / dry, 0.0, 1.0) * 1.05;
	float hair = texture(noise_tex, vec2(s * 0.5 + sd * 3.0, v * 0.22 + sd)).r;
	float show = sm(head + 0.01, head - 0.02, s) * sm(tail - 0.12 + hair * 0.3, tail + 0.05 + hair * 0.3, s + 0.12);
	float w = 0.62 + 0.35 * hair;
	float fill = sm(w, w - 0.22, abs(v));
	float a = fill * show * step(0.0, t);
	vec3 col = mix(ink.rgb, body.rgb, sm(0.15, 0.6, s) * sm(0.38, 0.56, hair));
	col = mix(col, light.rgb, sm(head - 0.2, head, s) * 0.8);     // 붓끝이 밝다
	COLOR = vec4(col * a, a);
}
