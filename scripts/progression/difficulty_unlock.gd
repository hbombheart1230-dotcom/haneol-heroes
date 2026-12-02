class_name DifficultyUnlock
extends RefCounted
## 어려움·지옥 여는 순서 (사용자 확정 2026-12-01): 전장마다(주인 영웅의 캠페인 = 1~3칸)
##  - 어려움: 그 전장의 보통 칸을 다 깨면 열림, 지옥: 그 전장의 어려움 칸을 다 깨면 열림.
##  - '다'는 지금 만든 칸만 센다 (곧 열림 칸은 뺀다). 깬 기록은 지금 영웅의 것 (GameSettings.level_cleared).
## 조건은 데이터 (DifficultyData.opens_after_level·unlock_hint). 원정 여는 규칙은 그대로 (CampaignProgress).
## 한 번 열린 단계는 다시 잠그지 않는다 (메인 2026-12-04): 열린 것을 level_cleared["~opened"]에 적어 두고 먼저 본다.
## v05에서 2·3장이 '만든 칸'이 되면 1장만 깨서 연 어려움이 다시 닫혀 보이던 것. 새로 여는 조건은 그대로.

const OPENED := "~opened"  # level_cleared 안: 열린 단계 "영웅|전장 주인|난이도 id" 목록 (무대 id 목록과 같은 꼴이라 저장 옮기기가 그대로 지나간다)
const LEGACY := "~legacy"  # level_cleared 안: 연 기록 전의 옛 저장에서 불러올 때 깬 것 "영웅/단계/무대" (그때 만든 칸 = 전장 첫 칸)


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
	if (l and l.all_open) or e.opens_after_level < 0 or OpenAll.on():  # 모두 열기는 연 기록(OPENED)을 남기지 않는다
		return true
	if FullUnlock.difficulty_locked(e.level):
		return false  # 사야 열림 (전체판)
	if hero == null:
		return false
	var slots := built_slots(owner, progress)
	if slots.is_empty():
		return false  # 만든 칸이 없는 전장은 닫힘 (연 기록보다 먼저)
	var key := "%s|%s|%s" % [hero.id, owner.id if owner else &"", e.id]
	var opened := PackedStringArray(GameSettings.level_cleared.get(OPENED, PackedStringArray()))
	if opened.has(key):
		return true
	var won := cleared_at(hero.id, e.opens_after_level)
	var ok := true
	for id in slots:
		if not won.has(id):
			ok = false
	if not ok and PackedStringArray(GameSettings.level_cleared.get(LEGACY, PackedStringArray())).has(
			"%s/%d/%s" % [hero.id, e.opens_after_level, slots[0]]):
		ok = true  # 옛 저장에서 불러올 때 이미 깬 첫 칸: 그때는 첫 칸만 만든 칸이라 열려 있었다 (불러온 뒤 새로 깬 것은 규칙대로)
	if ok:
		opened.append(key)
		GameSettings.level_cleared[OPENED] = opened  # 저장은 부른 쪽 (판 끝·설정 저장 때 함께)
	return ok


## 불러온 저장에 연 기록(OPENED)이 없으면 옛 저장 — 그때 깬 것을 LEGACY에 적어 둔다 (그것만 옛 규칙). 새 저장은 기록 칸만.
static func mark_legacy(level_cleared: Dictionary, hero_cleared: Dictionary) -> void:
	if level_cleared.has(OPENED):
		return
	var snap := PackedStringArray()
	for k in level_cleared.keys():
		for id in PackedStringArray(level_cleared[k]):
			snap.append("%s/%s" % [k, id])
	for h in hero_cleared.keys():
		for id in PackedStringArray(hero_cleared[h]):
			snap.append("%s/0/%s" % [h, id])
	if not snap.is_empty():
		level_cleared[LEGACY] = snap
	level_cleared[OPENED] = PackedStringArray()


## 연 기록 칸을 늘 둔다 (저장 때·저장 파일이 없을 때): 새로 깐 앱이 다음에 켤 때 옛 저장으로 읽히지 않게.
static func ensure_opened(level_cleared: Dictionary) -> void:
	if not level_cleared.has(OPENED):
		level_cleared[OPENED] = PackedStringArray()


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
