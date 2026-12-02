class_name DifficultyUnlock
extends RefCounted
## 어려움·지옥 여는 순서 (사용자 확정 2026-12-01): 전장마다(주인 영웅의 캠페인 = 1~3칸)
##  - 어려움: 그 전장의 보통 칸을 다 깨면 열림, 지옥: 그 전장의 어려움 칸을 다 깨면 열림.
##  - '다'는 지금 만든 칸만 센다 (곧 열림 칸은 뺀다). 깬 기록은 지금 영웅의 것 (GameSettings.level_cleared).
## 조건은 데이터 (DifficultyData.opens_after_level·unlock_hint). 원정 여는 규칙은 그대로 (CampaignProgress).


static func _key(hero_id: StringName, level: int) -> String:
	return "%s/%d" % [hero_id, level]


## 이 영웅이 이 난이도로 이긴 무대 id들. 보통(0)은 이긴 전장 전체(hero_cleared)도 센다: 난이도별 기록 전의
## 저장(모든 단계가 열려 있던 시험판)에서 이미 깬 전장이 다시 잠기지 않게. 어려움은 보통을 다 깨야 열리므로 보통 몫과 같다.
static func cleared_at(hero_id: StringName, level: int) -> PackedStringArray:
	var out := PackedStringArray(GameSettings.level_cleared.get(_key(hero_id, level), PackedStringArray()))
	if level == 0:
		for id in PackedStringArray(GameSettings.hero_cleared.get(String(hero_id), PackedStringArray())):
			if not out.has(id):
				out.append(id)
	return out


## 이 난이도로 이긴 무대를 기록 (저장은 부른 쪽). 새로 늘면 true.
static func mark(hero_id: StringName, level: int, stage_id: StringName) -> bool:
	if stage_id == &"" or level < 0:
		return false
	var k := _key(hero_id, level)
	var list := cleared_at(hero_id, level)
	if list.has(String(stage_id)):
		return false
	list.append(String(stage_id))
	GameSettings.level_cleared[k] = list
	return true


## 전장(owner 캠페인)의 만든 칸 id (progress가 아는 무대만).
static func built_slots(owner: HeroData, progress: CampaignProgress) -> PackedStringArray:
	var out := PackedStringArray()
	if owner == null or owner.campaign == null:
		return out
	for id in owner.campaign.ids():
		if progress == null or progress.stage_of(id) != null:
			out.append(String(id))
	return out


## 이 단계가 이 전장에서 열렸나 (hero = 지금 영웅, owner = 그 전장의 주인 영웅).
static func is_open(e: DifficultyData, hero: HeroData, owner: HeroData, progress: CampaignProgress,
		list: DifficultyList = null) -> bool:
	if e == null:
		return false
	var l := list if list else DifficultyList.get_default()
	if (l and l.all_open) or e.opens_after_level < 0:
		return true
	if FullUnlock.difficulty_locked(e.level):
		return false  # 사야 열림 (전체판)
	if hero == null:
		return false
	var slots := built_slots(owner, progress)
	if slots.is_empty():
		return false
	var won := cleared_at(hero.id, e.opens_after_level)
	for id in slots:
		if not won.has(id):
			return false
	return true


## 고른 id가 이 전장에서 닫혀 있으면 열린 단계 중 가장 높은 것 (없으면 첫 단계).
static func effective_id(id: StringName, hero: HeroData, owner: HeroData, progress: CampaignProgress,
		list: DifficultyList = null) -> StringName:
	var l := list if list else DifficultyList.get_default()
	var e := l.entry(id)
	if is_open(e, hero, owner, progress, l):
		return e.id
	var best: DifficultyData = null
	for x in l.entries:
		if x and x.level <= (e.level if e else 0) and is_open(x, hero, owner, progress, l) and (best == null or x.level > best.level):
			best = x
	return best.id if best else (l.entries[0].id if not l.entries.is_empty() else id)


## 이 무대의 주인 영웅 (캠페인에 그 무대가 있는 영웅, 없으면 null).
static func owner_of(heroes: Array, stage_id: StringName) -> HeroData:
	for h in heroes:
		var hd := h as HeroData
		if hd and hd.campaign and hd.campaign.has(stage_id):
			return hd
	return null
