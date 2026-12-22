shader_type canvas_item;
// 발밑 도깨비불 붓 그림 물들이기 (12-22, GhostFire): 회색 명도 붓 획을 먹 → 진영색(꼭짓점 색) → 빛으로.
// aura_ramp와 같은 방식이되 색이 꼭짓점마다라 여러 진영 불을 한 번에 그린다. 아틀라스 아래 절반(번짐)은 진영색 그대로.
uniform vec3 ink : source_color = vec3(0.08, 0.07, 0.09);
uniform float mid_from = 0.05;
uniform float mid_to = 0.22;  // 몸 뒤라 먹은 테만, 속은 진영색이 먼저 (12-22)
// 밝은 속 빛: 진영색을 흰 쪽으로 이만큼.
uniform float light_mix = 0.5;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (UV.y > 0.5) {
		COLOR = vec4(tint.rgb, t.a * tint.a);
	} else {
		float v = dot(t.rgb, vec3(0.3333));
		vec3 base = mix(ink, tint.rgb, smoothstep(mid_from, mid_to, v));
		vec3 lit = mix(base, mix(tint.rgb, vec3(1.0), light_mix), smoothstep(0.55, 0.9, v));
		COLOR = vec4(lit, t.a * tint.a);
	}
}
