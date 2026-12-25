class_name RunPick
extends RefCounted
## Main의 영웅·전장 찾기: 고를 수 있는 영웅, 이번 판 전장 (영웅 무대 순서·이어 갈 전장·강제 지정), 영웅 난이도 단계,
## id로 전장·영웅. 저장(GameSettings)과 진행(CampaignProgress·HeroRoute)을 읽기만 한다.
## main.gd에서 나눔 (400줄, 동작 같음).


static func playable_heroes(m: Node) -> Array[HeroData]:
	var out: Array[HeroData] = []
	for h in m.heroes:
		if h and h.playable:
			out.append(h)
	return out


## 이번 판 무대: 영웅의 무대 순서에서 지금 차례 (GameSettings.stage_picked는 테스트·디버그용 강제 지정).
static func run_stage_id(m: Node) -> StringName:
	var stages: Array[StageTheme] = m.stages
	if FoeHunt.on():  # 저장 파일을 거치지 않는다: 장면을 새로 열 때마다 stage_id가 저장된 값으로 되돌아온다 (TouchController)
		return FoeHunt.stage_id()
	SideMode.ensure_stage(stages)  # 곁 모드 전장은 캠페인 목록(main.tscn)에 없다: 고른 판에만 넣는다
	if GameSettings.stage_picked and HeroRoute.index_of(stages, GameSettings.stage_id) >= 0:
		return GameSettings.stage_id
	var hero: HeroData = m.player.hero if m.player else null
	var cur := CampaignProgress.new(stages, GameSettings.hero_cleared).current(hero)  # 전장 목록에서 이어 갈 전장
	if HeroRoute.index_of(stages, cur) >= 0:
		return cur
	return HeroRoute.current(stages, hero, GameSettings.hero_stages)


## 적 수치 단계 (DifficultyCurve) = 지도 칸 + 원정이면 한 칸 (SmartsLadder, 사용자 2026-12-01: 영웅 영구 성장을 적이 따라가지 않는다 —
## 전엔 그 영웅이 처음 이긴 전장 수라, 많이 깬 영웅은 앞 전장을 다시 해도 적이 셌다). 바퀴는 세지 않는다.
static func difficulty_tier(m: Node) -> int:
	return SmartsLadder.tier_of(m)


## 원정: 이번 판 전장이 지금 영웅의 캠페인에 없다 (다른 영웅의 전장). 영웅·전장·캠페인을 모르면 false.
static func is_expedition(m: Object) -> bool:
	var p: Object = m.get("player") if m and "player" in m else null
	var hero: HeroData = p.get("hero") if p and "hero" in p else null
	var rc: Object = m.get("run_config") if m and "run_config" in m else null
	var st: StageTheme = rc.get("stage") if rc and "stage" in rc else null
	if hero == null or hero.campaign == null or st == null:
		return false
	return not hero.campaign.has(st.id)


## 지도 차례: 이번 판 전장이 주인 영웅 캠페인(HeroCampaign.slots)의 몇 번째 칸인지 (0부터). 누가 와도(원정) 같다.
## 어느 캠페인에도 없으면 0.
static func map_step(m: Object) -> int:
	var rc: Object = m.get("run_config") if m else null
	var st: StageTheme = rc.get("stage") if rc and "stage" in rc else null
	return step_of(m.get("heroes") if m and "heroes" in m else [], st.id if st else &"")


static func step_of(heroes: Array, id: StringName) -> int:
	if id == &"":
		return 0
	for h in heroes:
		var hd := h as HeroData
		if hd and hd.campaign:
			var i := hd.campaign.ids().find(id)
			if i >= 0:
				return i
	return 0


## 고른 난이도(GameSettings.difficulty_id)가 이번 판 전장에서 닫혀 있으면 열린 것 중 가장 높은 것 (DifficultyUnlock).
static func open_difficulty_id(m: Node) -> StringName:
	if FoeHunt.on() and FoeHunt.difficulty_id != &"":  # 적장 사냥: 첫 전장에서 정한 난이도로 끝까지
		return FoeHunt.difficulty_id
	var hero: HeroData = m.player.hero if m.player else null
	var id := run_stage_id(m) if m.player else &""
	var owner := DifficultyUnlock.owner_of(m.heroes, id)
	var progress := CampaignProgress.new(m.stages, GameSettings.hero_cleared)
	if owner == null and SideMode.active == SideMode.ENDLESS:  # 끝없는 싸움의 전장은 누구의 칸도 아니다: 난이도 단추에 보이는 그대로 (전엔 늘 보통이 됐다, 12-25)
		return DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, hero, progress)
	return DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, owner, progress, null, id)  # 그 칸 기준


## 판에 쓸 진짜 전장 (목록은 가벼운 카드, StageShelf).
static func stage_by_id(m: Node, id: StringName) -> StageTheme:
	var st := card_by_id(m, id)
	return StageShelf.full(st) if st else (m.run_config.stage if m.run_config else null)


## 목록에 있는 그대로 (이름·노래만 볼 때: 진짜 전장을 읽지 않는다). 없으면 null.
static func card_by_id(m: Node, id: StringName) -> StageTheme:
	for st: StageTheme in m.stages:
		if st and st.id == id:
			return st
	return null


static func hero_by_id(m: Node, id: StringName) -> HeroData:
	for h in playable_heroes(m):
		if h.id == id:
			return h
	return null
