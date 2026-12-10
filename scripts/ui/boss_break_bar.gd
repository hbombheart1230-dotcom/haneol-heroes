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
	var st := InkUiStyle.default()
	InkPaint.bar(c, r, k, FILL, Color(1, 1, 1, 0.85), 4.0, Color(st.bar_under, 0.5))
	if BossBreak.broken(b):
		var a := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 90.0)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x + 6.0, r.end.y + 2.0), Loc.t(LABEL), 26, Color(BROKEN, a), r.size.x,
			Color(0, 0, 0, 0.9), 8)


## 다시 그릴지 볼 열쇠 (BossBarView): 게이지가 2%씩 바뀔 때·무력화가 켜지고 꺼질 때.
static func redraw_key(b: Enemy) -> Array:
	return [snappedf(BossBreak.ratio(b), 0.02), BossBreak.broken(b)] if b else []
