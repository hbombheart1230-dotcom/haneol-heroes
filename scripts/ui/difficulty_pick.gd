class_name DifficultyPick
extends RefCounted
## 전장 고르기 아래 줄 오른쪽 끝(엄지 자리)의 난이도 단추: 누를 때마다 보통 → 어려움 → 지옥 → 보통 (열린 단계만).
## 고른 값은 GameSettings.difficulty_id에 저장되고, 판 시작 때 RunConfig.difficulty_level로 넘어간다.
## 열림은 전장마다 (DifficultyUnlock: 보이는 캠페인의 주인 owner, 지금 영웅 hero). 닫힌 단계가 있으면 단추 아래 줄에
## 자물쇠와 여는 조건 한 줄 (DifficultyData.unlock_hint, 사용자 2026-12-01).
## 목록·이름·풀이는 data/difficulty/list.tres. 그림만 여기서 그린다 (붉은 먹은 적 위험 전용이라 쓰지 않음).

const WIDTH := 170.0


static func rect(vp: Vector2) -> Rect2:
	return Rect2(vp.x - 24.0 - WIDTH, vp.y - StageSelect.ROW_UP, WIDTH, StageSelect.ROW_H)


## 단추를 한 번 누름: 이 전장에서 열린 다음 단계로 바꾸고 저장. 바뀐 단계의 id.
static func press(hero: HeroData = null, owner: HeroData = null, progress: CampaignProgress = null) -> StringName:
	var list := DifficultyList.get_default()
	var cur := DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, owner, progress, list)
	GameSettings.difficulty_id = list.next_id(cur, func(e: DifficultyData) -> bool:
		return DifficultyUnlock.is_open(e, hero, owner, progress, list))
	GameSettings.save_settings()
	return GameSettings.difficulty_id


## 이 전장에서 아직 닫힌 가장 낮은 단계 (없으면 null): 단추 아래 줄 안내.
static func next_locked(hero: HeroData, owner: HeroData, progress: CampaignProgress) -> DifficultyData:
	var list := DifficultyList.get_default()
	var best: DifficultyData = null
	for e in list.entries:
		if e and not DifficultyUnlock.is_open(e, hero, owner, progress, list) and (best == null or e.level < best.level):
			best = e
	return best


static func draw(c: CanvasItem, r: Rect2, pressed: bool, hero: HeroData = null, owner: HeroData = null,
		progress: CampaignProgress = null) -> void:
	var list := DifficultyList.get_default()
	var e := list.entry(DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, owner, progress, list))
	if e == null:
		return
	var ink := e.seal_ink.lightened(0.2) if e.level > 0 else UiStyle.GOLD  # 단계마다 테·이름 먹 (어려움 쪽빛, 지옥 숯불, 12-08)
	UiStyle.press_panel(c, r, pressed, ink)
	var side := c is Control and "expedition" in c and StageSelectTabs.side_on(c)  # 무한 갈래: 적장 사냥은 늘 보통에서 시작해 저절로 오르니 이 단추는 끝없는 싸움의 것 (12-26)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 28), "끝없는 싸움 난이도" if side else "난이도", UiStyle.NOTE_PX,
		Color(UiStyle.PAPER, 0.75), r.size.x, Color(0, 0, 0, 0.6), 3)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + 65), e.title, 38, ink, r.size.x)
	var locked := next_locked(hero, owner, progress)
	if locked == null:
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 97), "눌러서 바꾼다", UiStyle.BODY_PX,
			Color(UiStyle.PAPER, 0.7), r.size.x, Color(0, 0, 0, 0.6), 2)
		return
	# 단추 위에 자물쇠 + "<단계>: <여는 조건>" 한 줄 (단추 폭보다 길어 위로 띄운다)
	var line := lock_line(locked, progress)
	var y := r.position.y - 11.0
	var w := UiStyle.BODY_FONT.get_string_size(Loc.t(line), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.BODY_PX).x
	var x := r.end.x - w
	lock_icon(c, Vector2(x - 16.0, y - 9.0), Color(UiStyle.PAPER, 0.75))
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, y), line, UiStyle.BODY_PX, Color(UiStyle.PAPER, 0.8), -1, Color(0, 0, 0, 0.7), 3)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 97), "눌러서 바꾼다", UiStyle.BODY_PX,
		Color(UiStyle.PAPER, 0.7), r.size.x, Color(0, 0, 0, 0.6), 2)


## 닫힌 단계 한 줄: 살 수 있는 사람에게는 "전체판에서 열림", 아직 하나도 못 이겼으면 누를 때와 같은 여는 조건 (StageSelect.press, 12-25).
static func lock_line(e: DifficultyData, progress: CampaignProgress) -> String:
	var buy := FullUnlock.difficulty_locked(e.level) and StageSelectBuy.won_any(progress)
	return "%s · %s" % [Loc.t(e.title), Loc.t(FullUnlock.LOCK_LABEL if buy else e.unlock_hint)]


## 작은 자물쇠 (가운데 at, 높이 약 16px).
static func lock_icon(c: CanvasItem, at: Vector2, col: Color) -> void:
	c.draw_arc(at + Vector2(0, -3), 4.5, PI, TAU, 10, col, 2.0)
	c.draw_rect(Rect2(at + Vector2(-6.5, -3), Vector2(13, 10)), col)
