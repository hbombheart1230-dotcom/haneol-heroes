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
	if GameSettings.stage_picked and HeroRoute.index_of(stages, GameSettings.stage_id) >= 0:
		return GameSettings.stage_id
	var hero: HeroData = m.player.hero if m.player else null
	var cur := CampaignProgress.new(stages, GameSettings.hero_cleared).current(hero)  # 전장 목록에서 이어 갈 전장
	if HeroRoute.index_of(stages, cur) >= 0:
		return cur
	return HeroRoute.current(stages, hero, GameSettings.hero_stages)


## 이 영웅의 난이도 단계 = 이 영웅이 처음 이긴 전장 수 (목록 크기). 옛 저장의 hero_clears가 더 크면 그것 (갑자기 쉬워지지 않게).
static func difficulty_tier(m: Node) -> int:
	var hid: StringName = m.player.hero.id if m.player and m.player.hero else &""
	return maxi(int(GameSettings.hero_clears.get(String(hid), 0)), HeroGrowth.points(GameSettings.hero_cleared, hid))


static func stage_by_id(m: Node, id: StringName) -> StageTheme:
	for st: StageTheme in m.stages:
		if st and st.id == id:
			return st
	return m.run_config.stage if m.run_config else null


static func hero_by_id(m: Node, id: StringName) -> HeroData:
	for h in playable_heroes(m):
		if h.id == id:
			return h
	return null
