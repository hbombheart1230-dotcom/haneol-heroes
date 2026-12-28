shader_type canvas_item;
// 사슬 고리 아틀라스 (kur_link_atlas.png: 4×2 칸, 칸마다 고리 한 장 — 0 납작, 1 옆면, 2~7 각도·닳음·녹·휨 변형).
// INSTANCE_CUSTOM.x = 칸 번호. MultiMesh 한 번에 모든 고리를 그리기 위해 (ChainLinks).
uniform vec2 grid = vec2(4.0, 2.0);
// 한쪽 가장자리에만 비치는 빛 (37 노량 불빛): 그쪽 바로 옆이 빈 곳이면 물든다. a = 0 끔. rim_w = 칸의 몫.
uniform vec4 rim : source_color = vec4(0.0);
uniform float rim_w = 0.05;
varying vec3 tint;
varying flat vec2 cell_at;

void vertex() {
	float idx = INSTANCE_CUSTOM.x;
	vec2 cell = vec2(mod(idx, grid.x), floor(idx / grid.x));
	UV = (UV + cell) / grid;
	cell_at = cell / grid;
	tint = COLOR.rgb;
}

void fragment() {
	if (rim.a > 0.0) {
		vec2 side = clamp(UV - vec2(rim_w, 0.0) / grid, cell_at, cell_at + 1.0 / grid);
		COLOR.rgb = mix(COLOR.rgb, rim.rgb * tint, rim.a * (1.0 - texture(TEXTURE, side).a));
	}
}
