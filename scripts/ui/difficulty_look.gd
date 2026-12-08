class_name DifficultyLook
extends RefCounted
## 난이도가 한눈에 보이게 (사용자 12-08 "보통·어려움·지옥을 바꿔도 … 배경색이랑 이런 거 바꿔서 어려움인지 지옥인지 보이게"):
##  - 전장 고르기 바탕: 보통 = 지금 그대로, 어려움 = 저녁 쪽빛 (위에서 번짐), 지옥 = 먹빛 + 아래에서 숯불 주황 번짐.
##  - 도장·인장 먹: 깬 패의 이김 도장 (보통은 예전 인주, 어려움 쪽빛, 지옥 숯불), 난이도 단추 테, 판 중 작은 인장.
##  - 판 중: 왼쪽 위 영웅 묶음 옆 작은 인장 하나 (읽기 전용, 한 손 규칙) — 붓 테 + 단계만큼 붓 획 (1·2·3), 글 없음.
## 색·번짐 자리는 데이터 (DifficultyData.screen_tint·wash_*·seal_ink). 붓 그림만 (InkPaint 번짐·테, Ink 획).

## 판 중 작은 인장: 영웅 초상(HeroBadge, 가운데 (70, 72) 반지름 50) 오른쪽 위, 우두머리 띠(x 200부터) 앞.
const HUD_AT := Vector2(150.0, 40.0)
const HUD_R := 20.0


## 단계(0 보통·1 어려움·2 지옥)의 데이터 (없으면 보통 칸, 그것도 없으면 null).
static func of_level(level: int) -> DifficultyData:
	var list := DifficultyList.get_default()
	if list == null:
		return null
	var low: DifficultyData = null
	for e in list.entries:
		if e and e.level == level:
			return e
		if e and (low == null or e.level < low.level):
			low = e
	return low


## 전장 고르기 바탕: 색 판 + (있으면) 붓 번짐 하나.
static func backdrop(c: CanvasItem, vp: Vector2, e: DifficultyData) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, vp), e.screen_tint if e else Color(0.05, 0.04, 0.04, 0.97))
	if e and e.wash_color.a > 0.0:
		InkPaint.wash(c, Vector2(vp.x * e.wash_at.x, vp.y * e.wash_at.y), vp.y * e.wash_radius, e.wash_color)


## 깬 패의 이김 도장 먹: 보통은 예전 인주 (StageCardDrawer.INK_RED), 위 단계는 그 단계 인장 먹.
static func stamp_ink(e: DifficultyData) -> Color:
	return e.seal_ink if e and e.level > 0 else StageCardDrawer.INK_RED


## 작은 난이도 인장 (판 중 HUD): 먹 번짐 판 + 붓 테 + 단계+1개의 세로 붓 획 (종이 색).
static func seal(c: CanvasItem, ctr: Vector2, r: float, e: DifficultyData) -> void:
	if e == null:
		return
	InkPaint.wash(c, ctr, r * 1.05, Color(e.seal_ink, 0.85))
	InkPaint.ring(c, ctr, r + 2.0, Color(e.seal_ink, 0.95))
	var n := e.level + 1
	for k in n:
		var x := ctr.x + (k - (n - 1) * 0.5) * r * 0.42
		Ink.stroke(c, Vector2(x + 1.5, ctr.y - r * 0.5), Vector2(x - 1.5, ctr.y + r * 0.5), r * 0.26, Color(Ink.PAPER, 0.95))


## 판 중 인장 (Hud 영웅 묶음 층이 부른다): 고른 난이도(스포너의 difficulty_mode)로.
static func hud_seal(c: CanvasItem, level: int) -> void:
	seal(c, HUD_AT, HUD_R, of_level(level))
