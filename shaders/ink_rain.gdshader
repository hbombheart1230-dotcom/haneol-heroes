shader_type canvas_item;
render_mode blend_premul_alpha;
// 먹비 장막 (RainCurtain): 원 안에만 쏟아지는 먹 빗줄기와 젖은 바닥. 네모 하나, 그리기 한 번. UV -1~1 = 장막 반지름 (위로는 1.7까지).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float fade = 1.0;
uniform float spread = 1.0; // 젖은 바닥이 가운데에서 번져 나간 몫 (내려앉을 때 0 → 1)
uniform vec4 ink : source_color = vec4(0.05, 0.05, 0.07, 1.0);
uniform vec4 wet : source_color = vec4(0.2, 0.22, 0.27, 1.0);
uniform vec4 gleam : source_color = vec4(0.72, 0.78, 0.84, 1.0);

float rnd(float n) {
	return fract(sin(n * 12.9898 + 4.1) * 43758.5453);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y * 2.7 - 1.7);
	float n = texture(noise_tex, p * 0.32 + 0.4).r;
	// 젖은 바닥: 가장자리가 번진 먹
	float n2 = texture(noise_tex, p * 1.1 + 0.1).r;
	float d = length(p) / max(mix(0.3, 1.0, spread), 0.01) + (n - 0.5) * 0.5 + (n2 - 0.5) * 0.22;
	float pool = (1.0 - smoothstep(0.86, 0.95, d)) * mix(0.2, 0.42, smoothstep(0.4, 0.92, d)) * (0.7 + 0.6 * n2);
	vec3 c = mix(wet.rgb, ink.rgb, smoothstep(0.5, 0.95, d));
	float a = pool;
	// 빗줄기 세 겹
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float cols = 9.0 + fk * 4.0;
		float slant = p.x + p.y * 0.12;
		float cx = floor(slant * cols);
		float id = cx + fk * 57.0;
		float beat = age * (2.3 + rnd(id) * 1.4) + rnd(id + 9.0);
		float turn = floor(beat);
		float u = fract(beat);
		float x0 = (cx + 0.5) / cols;
		float chord = sqrt(max(0.9 - x0 * x0, 0.0));
		float land = mix(-chord, chord, rnd(id * 3.7 + turn * 5.1));
		float head = land - (0.62 - u) * 3.4;
		float len = 0.42 + 0.3 * rnd(id + 3.0);
		float along = (min(head, land) - p.y) / len;
		float side = abs(fract(slant * cols) - 0.5) * 2.0;
		float w = 0.42 * (1.0 - along * 0.8);
		float drop = step(0.0, along) * step(along, 1.0) * step(head, land + len) * (1.0 - smoothstep(w - 0.2, w, side)) * step(0.02, chord);
		c = mix(c, mix(gleam.rgb, ink.rgb, smoothstep(0.0, 0.22, along)), drop * 0.95);
		a = max(a, drop * (1.0 - 0.4 * along));
		// 떨어진 자리에 튄 방울
		float since = (head - land) / 3.4;
		vec2 q = vec2((slant * cols - cx - 0.5) / cols, p.y - land) / (0.035 + max(since, 0.0) * 0.55);
		float ring = step(0.0, since) * step(since, 0.14) * (1.0 - smoothstep(0.75, 1.0, length(q * vec2(1.0, 1.8)))) * step(0.02, chord);
		c = mix(c, gleam.rgb, ring * 0.7);
		a = max(a, ring * 0.7);
	}
	a *= fade;
	COLOR = vec4(c * a, a);
}
