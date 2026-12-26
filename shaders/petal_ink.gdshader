shader_type canvas_item;
// 꽃잎 섞인 먹 획 (사임당 화폭 휘감기, CanvasSwirl 32): 먹은 정점 색으로 짙게 물들이고, 그 안의 밝은 꽃잎만 분홍으로 살린다.
// 통째로 물들이면 꽃잎이 연보라 점으로 보였다 (메인 12-25). 화면 읽기 없음.

uniform vec3 petal = vec3(1.35, 0.85, 1.0);  // 꽃잎에 곱하는 빛
varying vec4 ink;

void vertex() {
	ink = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float bright = smoothstep(0.45, 0.53, (t.r + t.g + t.b) / 3.0);
	COLOR = vec4(min(t.rgb * mix(ink.rgb, petal, bright), vec3(1.0)), t.a * ink.a);
}
