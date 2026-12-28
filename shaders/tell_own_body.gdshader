shader_type canvas_item;
// 예고(테·영웅 가까운 채움)는 몸보다 위 층이라 치는 적의 치켜든 몸짓을 덮는다 (12-29): 그 적의 몸 자리에서만 옅게.
// 영웅 둘레(hero_keep)는 늘 그대로 — 맞는 자리의 읽힘은 안 약해진다. 자리는 모두 전장 좌표(px).
uniform vec2 body = vec2(0.0);
uniform vec2 body_r = vec2(40.0, 78.0);
uniform float own_alpha = 1.0; // 몸 한가운데의 진하기 (1 = 끔)
uniform float soft = 0.35; // 타원 가장자리에서 스며드는 몫
uniform vec2 hero = vec2(0.0);
uniform vec2 hero_keep = vec2(45.0, 80.0); // 이 안은 그대로 .. 이 밖부터 옅어질 수 있음
uniform vec2 cut_dir = vec2(0.0); // 둘째 안: 이 방향으로
uniform vec2 cut_from = vec2(0.0); // 이 자리부터 그린다 (cut_dir이 0이면 끔)
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float inside = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, length((at - body) / body_r));
	float far = smoothstep(hero_keep.x, hero_keep.y, distance(at, hero));
	COLOR.a *= mix(1.0, own_alpha, inside * far);
	if (dot(cut_dir, cut_dir) > 0.0) {
		COLOR.a *= smoothstep(-4.0, 4.0, dot(at - cut_from, cut_dir));
	}
}
