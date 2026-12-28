shader_type canvas_item;
// 뱃전 그림을 전장의 갑판으로 (GiantDeckFloorData, 명량 구루시마): 난간 밑줄(cut) 위는 그림 그대로, 그 앞은 배 옆면·물결 대신
// 높은 뱃전 그림의 갑판 널(planks)을 앞으로 늘여 깔고, 앞끝은 널마다 다른 길이의 붓결로 기함 바닥에 스며든다.
// 반복문·잡음 그림 없음 (널 번호 난수 + 널 그림의 결). 그림 읽기 둘.
uniform sampler2D planks : filter_linear, hint_default_transparent;
uniform vec2 cut = vec2(0.45);  // 화면에서 난간 밑줄이 놓이는 높이 (왼쪽 끝, 오른쪽 끝)
uniform vec2 art_cut = vec2(0.45);  // 원래 그림에서 난간 밑줄의 높이
uniform float squash = 1.0;  // 난간 키의 배율
uniform float drop = 0.0;  // 난간이 갑판 뒤로 가라앉은 길이
uniform float wood_cut = 0.45;  // 널이 시작되는 높이 (높음·낮음이 같아 난간이 바뀌어도 바닥은 그대로)
uniform vec2 rows = vec2(0.45, 0.6);  // 널 그림에서 널이 그려진 줄 (난간 쪽, 앞쪽)
uniform float reach = 0.5;  // 그 널을 앞으로 늘이는 길이
uniform float fan = 1.6;  // 앞으로 오며 널이 벌어지는 정도
uniform vec3 front_gain = vec3(1.0);  // 앞쪽 널 색 배율 (기함 바닥과 이어지게)
uniform float gain_at = 0.42;
uniform vec3 plank_mean = vec3(0.4);  // 널 그림의 평균 색
uniform float wet = 0.0;  // 널이 앞까지 젖어 어둡고 서늘한 정도 (낮아진 뱃전)
uniform vec3 wet_tint = vec3(0.7, 0.9, 1.0);
uniform float fade_at = 0.36;  // 스며들기 시작하는 앞 끝
uniform float fade_px = 0.15;
uniform float side = 0.16;  // 앞으로 오며 양옆이 안으로 드는 폭
uniform float show = 1.0;  // 난간의 짙기
uniform float wood_show = 1.0;  // 널의 짙기
uniform float leave = 0.0;  // 대장이 쓰러진 뒤 널이 물러난 정도: 앞 끝의 붓결이 난간 쪽으로 걷힌다

void fragment() {
	float d = UV.y - mix(cut.x, cut.y, UV.x);
	float rail_v = mix(art_cut.x, art_cut.y, UV.x) + min(d, 0.0) / squash - drop;
	vec4 rail = texture(TEXTURE, vec2(UV.x, rail_v));
	rail.a *= step(0.0, rail_v) * show;
	float r = d;
	d = UV.y - wood_cut;
	float v = mix(rows.x, rows.y, clamp(abs(d) / reach, 0.0, 1.0));  // 기운 난간이 더 물러난 쪽은 결을 되비쳐 잇는다
	float u = 0.5 + (UV.x - 0.5) * (1.0 + fan * (v - rows.x)) / (1.0 + fan * d);
	vec3 wood = texture(planks, vec2(u, v)).rgb;
	float grain = dot(wood, vec3(0.2126, 0.7152, 0.0722));
	wood = mix(wood, plank_mean, 0.5 * smoothstep(0.1, gain_at, d) * (1.0 - wet));  // 앞쪽은 결을 눌러 기함 바닥 사이에서 번쩍이지 않게
	wood *= mix(vec3(1.0), front_gain, smoothstep(0.0, gain_at, d) * (1.0 - wet)) * mix(vec3(1.0), wet_tint, wet);
	float plank = fract(sin(floor(u * 46.0) * 12.9898) * 43758.5453) - 0.5;
	float edge = fade_at + 0.07 * plank + 0.35 * (grain - 0.42);
	edge = mix(edge, -0.1, leave);
	float a = 1.0 - smoothstep(edge - fade_px * 0.6, edge + fade_px * 0.4, d);
	float in_x = min(UV.x, 1.0 - UV.x) - side * smoothstep(0.23, 0.36, d) + 0.03 * (1.0 - smoothstep(0.0, 0.1, d)) + 0.04 * plank * smoothstep(0.02, 0.1, d);
	a *= smoothstep(0.0, 0.04, in_x) * wood_show * (1.0 - smoothstep(0.45, 0.8, leave));  // 물러나며 먹이 묽어진다 (끝에 널 한 줄이 계단 위에 떠 남지 않게)
	COLOR = mix(rail, vec4(wood, a), smoothstep(-0.004, 0.004, r));
}
