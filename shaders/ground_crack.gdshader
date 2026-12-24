shader_type canvas_item;
// 큰 몸이 떨어져 꺼진 땅 (PilsalFallThud, 27): 가운데가 움푹 어둡고 꺾인 금이 바깥으로 갈라진다. 금마다 아래쪽에 가는 밝은 턱. UV = 떨어진 자리에서의 px. 네모 하나, 그리기 한 번.
uniform float t = 0.0;
uniform float life = 2.4;
uniform float reach = 300.0;
uniform float seed = 0.0;
uniform vec4 dark_col : source_color = vec4(0.09, 0.06, 0.04, 1.0);
uniform vec4 lip_col : source_color = vec4(0.86, 0.7, 0.48, 1.0);

float hash(float v) {
	return fract(sin(v * 12.9898 + seed * 61.0) * 43758.5453);
}

float vn1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f);
}

// 금까지: 1 = 금 위.
float cracks(vec2 q, float open) {
	float r = length(q);
	float a = atan(q.y, q.x);
	float m = 0.0;
	for (int i = 0; i < 9; i++) {
		float k = float(i);
		float len = (0.55 + 0.45 * hash(k + 3.0)) * open;
		float at = (k + 0.7 * hash(k)) * 0.69813 + (vn1(r * 7.0 + k * 13.0) - 0.5) * 0.42;
		float d = abs(mod(a - at + 3.14159, 6.28318) - 3.14159) * r;
		float w = 0.021 * (1.0 - r / max(len, 0.01)) * (0.6 + 0.8 * vn1(r * 16.0 + k * 5.0));
		m = max(m, step(r, len) * (1.0 - smoothstep(w, w + 0.007, d)));
		// 가지: 절반쯤에서 옆으로 하나
		float from = len * (0.35 + 0.2 * hash(k + 8.0));
		float side = at + (hash(k + 5.0) > 0.5 ? 1.0 : -1.0) * (r - from) * 1.1;
		float db = abs(mod(a - side + 3.14159, 6.28318) - 3.14159) * r;
		float wb = 0.012 * (1.0 - r / max(len * 0.85, 0.01));
		m = max(m, step(from, r) * step(r, len * 0.85) * (1.0 - smoothstep(wb, wb + 0.006, db)));
	}
	return m;
}

void fragment() {
	vec2 q = UV / vec2(reach, reach * 0.52);
	float r = length(q);
	float open = 1.0 - pow(1.0 - clamp(t / 0.12, 0.0, 1.0), 3.0);
	float m = cracks(q, open);
	float lip = clamp(cracks(q - vec2(0.004, 0.018), open) - m, 0.0, 1.0);
	float bowl = (1.0 - smoothstep(0.1, 0.5 + 0.12 * vn1(atan(q.y, q.x) * 3.0), r)) * 0.5 * open;
	float a = max(max(m * 0.92, lip * 0.6), bowl);
	COLOR = vec4(mix(dark_col.rgb, lip_col.rgb, lip * (1.0 - m)), a * (1.0 - smoothstep(life * 0.6, life, t)));
}
