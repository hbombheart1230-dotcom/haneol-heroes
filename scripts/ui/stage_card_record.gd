class_name StageCardRecord
extends RefCounted
## 전장 패 아래 기록 한 줄 (사용자 12-08): 고른 난이도로 본 그 영웅의 가장 빠른 시간 + 짧은 표시 "첫 도전"·"안 맞음"
## (RunRecords nofall·nohit, 쉬운 말 — 메인 12-08).
## 그 전장·난이도에 으뜸 다섯이 있으면 줄 끝에 작은 두루마리 — 그 줄을 누르면 으뜸 다섯을 펼친다 (RecordScroll).
## 그 난이도 기록이 아직 없으면: 보통은 예전 기록 줄 (StageCardDrawer.record_line, 옛 저장 = 보통), 위 단계는 비움.

const PX := UiStyle.NOTE_PX
const TAG_PX := UiStyle.NOTE_PX
## 표시 먹 (금빛 먹 — 붉은 먹은 적 예고 전용).
const TAG_INK := Color(0.82, 0.66, 0.3)


## 누를 자리: 패 글 칸 아래쪽 (오른쪽 도장 칸 앞까지). 풀이가 한 줄이든 두 줄이든 기록 줄(StageCardDrawer.base_y)을 덮는다.
static func rect(r: Rect2) -> Rect2:
	r = StageCardDrawer.core(r)
	var x := r.position.x + StageCardDrawer.TEXT_X
	return Rect2(x, r.position.y + 154.0, r.end.x - 150.0 - x, 60.0)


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


## 기록 줄에 그릴 것이 있나 (글·표시·두루마리).
static func shown(player: HeroData, stage_id: StringName, level: int) -> bool:
	return line(player, stage_id, level) != "" or has_board(stage_id, level)


## at = 줄의 왼쪽 밑줄.
static func draw(c: CanvasItem, at: Vector2, player: HeroData, stage_id: StringName, level: int) -> void:
	var text := line(player, stage_id, level)
	if text != "":
		UiStyle.text(c, UiStyle.BODY_FONT, at, text, PX, Color(UiStyle.GOLD, 0.9), -1, Color(0, 0, 0, 0.6), 3)
		at.x += UiStyle.BODY_FONT.get_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x + 12.0
	var b := RunRecords.best(player.id, stage_id, level) if player else {}
	for k in [["nofall", "첫 도전"], ["nohit", "안 맞음"]]:
		if bool(b.get(k[0], false)):
			at.x += tag(c, at, k[1], TAG_PX) + 10.0
	if has_board(stage_id, level):
		scroll_glyph(c, at + Vector2(14.0, -8.0))


## 쉬운 말 표시: 금빛 붓글씨 + 붓 밑줄 (at = 글 왼쪽 아래). 그린 너비를 돌려준다.
static func tag(c: CanvasItem, at: Vector2, word: String, px: int = TAG_PX, ink: Color = TAG_INK) -> float:
	var w := UiStyle.TITLE_FONT.get_string_size(Loc.t(word), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	Ink.stroke(c, at + Vector2(-2, px * 0.5 + 2.0), at + Vector2(w + 2, px * 0.5), maxf(px * 0.22, 2.5), Color(ink, 0.55))
	UiStyle.text(c, UiStyle.TITLE_FONT, at, word, px, ink, -1, Color(0, 0, 0, 0.6), 2)
	return w


## 말린 두루마리 (누르면 펼침): 굵은 붓 획 하나 + 양 끝 막대.
static func scroll_glyph(c: CanvasItem, ctr: Vector2) -> void:
	Ink.stroke(c, ctr + Vector2(-12, 0), ctr + Vector2(12, 0), 10.0, Color(UiStyle.PAPER, 0.8))
	for s in [-1.0, 1.0]:
		Ink.stroke(c, ctr + Vector2(13.0 * s, -8.0), ctr + Vector2(13.0 * s, 8.0), 4.0, Color(UiStyle.GOLD, 0.9))
