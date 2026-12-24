class_name ResultRecord
extends RefCounted
## 이긴 판 결과 화면 아래 기록 띠 (사용자 12-08): "깬 시간 3:52 · 쓰러짐 0 · 맞음 3" + 새 기록 · 첫 도전에 이김 · 한 대도 안 맞음 (쉬운 말, 메인 12-08).
## 쓰러짐 = 이 전장·난이도에서 이기기 전 진 판 수, 맞음 = 이 판에 맞은 수 (RunRecords). 으뜸 다섯에 들면 그 아래 InitialsCarve.

const H := 164.0
const GAP := 16.0


## 띠 자리: 결과 판 바로 아래.
static func rect(panel: Rect2) -> Rect2:
	return Rect2(panel.position.x, panel.end.y + GAP, panel.size.x, H)


## 기록 한 줄.
static func line(r: Dictionary) -> String:
	return Loc.t("깬 시간 %s   ·   쓰러짐 %d   ·   맞음 %d") % [RunRecords.clock(float(r.get("t", 0.0))), int(r.get("f", 0)),
		int(r.get("x", 0))]


static func draw(c: CanvasItem, panel: Rect2, r: Dictionary) -> void:
	if r.is_empty():
		return
	var b := rect(panel)
	UiStyle.panel(c, b, UiStyle.LACQUER, UiStyle.GOLD_DIM)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(b.position.x, b.position.y + 44), line(r), 26, UiStyle.PAPER, b.size.x)
	var marks: Array = []
	if bool(r.get("new_best", false)):
		marks.append("새 기록")
	if bool(r.get("nofall", false)):
		marks.append("첫 도전에 이김")
	if bool(r.get("nohit", false)):
		marks.append("한 대도 안 맞음")
	var widths := marks.map(func(m: String) -> float: return UiStyle.TITLE_FONT.get_string_size(Loc.t(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x)
	var total := 0.0
	for w: float in widths:
		total += w + 28.0
	var x := b.get_center().x - (total - 28.0) * 0.5
	for i in marks.size():  # 금빛 붓글씨 + 붓 밑줄, 가운데 맞춤
		StageCardRecord.tag(c, Vector2(x, b.position.y + 94), marks[i], 24, UiStyle.GOLD)
		x += widths[i] + 28.0
	TitleSeal.draw(c, b, r)  # 칭호 한 줄·다음 목표 (12-24)