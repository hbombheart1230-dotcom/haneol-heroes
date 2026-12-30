shader_type canvas_item;
// 몰골 매화의 꽃잎 (사임당 짝패 '피어난 그림', ScrollBloomFx 32): 테두리 선 없이, 물 먹인 붓을 한 번 눌러 찍은 꽃잎.
// 가장자리는 물이 번지고 끝은 마른 붓처럼 갈라진다. 밑동은 짙은 분홍, 끝은 종이색, 사이는 결대로 고르지 않게. 터지면 결을 따라 갈라져 흩어진다.
// 잡음은 모든 수묵 셰이더가 같이 쓰는 InkNoise 하나. 화면 읽기 없음.
// 그물: UV = (밑동 0 → 끝 1, 옆 0 → 1), COLOR.r = 꽃잎마다 다른 씨, g = 번진 몫, b = 흩어진 몫.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 deep : source_color = vec4(0.80, 0.24, 0.43, 1.0);
uniform vec4 mid : source_color = vec4(0.94, 0.52, 0.66, 1.0);
uniform vec4 paper : source_color = vec4(0.985, 0.90, 0.875, 1.0);
uniform vec4 pool : source_color = vec4(0.86, 0.36, 0.53, 1.0);  // 물이 고인 가장자리

uniform vec4 trim : source_color = vec4(0.0);  // 먹에서 난 나비: 어두운 바닥에서 읽히게 가장자리에 가는 한지빛 (a = 진하기, 0 = 없음)

varying flat vec3 st;  // 씨앗이 경계 값이라 점마다 흔들리지 않게
varying float seen;    // COLOR.a = 보이는 몫 (대장 몸 자리를 비울 때)

void vertex() {
	st = COLOR.rgb;
	seen = COLOR.a;
}

void fragment() {
	float s = UV.x;
	float w = UV.y * 2.0 - 1.0;
	float seed = st.r * 8.0;
	float gone = st.b;
	float grain = texture(noise_tex, vec2(s * 0.22 + seed * 0.37, UV.y * 1.5 + seed * 0.61)).r;  // 붓 결 (길게)
	float fine = texture(noise_tex, vec2(s * 0.5 + seed * 0.7, UV.y * 4.2 + seed * 0.3)).r;      // 잔 갈라짐
	float blot = texture(noise_tex, vec2(s * 0.55 + seed * 0.13, UV.y * 0.5 + seed * 0.83)).r;   // 물 얼룩
	float inside = min((1.0 - abs(w)) * 0.55, (1.0 - s) * 0.9);
	float wob = blot * 0.10 + fine * 0.07;
	float a = smoothstep(wob - 0.03, wob + 0.035, inside);
	float dry = smoothstep(0.5, 1.0, s + 0.12 * abs(w));
	a *= smoothstep(dry * 0.62 - 0.16, dry * 0.62 + 0.02, fine * 0.55 + grain * 0.45 + 0.10);
	float side = fract(seed * 0.5) < 0.25 ? -1.0 : 1.0;  // 물감을 먹은 쪽
	float t = clamp(s * 1.05 + 0.04 + w * 0.2 * side + (blot - 0.5) * 0.35 * smoothstep(0.1, 0.6, s) + (grain - 0.5) * 0.55, 0.0, 1.0);
	vec3 col = mix(mix(deep.rgb, mid.rgb, smoothstep(0.05, 0.45, t)), paper.rgb, smoothstep(0.4, 0.95, t));
	float rim = (1.0 - smoothstep(0.0, 0.10, inside - wob)) * 0.75 * smoothstep(0.3, 0.6, blot) * (1.0 - smoothstep(0.8, 1.0, s));
	col = mix(col, pool.rgb, rim);
	float line = trim.a * smoothstep(-0.02, 0.01, inside - wob) * (1.0 - smoothstep(0.03, 0.06, inside - wob)) * (1.0 - 0.6 * grain);
	col = mix(col, trim.rgb, line);
	a *= 0.97 - 0.07 * smoothstep(0.5, 1.0, t);  // 옅은 끝도 바닥의 웅덩이가 비쳐 탁해지지 않게
	a *= smoothstep(-0.02, 0.16, st.g * 1.4 - s - (grain - 0.5) * 0.5);
	float cut = gone * 1.05;
	a *= gone > 0.0 ? smoothstep(cut - 0.12, cut + 0.04, grain * 0.6 + fine * 0.4 + (s - 0.5) * 0.15) * (1.0 - gone * gone * gone) : 1.0;
	// 떨어져 나간 밑동: 그물의 곧은 끝이 드러나지 않게 가운데가 뾰족한 마른 붓 자국으로 뜯긴다 (피어 있을 때는 그대로)
	a *= mix(1.0, smoothstep(0.02, 0.12, s - 0.17 * w * w - (fine - 0.5) * 0.24), smoothstep(0.0, 0.08, gone));
	COLOR = vec4(col, a * seen);
}
