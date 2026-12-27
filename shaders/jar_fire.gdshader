shader_type canvas_item;
render_mode blend_premul_alpha;
// 깨진 항아리에서 터지는 불 (PowderJarFx, 30): 불의 혀 여럿이 바닥을 따라 확 뻗고, 밑이 뒤따라 떨어지며 끝부터 말려 오르고 찢겨 사라진다.
// 그물 (PowderJarMesh.fire) 단위 = 판정 반지름. UV.x = 옆 -1·1, UV.y = 밑 0 → 끝 1. COLOR: r = 방향, g = 멀리, b = 높이, a = 굵기.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float life = 0.5;
uniform float seed = 0.0;
uniform float reach = 1.2;  // 가장 긴 혀의 그물 끝 (끝이 뜯겨 보이는 것은 조금 안쪽)
uniform float root = 0.82;  // 밑동이 밀려나는 몫 (작으면 가운데에 남는다)
uniform float split = 0.0;  // 바깥으로 갈수록 끊겨 흩어지는 정도 (33 화약통)
uniform float squash = 1.0;  // 맞는 원 그대로 (눌리면 원 아래쪽이 빈다)
uniform vec4 hot_col : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 core_col : source_color = vec4(1.0, 0.68, 0.26, 1.0);
uniform vec4 body_col : source_color = vec4(0.89, 0.33, 0.10, 1.0);
uniform vec4 deep_col : source_color = vec4(0.54, 0.23, 0.08, 1.0);

varying float side;
varying float s;
varying flat vec4 c0;

vec2 spot(float q, float k) {
	float run = 1.0 - exp(-age * 15.0);
	float back = clamp((age - 0.05) / (life * 0.9), 0.0, 1.0);
	float rear = max(-sin(c0.r * TAU), 0.0);  // 위쪽(뒤)으로 뻗는 혀: 솟는 높이가 화면에서 더해지니 바닥에서는 덜 간다 (원 위로 넘지 않게)
	float far = mix(0.55, reach, c0.g) * (1.0 - 0.3 * rear);
	float d = mix(far * back * root, far * run, q);
	float h = c0.b * (1.0 - 0.3 * rear) * (0.16 + 0.55 * smoothstep(0.0, 0.22, age)) * pow(q, 1.35) * run * (1.0 - 0.95 * max(sin(c0.r * TAU), 0.0));  // 앞쪽으로 뻗는 혀는 낮게 (솟으면 화면에서 짧아진다)
	float sway = sin(q * 5.0 - age * 17.0 + c0.r * 40.0) * 0.045 * q * (0.4 + 2.0 * back);
	vec2 dir = vec2(cos(c0.r * TAU), sin(c0.r * TAU));
	vec2 p = dir * d * vec2(1.0, squash);
	return p + vec2(-dir.y, dir.x * 0.6) * sway - vec2(0.0, h * k);
}

void vertex() {
	c0 = COLOR;
	side = UV.x;
	s = UV.y;
	vec2 p = spot(s, 1.0);
	vec2 v = spot(s + 0.03, 1.0) - spot(max(s - 0.03, 0.0), 1.0);
	vec2 n = length(v) > 0.0001 ? normalize(vec2(-v.y, v.x)) : vec2(0.0);
	float w = c0.a * 0.20 * pow(max(1.0 - s, 0.0), 0.42) * smoothstep(-0.12, 0.3, s) * (1.0 + 0.5 * smoothstep(0.0, 0.2, age));
	VERTEX = p + n * side * w;
}

void fragment() {
	float k = age / life;
	float lane = c0.r * 9.0 + seed;
	float big = texture(noise_tex, vec2(s * 0.42 - age * 1.5 + lane, side * 0.20 + lane * 1.3)).r;
	float fine = texture(noise_tex, vec2(s * 1.1 - age * 2.6 + lane, side * 0.55 + lane)).r;
	float edge = 1.0 - abs(side);
	float eat = smoothstep(0.18, 1.0, k) * 0.95 + s * s * 0.08;  // 끝과 나이 든 불부터 뜯긴다
	float body = edge + 0.35 - eat - (big - 0.42) * 1.5 - (fine - 0.5) * 0.55;
	if (split > 0.0) {  // 혀마다 다른 때에, 중간이 끊긴 불덩이로
		float gap = texture(noise_tex, vec2(s * 0.95 - age * 1.1 + lane * 2.3, side * 0.12 + lane * 0.7)).r;
		body -= split * smoothstep(0.10, 0.45, k) * (smoothstep(0.10, 0.55, s) * max(gap - 0.36, 0.0) * 5.0 + fract(c0.r * 7.31 + c0.b * 3.17) * 0.6);
	}
	float cover = smoothstep(0.0, 0.10, body);
	float heat = body * 1.15 + 0.30 - k * 0.55 - s * 0.25;
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.02, 0.22, heat));
	c = mix(c, core_col.rgb, smoothstep(0.25, 0.52, heat));
	c = mix(c, hot_col.rgb, smoothstep(0.62, 0.95, heat));
	float a = cover * (1.0 - smoothstep(0.82, 1.0, k));
	COLOR = vec4(c * a, a);
}
