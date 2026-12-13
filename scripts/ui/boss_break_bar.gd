class_name BossBreakBar
extends RefCounted
## 우두머리 무력화 게이지 (BossBreak): 체력 막대 바로 아래 왼쪽에 먹 획 막대 하나 (왼쪽 위 읽기 전용 HUD 규칙).
## 남은 게이지가 줄어들고, 무력화 동안은 빈 막대 위에 금빛 '무력화' 글자가 맥박 친다. 빨강은 쓰지 않는다 (적 예고 전용).

const FILL := Color(0.62, 0.74, 0.86)  # 쪽빛 (붉은 체력 막대·예고와 다르게)
const BROKEN := Color(1.0, 0.82, 0.28)
const H := 12.0
const GAP := 12.0
const W_FRAC := 0.5
const LABEL := "무력화"


static func draw(c: CanvasItem, hp_rect: Rect2, b: Enemy) -> void:
	var k := BossBreak.ratio(b)
	if k < 0.0:
		return
	var r := Rect2(hp_rect.position.x, hp_rect.end.y + GAP, hp_rect.size.x * W_FRAC, H)
	paint(c, r, b, k, 4.0)
	if BossBreak.broken(b):
		var a := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 90.0)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x + 6.0, r.end.y + 2.0), Loc.t(LABEL), 26, Color(BROKEN, a), r.size.x,
			Color(0, 0, 0, 0.9), 8)


## 남은 게이지 k 막대 (먹 획 바탕 + 쪽빛) + 방금 깎인 자리. 필살 앞 큰 막대(BigBeatCueView)도 같은 그림.
static func paint(c: CanvasItem, r: Rect2, b: Enemy, k: float, pad: float, back_a: float = 0.85) -> void:
	var st := InkUiStyle.default()
	var cut := BossSkillBreak.cut(b)
	if cut.is_empty():
		InkPaint.bar(c, r, k, FILL, Color(1, 1, 1, back_a), pad, Color(st.bar_under, 0.5 * back_a))
	else:
		InkPaint.bar(c, r, 0.0, FILL, Color(1, 1, 1, back_a), pad, Color(st.bar_under, 0.5 * back_a))
		_cut(c, r, k, float(cut[0]), float(cut[1]), BossSkillBreak.data_of(b))


## 기술이 깎은 자리 (BossSkillBreak, 메인 12-13 '뚝 떨어짐'): 깎인 몫(k~from)이 한지빛 붓 획으로 남아 t에 걸쳐 바래고,
## 깎인 끝에 먹 방울 하나가 튀었다 가라앉는다. 금빛(무력화 성공)·빨강(적 예고)은 안 쓴다. 그리기 호출은 측정 0~+1 (그 0.5초만, tools/perf/skill_break_cost.gd).
static func _cut(c: CanvasItem, r: Rect2, k: float, from: float, t: float, d: SkillBreakData) -> void:
	var a := 1.0 if t < d.flash_hold else (1.0 - t) / maxf(1.0 - d.flash_hold, 0.01)  # 잠깐 그대로 → 바램
	for i in d.flash_passes:  # 붓 획 그림은 속이 반쯤 비쳐 두 번 겹쳐야 또렷 (광폭 테두리와 같음)
		InkPaint.fill_part(c, r, from, Color(d.flash_color, d.flash_color.a * a))
	InkPaint.fill_part(c, r, k, FILL)
	if d.splat_k > 0.0:
		var s := H * d.splat_k * (1.0 + d.splat_grow * (1.0 - a))
		InkPaint.stamp(c, InkPaint.DOT, Vector2(r.position.x + r.size.x * k, r.get_center().y), d.splat_angle, Vector2(s, s * d.splat_squash),
			Color(d.splat_color, d.splat_color.a * a))


## 다시 그릴지 볼 열쇠 (BossBarView): 게이지가 2%씩 바뀔 때·무력화가 켜지고 꺼질 때·기술이 깎은 자리가 바래는 동안(8칸).
static func redraw_key(b: Enemy) -> Array:
	if b == null:
		return []
	var cut := BossSkillBreak.cut(b)
	return [snappedf(BossBreak.ratio(b), 0.02), BossBreak.broken(b), -1 if cut.is_empty() else floori(float(cut[1]) * 8.0)]
