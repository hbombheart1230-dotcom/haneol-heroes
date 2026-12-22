shader_type canvas_item;
// 광폭 기운 '붓 가닥' (FrenzyAuraFx): 코드가 긋는 띠의 마른 붓결. UV.x = 길이 방향, UV.y = 너비. TEXTURE = 이어지는 잡음 (InkNoise).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float strength = 0.9;
uniform float seconds = 0.0;
uniform float level = 1.0;

void fragment() {
	float hair = texture(noise_tex, vec2(UV.x * 0.16, UV.y * 0.55 + UV.x * 0.37)).r;
	float side = 1.0 - abs(UV.y - 0.5) * 2.0;
	float a = smoothstep(0.0, 0.3, side) * smoothstep(0.3, 0.5, hair + side * 0.22);
	COLOR = vec4(COLOR.rgb, COLOR.a * a * strength * level);
}
