class_name StageCardRecord
extends RefCounted
## 전장 패 아래 기록 한 줄 (사용자 12-08): 고른 난이도로 본 그 영웅의 가장 빠른 시간 + 인장(무패·무상, RunRecords).
## 그 전장·난이도에 으뜸 다섯이 있으면 줄 끝에 작은 두루마리 — 그 줄을 누르면 으뜸 다섯을 펼친다 (RecordScroll).
## 그 난이도 기록이 아직 없으면: 보통은 예전 기록 줄 (StageCardDrawer.record_line, 옛 저장 = 보통), 위 단계는 비움.

const PX := 19
const SEAL_R := 17.0
## 인장 먹 (금빛 먹 — 붉은 먹은 적 예고 전용).
const SEAL_INK := Color(0.82, 0.66, 0.3)


## 누를 자리: 패 글 칸 아래쪽 (오른쪽 도장 칸 앞까지), 손가락 높이 48.
static func rect(r: Rect2) -> Rect2:
	var x := r.position.x + r.size.y + 8.0
	return Rect2(x, r.position.y + 156.0, r.end.x - 150.0 - x, 48.0)


## 이 칸에 펼칠 으뜸 다섯이 있나.
static func has_board(stage_id: StringName, level: int) -> bool:
	return not RunRecords.board(stage_id, level).is_empty()


## 글 한 줄: "가장 빨리 3:52" (그 난이도), 없으면 보통은 예전 줄, 위 단계는 "".
static func line(player: HeroData, stage_id: StringName, level: int) -> String:
	if player == null:
		return ""
	var b := RunRecords.best(player.id, stage_id, level)
	if float(b.get("t", 0.0)) > 0.0:
		return Loc.t("가장 빨리 %s") % RunRecords.clock(float(b["t"]))
	return StageCardDrawer.record_line(player, stage_id) if level <= 0 else ""


static func draw(c: CanvasItem, r: Rect2, player: HeroData, stage_id: StringName, level: int) -> void:
	var at := Vector2(r.position.x + r.size.y + 8.0, r.position.y + 182.0)
	var text := line(player, stage_id, level)
	if text != "":
		UiStyle.text(c, UiStyle.BODY_FONT, at, text, PX, Color(UiStyle.GOLD, 0.8), -1, Color(0, 0, 0, 0.6), 3)
		at.x += UiStyle.BODY_FONT.get_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x + 12.0
	var b := RunRecords.best(player.id, stage_id, level) if player else {}
	for k in [["nofall", "무패"], ["nohit", "무상"]]:
		if bool(b.get(k[0], false)):
			seal(c, at + Vector2(SEAL_R, -6.0), k[1])
			at.x += SEAL_R * 2.0 + 8.0
	if has_board(stage_id, level):
		scroll_glyph(c, at + Vector2(14.0, -6.0))


## 작은 글 인장: 붓 테 + 가운데 두 글자 (금빛 먹).
static func seal(c: CanvasItem, ctr: Vector2, word: String, r: float = SEAL_R) -> void:
	InkPaint.wash(c, ctr, r, Color(0.1, 0.07, 0.05, 0.7))
	InkPaint.ring(c, ctr, r + 1.0, Color(SEAL_INK, 0.95))
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(ctr.x - r * 1.6, ctr.y + r * 0.3), word, roundi(r * 0.76), SEAL_INK, r * 3.2,
		Color(0, 0, 0, 0.0), 0)


## 말린 두루마리 (누르면 펼침): 굵은 붓 획 하나 + 양 끝 막대.
static func scroll_glyph(c: CanvasItem, ctr: Vector2) -> void:
	Ink.stroke(c, ctr + Vector2(-12, 0), ctr + Vector2(12, 0), 10.0, Color(UiStyle.PAPER, 0.8))
	for s in [-1.0, 1.0]:
		Ink.stroke(c, ctr + Vector2(13.0 * s, -8.0), ctr + Vector2(13.0 * s, 8.0), 4.0, Color(UiStyle.GOLD, 0.9))
