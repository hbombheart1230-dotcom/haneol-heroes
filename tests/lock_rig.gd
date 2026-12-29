class_name LockRig
extends RefCounted
## 잠금 시험 공통 (12-25 구매·잠금 확인): 정식 판 규칙을 켜고, 저장을 새것으로, 영웅 넷·전장 열둘 (카드). 끝나면 모두 되돌린다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]  # 여는 순서
const KEYS := ["settings_path", "full_unlocked", "fake_store", "test_open_all", "language", "hero_id", "hero_picked", "stage_id", "stage_picked",
	"hero_stages", "hero_clears", "hero_cleared", "level_cleared", "cleared_stages", "lesson_heroes", "lesson_skip_wins", "stage_records", "run_records",
	"heroes_all_open", "hero_unlock_seen", "hero_unlock_pending", "difficulty_id", "title_seen", "opening_seen", "intro_seen", "seen_stories",
	"story_enabled", "story_replay", "want_stage_list", "replay_start", "tutorial_enabled", "tutorial_done", "tutorial_seen_heroes", "coach_seen",
	"tips_seen", "tips_enabled", "hints_seen", "save_blocked", "save_failed_path", "last_load", "test_toggles"]

var _old := {}
var _store: Array


func begin() -> void:
	for k: String in KEYS:
		var v: Variant = (GameSettings as GDScript).get(k)
		_old[k] = v.duplicate() if v is Dictionary or v is PackedStringArray else v
	_store = [PurchaseStore.source, PurchaseStore.unacked, PurchaseStore.needs_recheck, PurchaseStore.unknown, PurchaseService._shared, Loc.english, RunRecords.recording]
	RunRecords.recording = true  # 앞의 시뮬 시험이 꺼 두었을 수 있다 (순서 의존)
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	PurchaseService._shared = null
	fresh_memory()
	GameSettings.full_unlocked = false
	PurchaseStore.source = ""
	PurchaseStore.unacked = PackedStringArray()
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true  # 정식 판
	FullUnlock.rules_override = r


func end() -> void:
	if is_instance_valid(PurchaseService._shared):
		PurchaseService._shared.queue_free()
	GameSettings.remove_save_files()
	GameSettings.hero_menu_pick = &""
	for k: String in KEYS:
		(GameSettings as GDScript).set(k, _old[k])
	PurchaseStore.source = _store[0]
	PurchaseStore.unacked = _store[1]
	PurchaseStore.needs_recheck = _store[2]
	PurchaseStore.unknown = _store[3]
	PurchaseService._shared = _store[4]
	Loc.apply(Loc.EN if _store[5] else Loc.KO)
	RunRecords.recording = _store[6]
	FullUnlock.rules_override = null
	HeroUnlock.rules_override = null
	SideMode.stop()
	SideMode.ask_buy = &""
	StageSelectTabs.choose(false)
	FoeHunt.stop()
	GameTime.reset()


## 앱이 막 켜진 메모리 (저장은 그대로): 읽지 않은 값은 처음 값.
static func fresh_memory() -> void:
	for k: String in ["hero_stages", "hero_clears", "hero_cleared", "level_cleared", "stage_records", "run_records", "test_toggles"]:
		(GameSettings as GDScript).set(k, {})
	for k: String in ["cleared_stages", "lesson_heroes", "lesson_skip_wins", "hero_unlock_seen", "seen_stories", "tutorial_seen_heroes", "tips_seen", "hints_seen"]:
		(GameSettings as GDScript).set(k, PackedStringArray())
	for k: String in ["hero_picked", "stage_picked", "title_seen", "opening_seen", "intro_seen", "story_replay", "want_stage_list", "replay_start",
			"tutorial_done", "coach_seen", "save_blocked", "test_open_all", "fake_store", "heroes_all_open", "full_unlocked"]:
		(GameSettings as GDScript).set(k, false)
	GameSettings.save_failed_path = ""
	GameSettings.hero_id = &""
	GameSettings.stage_id = &""
	GameSettings.hero_menu_pick = &""
	GameSettings.hero_unlock_pending = ""
	GameSettings.difficulty_id = &"normal"
	GameSettings.language = "ko"
	GameSettings.tutorial_enabled = true
	GameSettings.story_enabled = true
	StageSelectTabs.choose(false)  # 껐다 켜면 전장 갈래
	SideMode.stop()
	SideMode.ask_buy = &""


## 순서대로 하나씩 여는 옛 규칙 (파일은 12-29부터 한꺼번에): 그 규칙 자체를 보는 시험이 HeroUnlock.rules_override에 넣는다.
static func ordered() -> HeroUnlockOrder:
	var r := (load(HeroUnlock.RULES_PATH) as HeroUnlockOrder).duplicate() as HeroUnlockOrder
	r.enabled = true
	r.together = false
	return r


static func hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


static func heroes() -> Array[HeroData]:
	var out: Array[HeroData] = []
	for id: String in HEROES:
		out.append(hero(id))
	return out


static func stages() -> Array[StageTheme]:
	var out: Array[StageTheme] = []
	for h in heroes():
		for id in h.campaign.ids():
			out.append(load("res://data/stages/cards/%s.tres" % id) as StageTheme)
	return out


## 이 영웅이 이 전장을 level 단계까지 이겼다 (판 끝과 같은 기록 길, 저장 없이).
static func win(h: HeroData, stage: StringName, top_level: int = 0) -> void:
	for l in top_level + 1:
		RunEnd.apply(h, stage, 10, true, 100.0, l)


static func korean(s: String) -> bool:
	return RegEx.create_from_string("[가-힣]").search(s) != null
