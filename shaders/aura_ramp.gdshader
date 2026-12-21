shader_type canvas_item;
// 거인 기운 붓 획 물들이기 (12-21 astra 합의): 회색 명도 그림을 먹 → 원소색 → 빛으로.
// 꼭짓점 색: r = 원소색이 번진 몫, g = 빛이 켜진 몫, a = 불투명도 (그어짐 차례 먹 → 색 → 빛).
uniform vec3 ink : source_color = vec3(0.13, 0.1, 0.07);
uniform vec3 mid : source_color = vec3(0.91, 0.47, 0.14);
uniform vec3 light : source_color = vec3(1.0, 0.84, 0.54);
// 원소색이 번지기 시작하는·다 번지는 명도 (어두운 전장에서 먹이 묻히면 낮춘다: 그을음 속이 잉걸불처럼).
uniform float mid_from = 0.15;
uniform float mid_to = 0.55;
varying vec4 phase;

void vertex() {
	phase = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float v = dot(t.rgb, vec3(0.3333));
	vec3 base = mix(ink, mid, smoothstep(mid_from, mid_to, v));
	vec3 lit = mix(base, light, smoothstep(0.6, 0.9, v));
	COLOR = vec4(mix(ink, mix(base, lit, phase.g), phase.r), t.a * phase.a);
}
