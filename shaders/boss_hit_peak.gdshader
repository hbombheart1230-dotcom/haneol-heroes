shader_type canvas_item;
render_mode blend_premul_alpha;
// 맞는 틀의 봉우리 (BossHitFx, 30): 바닥에 붙은 들쭉날쭉한 터짐 하나. 가운데 심만 밝고 끝으로 갈수록 원소색 → 먹 테. 0.03초에 다 벌어지고 0.14초에 사라진다.
// 빛을 더하는 것이 아니라 덮으므로 밝은 바닥에서도 하얗게 날아가지 않는다. 그물 = GwStormMesh "glow" (네모 한 장), 단위 = 반지름 × peak.
// INSTANCE_CUSTOM: x = 태어난 때, z = 씨앗, w = 수명 초.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 body : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.08, 1.0);

varying flat float age;
varying flat float seed;
varying vec2 at;

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	seed = INSTANCE_CUSTOM.z;
	at = VERTEX * 1.35;
	VERTEX = age < INSTANCE_CUSTOM.w ? at : vec2(0.0);
}

void fragment() {
	float q = length(at);
	vec2 dir = at / max(q, 0.001);
	float a = atan(dir.y, dir.x);
	float n = texture(noise_tex, dir * 0.31 + seed).r;
	float n2 = texture(noise_tex, dir * 0.9 + seed * 2.0).r;
	float big = pow(max(1.0 - abs(sin(3.5 * a + seed * 6.0)), 0.0), 2.2) * (0.12 + 1.3 * sm(0.35, 0.72, n));
	float small = pow(max(1.0 - abs(sin(5.5 * a + seed * 11.0)), 0.0), 2.6) * (0.15 + 1.1 * sm(0.4, 0.7, n2));
	float edge = (0.3 + 0.75 * big + 0.42 * small) * (0.55 + 0.45 * min((age + 0.02) / 0.035, 1.0)) * (1.0 - 0.75 * sm(0.05, 0.14, age));
	float grain = texture(noise_tex, at * 0.8 + seed).r;
	float k = q / edge + (grain - 0.5) * 0.28;
	vec3 c = mix(hot.rgb, core.rgb, sm(0.35, 0.6, k));
	c = mix(c, body.rgb, sm(0.62, 0.85, k));
	c = mix(c, ink.rgb, sm(0.88, 0.97, k));
	float cover = sm(1.02, 0.97, k) * (1.0 - sm(0.09, 0.14, age));
	COLOR = vec4(c * cover, cover);
}
