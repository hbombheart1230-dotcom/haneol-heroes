shader_type canvas_item;
// 젖은 이끼 덩이와 물방울 (OutburstFx, 33 오이당 떨치기): 씨앗에 따라 너덜한 덩이 셋에 하나, 나머지는 꼬리 끌리는 물방울. 앞 = +x.
// INSTANCE_CUSTOM.x = 하나마다 다른 꼴. 그림 파일·화면 읽기 없음 (gl_compatibility).

uniform vec4 ink : source_color = vec4(0.07, 0.12, 0.05, 1.0);
uniform vec4 moss : source_color = vec4(0.27, 0.47, 0.13, 1.0);
uniform vec4 lit : source_color = vec4(0.71, 0.82, 0.32, 1.0);
uniform vec4 water : source_color = vec4(0.60, 0.78, 0.62, 1.0);
uniform vec4 glint : source_color = vec4(0.93, 0.98, 0.88, 1.0);
uniform float clump_part = 0.45;

varying flat float own;

void vertex() {
	own = INSTANCE_CUSTOM.x;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.71, 31.17))) * 437.58);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float seed = own * 57.0;
	float n = noise(vec2(p.x * 3.0, p.y * 5.0) + seed);
	float fine = noise(vec2(p.x * 7.0, p.y * 14.0) + seed * 1.7);
	bool clump = own < clump_part;
	float e;
	vec3 c;
	if (clump) {  // 너덜한 덩이: 앞은 뭉툭하고 뒤로 올이 찢겨 나간다
		float w = 0.72 * sqrt(max(1.0 - pow(abs(p.x - 0.25) / (p.x > 0.25 ? 0.62 : 1.2), 2.0), 0.0));
		e = w - abs(p.y) - (n - 0.35) * 0.6 - fine * 0.95 * (1.0 - smoothstep(-0.8, 0.35, p.x)) - (fine - 0.5) * 0.3;
		c = mix(moss.rgb, lit.rgb, smoothstep(0.35, 0.7, fine) * (1.0 - smoothstep(-0.3, 0.6, p.y)));
		c = mix(c, glint.rgb, smoothstep(0.74, 0.86, noise(p * 6.0 + seed * 2.3)) * 0.7);  // 물기
	} else {  // 물방울: 앞이 둥글고 꼬리가 가늘게 끌린다
		float bend = (fract(own * 13.0) - 0.5) * 0.5;
		float y = p.y - bend * (1.0 - p.x) * (1.0 - p.x) * 0.25;
		float plump = 0.16 + 0.16 * fract(own * 29.0);  // 가는 튀김부터 굵은 방울까지
		float q = (p.x - 0.6) / 0.34;
		float head = plump * sqrt(max(1.0 - q * q, 0.0));
		float tail = plump * 0.8 * pow(clamp((p.x + 0.95) / 1.55, 0.0, 1.0), 1.3) * step(p.x, 0.62);
		e = max(head, tail) - abs(y) - (n - 0.5) * 0.2 - fine * 0.34 * (1.0 - smoothstep(-0.7, 0.45, p.x));  // 꼬리는 붓이 마르듯 끊긴다
		c = mix(moss.rgb, water.rgb, smoothstep(-0.9, 0.1, p.x));
		c = mix(c, glint.rgb, 1.0 - smoothstep(0.08, 0.17, length((vec2(p.x, y) - vec2(0.62, -0.1)) * vec2(0.8, 1.3))));
	}
	float aa = max(fwidth(e), 0.02);
	float shape = smoothstep(0.0, aa * 1.5, e);
	c = mix(ink.rgb, c, smoothstep(aa * 0.8, aa * 2.6, e));  // 가는 먹 테
	COLOR = vec4(c, shape * COLOR.a * (1.0 - smoothstep(0.94, 1.0, max(abs(p.x), abs(p.y)))));
}
