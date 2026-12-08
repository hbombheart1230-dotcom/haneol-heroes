class_name ResultRecord
extends RefCounted
## 이긴 판 결과 화면 아래 기록 띠 (사용자 12-08): "깬 시간 3:52 · 쓰러짐 0 · 맞음 3" + 새 기록 · 무패 · 무상 인장.
## 쓰러짐 = 이 전장·난이도에서 이기기 전 진 판 수, 맞음 = 이 판에 맞은 수 (RunRecords). 으뜸 다섯에 들면 그 아래 InitialsCarve.

const H := 124.0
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
		marks.append("무패")
	if bool(r.get("nohit", false)):
		marks.append("무상")
	var x := b.get_center().x - (marks.size() - 1) * 55.0
	for m: String in marks:
		var ctr := Vector2(x, b.position.y + 86)
		if m == "새 기록":  # 금빛 붓글씨 + 붓 밑줄
			Ink.stroke(c, ctr + Vector2(-40, 12), ctr + Vector2(40, 10), 6.0, Color(UiStyle.GOLD, 0.8))
			UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(ctr.x - 50, ctr.y + 6), m, 24, UiStyle.GOLD, 100.0)
		else:
			StageCardRecord.seal(c, ctr, m, 26.0)
		x += 110.0
