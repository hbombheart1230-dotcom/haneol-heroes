class_name StageCardSeal
extends RefCounted
## 깬 전장 패의 '한 단 위로' 인장 단추 (전장 고르기 나안, 사용자 12-08): 보통으로 이긴 패에 그 전장의 다음 단계
## (어려움 → 지옥)가 열려 있고 아직 그 단계로 안 이겼으면, 이김 도장 아래에 붓으로 두른 인장을 그린다.
## 누르면 그 단계로 바로 그 전장에 나선다 (StageSelect). 글 없이 표시만: 인장 + 붓 점 넷 = 기술 모습 단계 (LookTier,
## 처음 이긴 (전장, 단계)마다 하나씩 오름, 최대 4) — 찬 점 = 이미 오른 단계, 빈 점 = 남은 단계.
## 처음 한 번만 위쪽 안내 줄에 뜻을 알려 준다 (GameSettings.tips_seen의 TIP). 붉은 먹은 쓰지 않는다 (적 위험 전용).

const TIP := &"stage_seal"
const DOTS := 4
const RADIUS := 32.0


## 이 영웅이 이 전장(owner 캠페인의 stage_id)에서 다음으로 도전할 단계: above(보이는 단계, 12-08) 위로 열린 단계를
## 낮은 것부터 보며 아직 이 전장을 그 단계로 안 이긴 첫 단계. 닫힌 단계를 만나면 멈춘다 (없으면 null).
static func next_level(hero: HeroData, owner: HeroData, progress: CampaignProgress, stage_id: StringName,
		above: int = 0) -> DifficultyData:
	if hero == null or stage_id == &"":
		return null
	var list := DifficultyList.get_default()
	var levels: Array[DifficultyData] = []
	for e in list.entries:
		if e and e.level > above:
			levels.append(e)
	levels.sort_custom(func(a: DifficultyData, b: DifficultyData) -> bool: return a.level < b.level)
	for e in levels:
		if not DifficultyUnlock.is_open(e, hero, owner, progress, list, stage_id):
			return null
		if not DifficultyUnlock.cleared_at(hero.id, e.level).has(String(stage_id)):
			return e
	return null


## 처음 한 번 인장 뜻을 알려 줄 단계 (본 것으로 적는다). 이미 봤거나 인장이 없으면 null.
static func first_hint(seals: Array[DifficultyData]) -> DifficultyData:
	if not GameSettings.tips_enabled or GameSettings.tips_seen.has(String(TIP)):
		return null
	for e in seals:
		if e:
			GameSettings.mark_tip_seen(TIP)
			GameSettings.save_settings()
			return e
	return null


## 이겨서 차례가 됐지만 전체판에서 열리는 다음 단계 (없으면 null, 12-24): 인장 자리에 자물쇠로 보이고, 눌러도 구매 창 없이 한 줄만.
## 사기만 하면 바로 열리는 것만 (would_open이 이 칸을 본다). 원정 보기·모두 열기는 빼고. sel = StageSelect (고리 없게 형 없이).
static func shut_level(sel: Control, i: int) -> DifficultyData:
	if sel.expedition or OpenAll.on() or not FullUnlock.enforcing() or sel.shown_state(i) != CampaignProgress.State.CLEARED:
		return null
	var next: DifficultyData = null
	for e in DifficultyList.get_default().entries:
		if e and e.level > sel.shown_level(i) and (next == null or e.level < next.level):
			next = e
	if next == null or not FullUnlock.difficulty_locked(next.level) \
			or not FullUnlock.would_open(next, sel.hero, sel.view_hero, sel.progress, sel.view_hero.campaign.slots[i].id):
		return null
	return next


## 패 안의 한 줄 (이긴 전장의 풀이 자리).
static func shut_line(e: DifficultyData) -> String:
	return Loc.t("%s 차례 · 전체판에서 열림") % Loc.t(e.title)


## 자물쇠 인장을 눌렀을 때 아래 한 줄.
static func shut_note(e: DifficultyData, stage: StageTheme) -> String:
	var t := Loc.t(stage.title) if stage else ""
	return Loc.t("%s 이겨서 %s 차례입니다 · 전체판에서 열립니다") % [t + Josa.reul(t), Loc.t(e.title)]


## 패 r 오른쪽 칸 가운데 x (StageCardDrawer 상태 도장과 같은 줄).
static func column_x(r: Rect2) -> float:
	return r.end.x - 80.0


## 누를 자리 (손가락 크기: 120 x 104, 패 오른쪽 아래).
static func rect(r: Rect2) -> Rect2:
	r = StageCardDrawer.core(r)
	return Rect2(column_x(r) - 60.0, r.position.y + 112.0, 120.0, 104.0)


## 인장 먹 = 그 단계의 인장 먹 (DifficultyData.seal_ink: 어려움 쪽빛, 지옥 숯불 주황, 12-08).
static func ink_of(e: DifficultyData) -> Color:
	return e.seal_ink if e else Color(0.42, 0.56, 0.82)


## 이김 도장 (작게, 위, 보이는 단계의 도장 먹 stamp) + 인장 (가운데) + 기술 모습 점 넷 (찬 점 = tier만큼 오름, 빈 점 = 남음).
static func draw(c: CanvasItem, r: Rect2, e: DifficultyData, pressed: bool, tier: int = 0,
		stamp: Color = StageCardDrawer.INK_RED, shut: bool = false) -> void:
	var cx := column_x(r)
	var box := Rect2(Vector2(cx - 44.0, r.position.y + 42.0), Vector2(88.0, 64.0))
	c.draw_rect(box, Color(stamp, 0.9))
	c.draw_rect(box.grow(-5.0), Color(Ink.PAPER, 0.85), false, 3.0)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(box.position.x, box.position.y + 44.0), "이김", 32, Ink.PAPER, box.size.x,
		Color(0, 0, 0, 0.0), 0)
	var col := ink_of(e)
	var ctr := Vector2(cx, r.position.y + 154.0)
	if pressed:
		Ink.blob(c, ctr, RADIUS * 0.95, Color(col, 0.35), 1.7, 0.2)
	for k in 3:  # 붓으로 여러 겹 두른 테
		InkPaint.ring(c, ctr, RADIUS + k * 1.6 - 1.6, Color(col, 0.95 - k * 0.2))
	if shut:  # 전체판에서 열림: 획 대신 자물쇠
		c.draw_set_transform(ctr + Vector2(0.0, -2.0), 0.0, Vector2(2.0, 2.0))
		DifficultyPick.lock_icon(c, Vector2.ZERO, Color(UiStyle.GOLD, 0.95))
		c.draw_set_transform(Vector2.ZERO)
	for k in (0 if shut else 3):  # 붓 획 셋: 한 단 위로
		var y := ctr.y + 12.0 - k * 12.0
		c.draw_polyline(PackedVector2Array([Vector2(ctr.x - 16.0 + k * 3.0, y), Vector2(ctr.x - 4.0 + k * 3.0, y - 2.0),
			Vector2(ctr.x + 16.0 + k * 3.0, y - 4.0)]), Color(0.78, 0.85, 0.94), 6.0 - k)
	for k in DOTS:
		var at := Vector2(cx - 36.0 + k * 24.0, r.position.y + 202.0)
		if k < tier:
			Ink.blob(c, at, 6.5, Color(col, 0.9), 1.7, 0.2)
		else:
			InkPaint.ring(c, at, 6.0, Color(col, 0.9))


## 처음 한 번 위쪽 안내 줄: 인장의 뜻과 보상 (짧은 우리말 한 줄). 보상은 기술 모습 (LookTier) — 이미 끝 단계면 뺀다.
static func hint_line(e: DifficultyData, tier: int = 0) -> String:
	var line := Loc.t("이 인장은 이 전장을 %s으로 다시") % Loc.t(e.title if e else "어려움")  # 조립 전에 틀·단계 이름을 옮김
	return line if tier >= LookTier.MAX else line + Loc.t(" · 이기면 기술 모습이 짙어진다")
