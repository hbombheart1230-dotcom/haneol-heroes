extends RefCounted
## 메뉴 촬영·시험이 바꾸는 정적 값들을 적어 두었다 되돌린다 (진행 저장은 시험 파일에만).

const SIZES := {"phone": Vector2i(720, 1280), "cover": Vector2i(720, 1680), "inner": Vector2i(1153, 1280), "tablet": Vector2i(960, 1280)}
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

static var _kept: Array = []


static func begin() -> void:
	_kept = [GameSettings.settings_path, GameSettings.hero_cleared, GameSettings.hero_clears, GameSettings.level_cleared, GameSettings.run_records,
		GameSettings.stage_records, GameSettings.difficulty_id, GameSettings.tips_seen, GameSettings.full_unlocked, GameSettings.test_open_all,
		GameSettings.heroes_all_open, GameSettings.hero_id, HitRecordLog.force, RunRecords.recording, GameSettings.language, RushWorn.last, GameSettings.hints_seen]
	GameSettings.settings_path = GameSettings.test_path()
	fresh()


## 새로 깐 앱처럼.
static func fresh() -> void:
	GameSettings.hero_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.hero_clears = {}
	GameSettings.level_cleared = {DifficultyUnlock.OPENED: PackedStringArray()}
	GameSettings.run_records = {}
	GameSettings.stage_records = {}
	GameSettings.difficulty_id = &"normal"
	GameSettings.tips_seen = PackedStringArray([String(StageCardSeal.TIP)])
	GameSettings.full_unlocked = false
	GameSettings.test_open_all = false
	GameSettings.heroes_all_open = false
	GameSettings.hero_id = &"yi_sun_sin"
	HitRecordLog.force = false
	RunRecords.recording = true
	FullUnlock.rules_override = null
	SideMode.ask_buy = &""
	SideMode.stop()
	GameSettings.hints_seen = PackedStringArray()
	StageSelectTabs.choose(false)


static func end() -> void:
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	fresh()
	GameSettings.settings_path = _kept[0]
	GameSettings.hero_cleared = _kept[1]
	GameSettings.hero_clears = _kept[2]
	GameSettings.level_cleared = _kept[3]
	GameSettings.run_records = _kept[4]
	GameSettings.stage_records = _kept[5]
	GameSettings.difficulty_id = _kept[6]
	GameSettings.tips_seen = _kept[7]
	GameSettings.full_unlocked = _kept[8]
	GameSettings.test_open_all = _kept[9]
	GameSettings.heroes_all_open = _kept[10]
	GameSettings.hero_id = _kept[11]
	HitRecordLog.force = _kept[12]
	RunRecords.recording = _kept[13]
	GameSettings.language = _kept[14]
	RushWorn.last = _kept[15]
	GameSettings.hints_seen = _kept[16]


static func hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


static func heroes() -> Array[HeroData]:
	var out: Array[HeroData] = []
	for id: String in HEROES:
		out.append(hero(id))
	return out


## 네 영웅의 전장 전부 (만든 것).
static func stages() -> Array[StageTheme]:
	var out: Array[StageTheme] = []
	for h in heroes():
		for sid in h.campaign.ids():
			var p := "res://data/stages/%s.tres" % sid
			if ResourceLoader.exists(p):
				out.append(load(p))
	return out


## 영웅 id가 앞 n칸을 level 단계까지 모두 이긴 기록 + 으뜸 다섯.
static func clear_slots(id: String, n: int, level: int = 0, records: bool = true) -> void:
	var h := hero(id)
	var ids := h.campaign.ids()
	for i in mini(n, ids.size()):
		var got := PackedStringArray(GameSettings.hero_cleared.get(id, PackedStringArray()))
		if not got.has(String(ids[i])):
			got.append(String(ids[i]))
		GameSettings.hero_cleared[id] = got
		for lv in level + 1:
			DifficultyUnlock.mark(h.id, lv, ids[i])
			if records:
				fill_board(h, ids[i], lv)


static func fill_board(h: HeroData, sid: StringName, level: int) -> void:
	for k in 5:
		RunRecords.submit(StringName(HEROES[(k + 1) % 4]), sid, level, 912.0 - k * 37.0, k, k % 3)
	RunRecords.submit(h.id, sid, level, 731.0, 0, 0)
