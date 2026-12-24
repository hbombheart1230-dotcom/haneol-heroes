shader_type canvas_item;
// 큰 몸이 떨어져 밀려나는 흙먼지 (PilsalFallThud, 27): 바닥을 쓸며 양옆과 앞으로 퍼지는 먼지 덩이. 붓이 쓸린 결이 있고 뒤쪽부터 갈라져 사라진다.
// 둥근 고리가 아니다: 덩이마다 나가는 거리가 다르고 위쪽은 비었다. UV = 떨어진 자리에서의 px. 네모 하나, 그리기 한 번.
uniform float t = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;
uniform float life = 0.9;
uniform vec4 dark_col : source_color = vec4(0.42, 0.33, 0.21, 1.0);
uniform vec4 light_col : source_color = vec4(0.85, 0.74, 0.54, 1.0);
uniform vec4 moss_col : source_color = vec4(0.42, 0.48, 0.22, 1.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float k = clamp(t / life, 0.0, 1.0);
	float go = 1.0 - pow(1.0 - k, 3.0);
	vec2 p = UV;
	p.y += 26.0 * power * go * smoothstep(40.0, 260.0, abs(p.x));  // 나갈수록 떠오른다
	vec2 q = vec2(p.x, p.y / 0.42);
	float r = length(q);
	vec2 dir = q / max(r, 1.0);
	float s = seed * 40.0;
	float lump = vn(dir * 2.3 + s);
	float front = 60.0 + (110.0 + 330.0 * lump) * power * go;
	float puff = vn(q / 34.0 - dir * t * 5.0 + s) * 0.6 + vn(q / 15.0 - dir * t * 7.0) * 0.4;
	float hair = vn(vec2(atan(dir.y, dir.x) * 16.0 + s, r / 60.0 - t * 4.0));
	float wide = (50.0 + 110.0 * lump) * (0.5 + 0.5 * power);
	float e = (front - r) / wide + (puff - 0.5) * 0.75;  // 0 = 앞머리, 1 = 꼬리
	float body = smoothstep(0.0, 0.16, e) * (1.0 - smoothstep(0.45, 1.1, e + 0.5 * hair));
	body *= smoothstep(-0.75, -0.1, dir.y) * smoothstep(0.24, 0.42, lump);  // 위쪽은 몸 뒤
	float gone = smoothstep(k * 1.15 - 0.3, k * 1.15 + 0.12, puff * 0.6 + hair * 0.4);
	float tone = smoothstep(0.3, 0.75, puff + 0.25 * (1.0 - e));
	vec3 c = mix(dark_col.rgb, light_col.rgb, tone);
	c = mix(c, moss_col.rgb, 0.55 * smoothstep(0.55, 0.75, vn(dir * 5.0 + s + 3.0)));
	COLOR = vec4(c, body * gone * 0.86 * (1.0 - smoothstep(0.8, 1.0, k)));
}
