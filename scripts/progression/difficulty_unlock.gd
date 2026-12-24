class_name DifficultyUnlock
extends RefCounted
## 어려움·지옥 여는 순서 (사용자 바로잡음 2026-12-07: "1장 보통을 깨면 1장 어려움과 2장 보통이 열리게"): 전장 칸(장)마다
##  - N장 어려움: N장을 보통으로 이기면 열림, N장 지옥: N장을 어려움으로 이기면 열림. (N+1)장 보통은 CampaignProgress가 연다.
##  - 깬 기록은 지금 영웅의 것 (GameSettings.level_cleared). 만든 칸만 (곧 열림 칸은 닫힘).
##  - 칸을 정하지 않고 물으면(난이도 단추) 그 전장의 어느 칸에서든 열렸으면 열림 — 판 시작 때 그 칸 기준으로 낮춘다 (effective_id).
## 조건은 데이터 (DifficultyData.opens_after_level·unlock_hint). 원정 여는 규칙은 그대로 (CampaignProgress).
## 이겨서 연 칸은 다시 잠그지 않는다 (메인 2026-12-04): 칸마다 "영웅|주인|단계|칸"을 level_cleared["~opened"]에 적어 둔다.
## 옛 '전장 통째' 열림("영웅|주인|단계" 열쇠·"~legacy")은 믿지 않고, 저장을 읽을 때 지운다 (clean_loaded, 사용자 12-24:
## 한산 보통만 깼는데 명량 어려움이 열림). 이긴 기록은 그대로라 이긴 칸은 이긴 기록에서 다시 열린다.

const OPENED := "~opened"  # level_cleared 안: 열린 칸 목록 (무대 id 목록과 같은 꼴이라 저장 옮기기가 그대로 지나간다)
const LEGACY := "~legacy"  # level_cleared 안: 12-04~12-24 판이 옛 저장에 적던 칸. 이제 적지 않고 읽을 때 지운다


static func _key(hero_id: StringName, level: int) -> String:
	return "%s/%d" % [hero_id, level]


## 이 영웅이 이 난이도로 이긴 무대 id들. 보통(0)은 이긴 전장 전체(hero_cleared)도 센다: 난이도별 기록 전의
## 저장(모든 단계가 열려 있던 시험판)에서 이미 깬 전장이 다시 잠기지 않게. 어려움은 그 칸을 보통으로 이겨야 열리므로 보통 몫과 같다.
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


## 이 단계가 열렸나 (hero = 지금 영웅, owner = 그 전장의 주인 영웅). stage_id를 주면 그 칸, 비우면 그 전장의 어느 칸이든.
static func is_open(e: DifficultyData, hero: HeroData, owner: HeroData, progress: CampaignProgress,
		list: DifficultyList = null, stage_id: StringName = &"") -> bool:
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
	if slots.is_empty() or (stage_id != &"" and not slots.has(String(stage_id))):
		return false  # 만든 칸이 없는 전장·만들지 않은 칸은 닫힘 (연 기록보다 먼저)
	var whole := "%s|%s|%s" % [hero.id, owner.id if owner else &"", e.id]
	var any := false
	for id in ([String(stage_id)] if stage_id != &"" else Array(slots)):
		any = _slot_open(e, hero, whole, id) or any  # 끝까지 돌아 열린 칸마다 기록
	return any


## 칸 하나: 연 기록이 있거나, 그 칸을 한 단계 아래로 이겼거나, 이미 이 단계로 이겼으면 (옛 통째 열림으로 이긴 것) 열고 기록.
static func _slot_open(e: DifficultyData, hero: HeroData, whole: String, id: String) -> bool:
	var key := "%s|%s" % [whole, id]
	var opened := PackedStringArray(GameSettings.level_cleared.get(OPENED, PackedStringArray()))  # 칸마다 새로 읽는다
	if opened.has(key):
		return true
	var ok := cleared_at(hero.id, e.opens_after_level).has(id) or cleared_at(hero.id, e.level).has(id)
	if ok:
		opened.append(key)
		GameSettings.level_cleared[OPENED] = opened  # 저장은 부른 쪽 (판 끝·설정 저장 때 함께)
	return ok


## 불러온 저장의 옛 '전장 통째' 열림(LEGACY와 "영웅|주인|단계" 열쇠)을 지운다. 칸 열쇠와 이긴 기록은 손대지 않는다.
## 읽을 때마다 부른다 (여러 번 해도 같다). 파일은 다음 저장 때 바뀐다 — 저장이 실패하면 원본 그대로. 지운 수.
static func clean_loaded(level_cleared: Dictionary) -> int:
	var n := 0
	if level_cleared.has(LEGACY):
		n += PackedStringArray(level_cleared[LEGACY]).size()
		level_cleared.erase(LEGACY)
	var keep := PackedStringArray()
	for k in PackedStringArray(level_cleared.get(OPENED, PackedStringArray())):
		if k.count("|") == 3:
			keep.append(k)
		else:
			n += 1
	level_cleared[OPENED] = keep
	return n


## 연 기록 칸을 늘 둔다 (저장 때·저장 파일이 없을 때).
static func ensure_opened(level_cleared: Dictionary) -> void:
	if not level_cleared.has(OPENED):
		level_cleared[OPENED] = PackedStringArray()


## 시험 화면 단추 (12-23): 지금 메모리의 옛 '전장 통째' 열림을 지운다. 저장을 읽을 때 이미 지우므로 (clean_loaded) 보통 0.
static func drop_whole_open() -> int:
	return clean_loaded(GameSettings.level_cleared)


## 고른 id가 닫혀 있으면 열린 단계 중 가장 높은 것 (없으면 첫 단계). stage_id를 주면 그 칸 기준 (판 시작).
static func effective_id(id: StringName, hero: HeroData, owner: HeroData, progress: CampaignProgress,
		list: DifficultyList = null, stage_id: StringName = &"") -> StringName:
	var l := list if list else DifficultyList.get_default()
	var e := l.entry(id)
	if is_open(e, hero, owner, progress, l, stage_id):
		return e.id
	var best: DifficultyData = null
	for x in l.entries:
		if x and x.level <= (e.level if e else 0) and is_open(x, hero, owner, progress, l, stage_id) and (best == null or x.level > best.level):
			best = x
	return best.id if best else (l.entries[0].id if not l.entries.is_empty() else id)


## 이 무대의 주인 영웅 (캠페인에 그 무대가 있는 영웅, 없으면 null).
static func owner_of(heroes: Array, stage_id: StringName) -> HeroData:
	for h in heroes:
		var hd := h as HeroData
		if hd and hd.campaign and hd.campaign.has(stage_id):
			return hd
	return null
