class_name DifficultyUnlock
extends RefCounted
## 어려움·지옥 여는 순서 (사용자 바로잡음 2026-12-07: "1장 보통을 깨면 1장 어려움과 2장 보통이 열리게"): 전장 칸(장)마다
##  - N장 어려움: N장을 보통으로 이기면 열림, N장 지옥: N장을 어려움으로 이기면 열림. (N+1)장 보통은 CampaignProgress가 연다.
##  - 깬 기록은 지금 영웅의 것 (GameSettings.level_cleared). 만든 칸만 (곧 열림 칸은 닫힘).
##  - 칸을 정하지 않고 물으면(난이도 단추) 그 전장의 어느 칸에서든 열렸으면 열림 — 판 시작 때 그 칸 기준으로 낮춘다 (effective_id).
## 조건은 데이터 (DifficultyData.opens_after_level·unlock_hint). 원정 여는 규칙은 그대로 (CampaignProgress).
## 한 번 열린 단계는 다시 잠그지 않는다 (메인 2026-12-04): 열린 것을 level_cleared["~opened"]에 적어 두고 먼저 본다.
## 칸마다 규칙 전(전장 통째 규칙)에 적힌 "영웅|주인|단계" 열쇠는 그 전장 모든 칸이 열린 것으로 본다 (옛 저장이 덜 열리지 않게).

const OPENED := "~opened"  # level_cleared 안: 열린 단계 "영웅|전장 주인|난이도 id" 목록 (무대 id 목록과 같은 꼴이라 저장 옮기기가 그대로 지나간다)
const LEGACY := "~legacy"  # level_cleared 안: 연 기록 전의 옛 저장에서 불러올 때 깬 것 "영웅/단계/무대" (그때 만든 칸 = 전장 첫 칸)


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
	var opened := PackedStringArray(GameSettings.level_cleared.get(OPENED, PackedStringArray()))
	if opened.has(whole):
		return true  # 전장 통째 규칙 때 연 것: 모든 칸 그대로 열림
	if PackedStringArray(GameSettings.level_cleared.get(LEGACY, PackedStringArray())).has(
			"%s/%d/%s" % [hero.id, e.opens_after_level, slots[0]]):
		opened.append(whole)  # 옛 저장에서 불러올 때 이미 깬 첫 칸: 그때 규칙으로 전장 통째가 열려 있었다 (독립 검토)
		GameSettings.level_cleared[OPENED] = opened
		return true
	var any := false
	for id in ([String(stage_id)] if stage_id != &"" else Array(slots)):
		any = _slot_open(e, hero, whole, id) or any  # 끝까지 돌아 열린 칸마다 기록
	return any


## 칸 하나: 연 기록이 있거나, 그 칸을 한 단계 아래로 이겼으면 (옛 저장에서 불러올 때 깬 것 포함) 열고 기록.
static func _slot_open(e: DifficultyData, hero: HeroData, whole: String, id: String) -> bool:
	var key := "%s|%s" % [whole, id]
	var opened := PackedStringArray(GameSettings.level_cleared.get(OPENED, PackedStringArray()))  # 칸마다 새로 읽는다
	if opened.has(key):
		return true
	var ok := cleared_at(hero.id, e.opens_after_level).has(id) or PackedStringArray(
			GameSettings.level_cleared.get(LEGACY, PackedStringArray())).has("%s/%d/%s" % [hero.id, e.opens_after_level, id])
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


## 시험판 정리 (12-23): 옛 저장에서 '전장 통째'로 열린 단계 기록 — LEGACY와 OPENED의 "영웅|전장|단계" 열쇠 (칸 열쇠는 "…|칸"이라 남김) — 를 지운다.
## 그러면 열림은 칸마다 이긴 기록에서 다시 세어진다 (한산 보통만 깼으면 명량 어려움은 닫힘). 출시 때는 새 저장뿐이라 쓸 일 없음. 지운 열쇠 수.
static func drop_whole_open() -> int:
	var n := 0
	if GameSettings.level_cleared.has(LEGACY):
		n += PackedStringArray(GameSettings.level_cleared[LEGACY]).size()
		GameSettings.level_cleared.erase(LEGACY)
	var keep := PackedStringArray()
	for k in PackedStringArray(GameSettings.level_cleared.get(OPENED, PackedStringArray())):
		if k.count("|") == 2:
			n += 1
		else:
			keep.append(k)
	GameSettings.level_cleared[OPENED] = keep
	return n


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
