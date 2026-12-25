class_name SettingsSense
extends RefCounted
## 설정 "내닫기 감도"·"기 모으기 시작" 줄의 나란한 다섯 단추 (1 2 3 4 5, 사용자 12-25). 한 번 누르면 바로 그 단계.
## 단추 n = 저장 값 n-1 (0 둔감 … 4 가장 민감): 옛 저장은 그대로 맞고 다섯째만 새로 더했다. 왼쪽 끝 아래 "둔감", 오른쪽 끝 아래 "민감".
## 그림은 전장 패의 붓 점과 같은 붓 (InkPaint 먹 번짐 + 붓 고리): 고른 단추까지 금빛으로 채워지고 나머지는 붓 고리만.

const COUNT := 5
## 단추 하나의 높이·가장 좁은 폭 (720 너비 화면 2배율 폰에서 48dp = 96, 폴드 안쪽에서도 그 이상).
const SLOT_H := 96.0
const SLOT_MIN_W := 96.0
const GAP := 6.0
const LABEL_H := 46.0  # 줄 이름이 차지하는 윗부분
const ROW_H := 150.0  # 이름 + 단추 + 아래 여백 (줄 사이 6 포함)
const DOT := 27.0


## 줄 안 k번째 (0~4) 단추 자리. r = SettingsScreen.row_rect(줄).
static func slot(r: Rect2, k: int) -> Rect2:
	var w := maxf((r.size.x - GAP * (COUNT - 1)) / COUNT, SLOT_MIN_W)
	var span := w * COUNT + GAP * (COUNT - 1)
	var x0 := r.position.x + (r.size.x - span) * 0.5
	return Rect2(x0 + k * (w + GAP), r.position.y + LABEL_H, w, SLOT_H)


## 누른 자리가 몇 번째 단추인지 (0~4, 아니면 -1). 단추 사이 틈은 가까운 쪽 단추로.
static func hit(r: Rect2, pos: Vector2) -> int:
	for k in COUNT:
		if slot(r, k).grow_individual(GAP * 0.5, 0.0, GAP * 0.5, 0.0).has_point(pos):
			return k
	return -1


static func draw(c: CanvasItem, r: Rect2, selected: int) -> void:
	for k in COUNT:
		var s := slot(r, k)
		if UiProbe.on:
			UiProbe.box(c, s, "button")
		var ctr := Vector2(s.get_center().x, s.position.y + 36.0)
		var on := k <= selected
		if on:
			InkPaint.wash(c, ctr, DOT * 1.15, Color(UiStyle.GOLD, 0.95 if k == selected else 0.78))
		InkPaint.ring(c, ctr, DOT * 1.3, Color(UiStyle.CELADON if k == selected else UiStyle.GOLD, 0.95 if on else 0.55))
		var col := UiStyle.INK if on else Color(UiStyle.PAPER, 0.85)
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(s.position.x, ctr.y + 11.0), str(k + 1), 32, col, s.size.x,
			Color(UiStyle.PAPER, 0.4) if on else Color(0, 0, 0, 0.75), 3 if on else 5)
		if k == 0 or k == COUNT - 1:
			var word := "둔감" if k == 0 else "민감"
			UiStyle.text(c, UiStyle.BODY_FONT, Vector2(s.position.x, s.end.y - 8.0), word,
				UiStyle.fit_px(UiStyle.BODY_FONT, word, 24, s.size.x), Color(UiStyle.PAPER, 0.75), s.size.x)
