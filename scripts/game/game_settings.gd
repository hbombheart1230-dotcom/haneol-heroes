class_name GameSettings
extends RefCounted
## 플레이어 설정·진행 저장 (엔진 기본 ConfigFile, user://settings.cfg). 쓰기·읽기는 SafeConfig (임시 파일 → 확인 → 바꿔 넣기,
## 직전 정상본 백업, 깨지면 백업으로). 구매 상태는 따로 PurchaseStore (복구 정책이 다르다). 버전 옮기기는 SaveMigration.

const PATH := "user://settings.cfg"
## 실제로 읽고 쓰는 파일 (테스트는 다른 파일로 바꿔 실제 설정을 건드리지 않는다).
static var settings_path: String = PATH


## 테스트 전용 설정 파일: 실행(프로세스)마다 다른 파일이라, 다른 실행이 남긴 파일을 읽지 않는다
## (저장 폴더에 쓸 수 없는 검증 환경에서 이전 실행의 설정이 섞이던 문제).
static func test_path() -> String:
	return "user://test_settings_%d.cfg" % OS.get_process_id()
const SECTION := "controls"

## 스킬 버튼 표시·사용. 기본은 끔 (한 손 제스처가 기본 조작).
static var skill_button_enabled: bool = false
## 내닫기 감도·기 모으기 시작 단계 (0 둔감, 1 보통 … 4 가장 민감 = 설정의 1~5번 단추 — 값은 InputSensitivity, 저장, 처음엔 보통).
static var dash_sense: int = 1
static var charge_start: int = 1
## 설정 화면: 효과음·음악 크기 (0~1), 타격 진동, 이야기 보기.
static var sfx_volume: float = 0.8
static var music_volume: float = 0.8
static var haptics_enabled: bool = true
## 노랫소리 (설정 "노랫소리", 저장, 처음엔 켬): 끄면 판 중 음악이 목소리 없는 반주로 나온다 (첫 화면·이야기·승리·패배는 그대로).
static var vocals_enabled: bool = true
static var story_enabled: bool = true
## 고른 난이도 (DifficultyList의 id, 저장, 처음엔 보통). 판 시작 때 RunConfig.difficulty_level로 넘어간다.
static var difficulty_id: StringName = &"normal"
## 왼쪽 아래 개발용 수치 (초당 장면 수·적 수·대시 판정 글자). 처음엔 끔 (설정 "개발 수치"로 켬).
## 예전 저장 키(show_stats, 처음 값 켬)는 읽지 않는다 → 이미 깐 폰에서도 꺼진 채로 시작.
static var show_stats: bool = false
## 적 머리 위 체력 막대.
static var enemy_hp_bars: bool = true
## 손맛 비교 스위치 고른 차례 (시험판만, id → 차례, TestToggles).
static var test_toggles: Dictionary = {}
## 시험판 '모두 열기' (OpenAll): 영웅·전장·난이도를 기록과 상관없이 열어 보인다. 출시 빌드는 이 값을 무시한다.
static var test_open_all: bool = false
## 연타 글씨 ("1타"~"4타", ComboCounter).
static var combo_text: bool = true
## 조작 안내 (설정 "조작 안내", 저장, 처음엔 켬): 켜 두면 아직 안 본 사람에게만 저절로 한 번 나온다.
static var tutorial_enabled: bool = true
## 이번 실행에서 조작 안내를 건너뛴다 (저장 안 함; 시험·개발용).
static var tutorial_done: bool = false
## 조작 안내를 이미 본 영웅 id들 (저장): 영웅마다 처음 출전할 때 한 번 저절로 나오고, 끝내든 건너뛰든 도중에 나가든 그 영웅은 다시 안 나온다.
## 예전엔 이 표시가 없어 앱을 켜거나 판을 나갈 때마다 처음부터 다시 나왔다.
static var tutorial_seen_heroes: PackedStringArray = PackedStringArray()
## 조작 안내 화면(CoachScreen)을 봤는지 (처음 한 번, 설정 "다시 보기"가 되돌린다).
static var coach_seen: bool = false
## 처음 한 번 뜨는 안내(FirstTimeTip) 중 본 것의 id들, 그리고 켬/끔.
static var tips_seen: PackedStringArray = PackedStringArray()
static var tips_enabled: bool = true
## 이 기기에서 한 번이라도 만난 대장 디버프·필살의 id들 (HintRule): 어느 난이도로든 만났으면 있다. 칸이 없거나 깨졌으면 빈 목록 = 안내가 다시 한 번 나온다.
static var hints_seen: PackedStringArray = PackedStringArray()
## 설정 "다시 보기"를 누른 영웅: 그 영웅의 다음 판은 줄이지 않고 전체 안내 (저장 안 함, 판 시작 때 한 번 쓰고 비운다).
static var tutorial_full_for: StringName = &""
## 전체판을 샀는지 (저장). 샀는지의 정답은 Play 기록이고, PurchaseService가 시작할 때 맞춘다 (오프라인이면 저장값 그대로).
static var full_unlocked: bool = false
## 진행 파일을 읽지 못했다 (IO_ERROR): 이번 실행은 저장하지 않는다 (다음 실행에 다시 읽는다).
static var save_blocked: bool = false
## 마지막 저장이 실패한 진행 파일 경로 ('' = 없음): 다시 읽기 전에 먼저 쓰고, 못 쓰면 메모리 값을 지킨다.
static var save_failed_path: String = ""
## 지난 load_settings가 진행 저장을 어떻게 읽었나 (SafeConfig.Loaded: 정상·없음·백업에서·깨짐).
static var last_load: int = 0
## 가짜 구매 모드 (설정 "개발 수치"가 켜진 개발용, 저장): 기기·Play 없이 구매 화면을 시험한다. 출시 판에서는 쓰지 않는다.
static var fake_store: bool = false
## 마지막으로 고른 영웅 id (재시작 때 그대로).
static var hero_id: StringName = &""
## 이번 실행에서 영웅을 이미 골랐는지 (앱을 새로 켜면 고르기 화면부터).
static var hero_picked: bool = false
## 메뉴(입장·영웅 고르기)를 거쳐 고른 영웅 (저장 안 함). hero_picked만 켜고 판을 바로 여는 시험·도구는 비어 있어, 잠긴 영웅이라도 막지 않는다 (StartFlow).
static var hero_menu_pick: StringName = &""
## 이번 실행에서 인트로를 지나갔는지.
static var title_seen: bool = false
## 오프닝 영상을 봤는지 (저장, 사용자 12-07: 설치 뒤 처음 한 번). 설정 "이야기 다시 보기"가 끈다.
static var opening_seen: bool = false
## 공통 이야기(한얼 이야기)를 봤는지 (저장). 처음 입장할 때만 나온다 (prologue_once).
static var intro_seen: bool = false
## 공통 이야기는 한 번만 (사용자 12-07). 영웅 이야기는 story_once를 따로 본다.
static var prologue_once: bool = true
## 설정 "이야기 다시 보기"를 눌렀다 (저장 안 함): 다음 입장 뒤 이야기를 꺼 뒀어도 공통 이야기를 한 번 보여 준다.
static var story_replay: bool = false
## 이야기를 이미 본 영웅 id들 (영웅 이야기는 영웅마다 처음 한 번).
static var seen_stories: PackedStringArray = PackedStringArray()
## true면 한 번 본 이야기는 다시 안 보여 준다. 지금은 매번 보여 준다 (사용자 결정, 나중에 켤 수 있게 남김).
static var story_once: bool = false
## 화면 글 언어 ("ko"·"en", 저장). 비면 아직 안 고름 → 처음 켤 때 고르기 화면 (LanguagePick).
static var language: String = ""


## 설정 "나가기": 앱을 막 켠 것처럼 첫 화면부터 (오프닝 영상은 다시 틀지 않는다, 저장 값은 그대로).
static func back_to_title() -> void:
	title_seen = false
	hero_picked = false
	stage_picked = false


## 설정 "이야기 다시 보기": 여는 영상과 공통 이야기를 안 본 것으로 하고 첫 화면부터 (저장은 부른 쪽).
static func replay_story() -> void:
	opening_seen = false
	intro_seen = false
	story_replay = true
	back_to_title()


## 이 이야기를 보여 줄지: 매번 보여 주거나(story_once 꺼짐), 아직 안 봤으면.
static func should_show_story(seen: bool) -> bool:
	return not (story_once and seen)
## 강제로 정한 무대 (테스트·디버그용, stage_picked가 true일 때만). 평소에는 영웅의 무대 순서(hero_stages).
static var stage_id: StringName = &""
static var stage_picked: bool = false
## 영웅마다 지금 설 무대 (hero_id → stage_id). 이번 실행 동안만 (저장 안 함): 앱을 켜거나 영웅을 고르면 자기 무대부터, "다음 전장"으로만 이어간다.
static var hero_stages: Dictionary = {}
## 영웅마다 이긴 전장 수 (hero_id → 수). 난이도 단계 (DifficultyCurve).
static var hero_clears: Dictionary = {}
## 지난 판에 진 영웅 id들 (DefeatLesson: 다음 판 맨 처음 강화 패 한 장). 예전 저장엔 없음 = 빈 목록.
static var lesson_heroes: PackedStringArray = PackedStringArray()
## 가르침 패를 안 받고 이긴 "영웅|전장|난이도" (기록만, 2026-12-04 — 지금 화면엔 안 띄움).
static var lesson_skip_wins: PackedStringArray = PackedStringArray()
## 이긴 무대 id들 (옛 저장·기록용. 전장 열기는 영웅별 hero_cleared).
static var cleared_stages: PackedStringArray = PackedStringArray()
## 다음 판 전 흐름에서 전장 목록(StageSelect)을 연다 (입장·영웅 고르기·결과 "전장 목록"·판 중 "전장 나가기" 뒤). 저장 안 함.
static var want_stage_list: bool = false
## 결과 화면 "다시 하기"를 눌러 다음 판을 시작하는 중 (저장 안 함, Main.begin_run이 읽고 끈다): 첫 물결 전에 패를 고른다.
static var replay_start: bool = false
## 전장 기록 ("hero_id/stage_id" → {"level": 가장 높이 오른 경지, "time": 가장 빨리 이긴 초 (0 = 아직 못 이김)}).
static var stage_records: Dictionary = {}
## 깬 시간 기록 (오락실 으뜸 다섯·개인 기록·마지막 이니셜, RunRecords가 꼴을 안다).
static var run_records: Dictionary = {}
## 영웅마다 이긴 무대 (hero_id → PackedStringArray). 전장 목록의 이김·열림 (CampaignProgress).
## 옛 저장에 없으면 cleared_stages에서 옮긴다 (CampaignProgress.migrate, Main이 영웅 목록을 알 때).
static var hero_cleared: Dictionary = {}
## 난이도별로 이긴 무대 ("hero_id/난이도 단계" → PackedStringArray 무대 id). 어려움·지옥 열림이 읽는다 (DifficultyUnlock).
static var level_cleared: Dictionary = {}
## 영웅 순서 열기가 끝났다 (넷 다 열림, HeroUnlock). 한 번 켜지면 다시 잠기지 않는다.
## 이 값이 없는 저장에서 영웅을 고른 적이 있으면(hero_id) 켠다: 0.4.5 이전 테스터는 다 열린 채 (사용자 2026-12-03).
## 저장 파일이 아예 없으면(새로 깐 앱) 끈다 (load_settings). 기본값이 켬인 것은 저장을 안 읽는 시험·도구가 예전처럼 네 영웅을 쓰게.
static var heroes_all_open: bool = true
## 영웅 고르기에서 열림 연출(실루엣 → 색)을 본 영웅 id들.
static var hero_unlock_seen: PackedStringArray = PackedStringArray()
## 판에서 막 열려 영웅 고르기에서 아직 연출을 안 한 영웅 id (넷째 영웅이 열리면 규칙이 닫혀도 연출은 남게). 비면 없음.
static var hero_unlock_pending: String = ""


## 판 중 "전장 나가기"·결과 "전장 목록": 판을 버리고 그 영웅의 전장 목록으로 (첫 화면·영웅 고르기는 건너뜀).
static func back_to_stage_list() -> void:
	SideMode.stop()  # 곁 모드 판을 나감: 다음 판은 보통 전장
	stage_picked = false
	want_stage_list = true


## 판이 끝난 기록을 남긴다: 가장 높은 경지, 이겼으면 가장 빠른 시간.
static func record_run(hero: StringName, stage: StringName, level: int, won: bool, seconds: float) -> void:
	var key := "%s/%s" % [hero, stage]
	var r: Dictionary = stage_records.get(key, {"level": 0, "time": 0.0})
	r["level"] = maxi(int(r.get("level", 0)), level)
	var best := float(r.get("time", 0.0))
	if won and (best <= 0.0 or seconds < best):
		r["time"] = seconds
	stage_records[key] = r


static func record_of(hero: StringName, stage: StringName) -> Dictionary:
	return stage_records.get("%s/%s" % [hero, stage], {})


## 이 영웅이 이 무대를 이겼다고 기록 (cleared_stages에도). 영웅 기록이 늘면 true.
static func mark_hero_cleared(hero: StringName, id: StringName) -> bool:
	mark_cleared(id)
	var key := String(hero)
	var mine := PackedStringArray(hero_cleared.get(key, PackedStringArray()))
	if id == &"" or mine.has(String(id)):
		return false
	mine.append(String(id))
	hero_cleared[key] = mine
	return true


## 무대를 이겼다고 기록 (이미 있으면 그대로). 기록이 늘면 true.
static func mark_cleared(id: StringName) -> bool:
	if id == &"" or cleared_stages.has(String(id)):
		return false
	cleared_stages.append(String(id))
	return true


static func load_settings(path: String = "") -> void:
	if path == "":
		path = settings_path
	if save_failed_path == path and save_settings(path) != OK:
		full_unlocked = PurchaseStore.load_state(path, null, full_unlocked)  # 구매는 따로: 읽히게 됐으면 돌려준다
		return  # 못 쓴 새 값이 옛 파일 값에 덮이지 않게
	var got := SafeConfig.read(path)
	var cfg: ConfigFile = got[0]
	last_load = got[1]
	var kept := UnsavedProgress.take() if save_blocked and path == settings_path else {}  # 못 읽은 실행에서 그사이 이긴 것 (파일 값에 덮이기 전에)
	save_blocked = last_load == SafeConfig.Loaded.IO_ERROR  # 못 읽은 진행을 기본값으로 덮어쓰지 않게 이번 실행은 저장 안 함
	if last_load == SafeConfig.Loaded.CORRUPT or last_load == SafeConfig.Loaded.IO_ERROR:
		full_unlocked = PurchaseStore.load_state(path, null, full_unlocked)  # 진행은 새로 시작해도 구매는 따로 읽는다
	elif last_load == SafeConfig.Loaded.MISSING:
		full_unlocked = PurchaseStore.load_state(path, null, false, true)  # 진행 파일만 없어졌어도 Play 구매는 남긴다 (시험 구매는 새로)
	if last_load == SafeConfig.Loaded.MISSING or last_load == SafeConfig.Loaded.CORRUPT or save_blocked:
		Loc.apply(Loc.KO)  # 아직 안 고름: 고르기 화면 전까지 한국어 (언어는 그대로 빈 값)
		heroes_all_open = false  # 처음 깐 앱: 영웅 여는 규칙(HeroUnlock)대로 순신부터
		DifficultyUnlock.ensure_opened(level_cleared)  # 새 저장은 옛 저장이 아니다
		return
	SaveMigration.migrate(cfg)  # 옛 저장(버전 칸 없음 = 0)을 지금 모양으로 (저장 때 버전이 파일에 적힌다)
	skill_button_enabled = bool(cfg.get_value(SECTION, "skill_button_enabled", skill_button_enabled))
	dash_sense = int(cfg.get_value(SECTION, "dash_sense", 1))
	charge_start = int(cfg.get_value(SECTION, "charge_start", 1))
	sfx_volume = clampf(float(cfg.get_value("sound", "sfx_volume", sfx_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("sound", "music_volume", music_volume)), 0.0, 1.0)
	haptics_enabled = bool(cfg.get_value("sound", "haptics", haptics_enabled))
	vocals_enabled = bool(cfg.get_value("sound", "vocals", true))
	story_enabled = bool(cfg.get_value("game", "story_enabled", story_enabled))
	difficulty_id = StringName(str(cfg.get_value("game", "difficulty_id", String(difficulty_id))))
	show_stats = dev_stats(bool(cfg.get_value("display", "dev_stats", false)))
	enemy_hp_bars = bool(cfg.get_value("display", "enemy_hp_bars", enemy_hp_bars))
	combo_text = bool(cfg.get_value("display", "combo_text", combo_text))
	var tt: Variant = cfg.get_value("dev", "test_toggles", {})
	test_toggles = tt if tt is Dictionary else {}
	test_open_all = bool(cfg.get_value("dev", "test_open_all", false))
	tutorial_enabled = bool(cfg.get_value("game", "tutorial_enabled", true))  # 값이 없으면 (처음·예전 저장) 켬
	tutorial_seen_heroes = PackedStringArray(cfg.get_value("game", "tutorial_seen_heroes", tutorial_seen_heroes))
	coach_seen = bool(cfg.get_value("game", "coach_seen", false))
	tips_seen = PackedStringArray(cfg.get_value("game", "tips_seen", tips_seen))
	tips_enabled = bool(cfg.get_value("game", "tips_enabled", true))
	_read_hints(cfg.get_value("game", "hints_seen", []))
	apply_audio()
	hero_id = StringName(cfg.get_value("game", "hero_id", String(hero_id)))
	stage_id = StringName(cfg.get_value("game", "stage_id", String(stage_id)))
	# 사용자 12-07: 여는 영상·공통 이야기는 설치 뒤 처음 한 번 (저장). 칸이 없는 옛 저장은 이미 본 것으로.
	intro_seen = bool(cfg.get_value("game", "intro_seen", true))
	opening_seen = opening_seen or bool(cfg.get_value("game", "opening_seen", true))  # 이번 실행에 본 것은 다시 읽어도 그대로
	seen_stories = PackedStringArray(cfg.get_value("game", "seen_stories", seen_stories))
	cleared_stages = PackedStringArray(cfg.get_value("game", "cleared_stages", cleared_stages))
	hero_clears = cfg.get_value("game", "hero_clears", hero_clears)
	lesson_heroes = PackedStringArray(cfg.get_value("game", "lesson_heroes", lesson_heroes))
	lesson_skip_wins = PackedStringArray(cfg.get_value("game", "lesson_skip_wins", lesson_skip_wins))
	hero_cleared = cfg.get_value("game", "hero_cleared", hero_cleared)
	level_cleared = cfg.get_value("game", "level_cleared", level_cleared)
	DifficultyUnlock.clean_loaded(level_cleared)  # 옛 '전장 통째' 열림은 지우고 이긴 기록에서 칸마다 다시 연다 (12-24)
	stage_records = cfg.get_value("game", "stage_records", stage_records)
	run_records = cfg.get_value("records", "run_records", run_records)
	heroes_all_open = bool(cfg.get_value("game", "heroes_all_open", String(cfg.get_value("game", "hero_id", "")) != ""))
	hero_unlock_seen = PackedStringArray(cfg.get_value("game", "hero_unlock_seen", hero_unlock_seen))
	hero_unlock_pending = String(cfg.get_value("game", "hero_unlock_pending", ""))
	language = String(cfg.get_value("display", "language", ""))
	Loc.apply(language if language != "" else Loc.KO)
	full_unlocked = PurchaseStore.load_state(path, cfg, full_unlocked)  # 구매는 따로 (옛 [store] full_unlocked는 거기서 옮긴다)
	fake_store = bool(cfg.get_value("store", "fake_store", false))
	if not kept.is_empty():
		UnsavedProgress.merge(kept)
		save_settings(path)


## 개발 수치는 시험판에서만: 시험판에서 켜 둔 저장을 출시 판이 읽어도 꺼진다 (설정 줄도 없다, SettingsScreen.rows_for).
static func dev_stats(saved: bool, debug: bool = OS.is_debug_build()) -> bool:
	return saved and debug


static func tutorial_seen(hero: StringName) -> bool:
	return tutorial_seen_heroes.has(String(hero))


static func mark_tip_seen(id: StringName) -> void:
	if id != &"" and not tips_seen.has(String(id)):
		tips_seen.append(String(id))


static func mark_hint_seen(id: String) -> void:
	if not hints_seen.has(id):
		hints_seen.append(id)


## 저장된 것을 이번 실행에 만난 것에 더한다 (판 도중 나가 아직 안 쓴 것이 다시 읽을 때 지워지지 않게). 목록이 아니면 버린다.
static func _read_hints(saved: Variant) -> void:
	if saved is PackedStringArray or saved is Array:
		for id: Variant in saved:
			if id is String:
				mark_hint_seen(id)


static func mark_tutorial_seen(hero: StringName) -> void:
	if hero != &"" and not tutorial_seen(hero):
		tutorial_seen_heroes.append(String(hero))


## 설정 "조작 안내 다시 보기": 지금 고른 영웅 안내를 다음 판에 한 번 더.
static func replay_tutorial(hero: StringName) -> void:
	var i := tutorial_seen_heroes.find(String(hero))
	if i >= 0:
		tutorial_seen_heroes.remove_at(i)
	tutorial_done = false
	coach_seen = false  # 조작 안내 화면도 다시
	tutorial_full_for = hero


static func save_settings(path: String = "") -> Error:
	if path == "":
		path = settings_path
	if save_blocked and path == settings_path:  # 진행은 못 읽어 쓰지 않지만, 따로인 구매 파일은 쓴다
		PurchaseStore.save(path, full_unlocked)
		return ERR_FILE_CANT_READ
	var cfg: ConfigFile = SafeConfig.read(path)[0]  # 다른 항목 보존 (없으면 빈 것, 깨졌으면 백업)
	SaveMigration.migrate(cfg, true)  # 버전 칸·쓴 판을 적는다 (더 새 저장이면 버전은 그대로 둠)
	cfg.set_value(SECTION, "skill_button_enabled", skill_button_enabled)
	cfg.set_value(SECTION, "dash_sense", dash_sense)
	cfg.set_value(SECTION, "charge_start", charge_start)
	cfg.set_value("sound", "sfx_volume", sfx_volume)
	cfg.set_value("sound", "music_volume", music_volume)
	cfg.set_value("sound", "haptics", haptics_enabled)
	if cfg.has_section_key("dev", "haptic_pattern"):
		cfg.erase_section_key("dev", "haptic_pattern")  # 진동 무늬 시험 줄은 없어졌다 (12-09, 늘 지금 그대로) — 옛 저장의 1·2는 읽지 않고 지운다
	cfg.set_value("sound", "vocals", vocals_enabled)
	cfg.set_value("game", "story_enabled", story_enabled)
	cfg.set_value("game", "difficulty_id", String(difficulty_id))
	cfg.set_value("display", "dev_stats", show_stats)
	cfg.set_value("display", "enemy_hp_bars", enemy_hp_bars)
	cfg.set_value("display", "combo_text", combo_text)
	cfg.set_value("dev", "test_toggles", test_toggles)
	cfg.set_value("dev", "test_open_all", test_open_all)
	cfg.set_value("game", "tutorial_enabled", tutorial_enabled)
	cfg.set_value("game", "tutorial_seen_heroes", tutorial_seen_heroes)
	cfg.set_value("game", "coach_seen", coach_seen)
	cfg.set_value("game", "tips_seen", tips_seen)
	cfg.set_value("game", "tips_enabled", tips_enabled)
	cfg.set_value("game", "hints_seen", hints_seen)
	cfg.set_value("game", "hero_id", String(hero_id))
	cfg.set_value("game", "stage_id", String(stage_id))
	cfg.set_value("game", "intro_seen", intro_seen)
	cfg.set_value("game", "opening_seen", opening_seen)
	cfg.set_value("game", "seen_stories", seen_stories)
	cfg.set_value("game", "cleared_stages", cleared_stages)
	cfg.set_value("game", "hero_clears", hero_clears)
	cfg.set_value("game", "lesson_heroes", lesson_heroes)
	cfg.set_value("game", "lesson_skip_wins", lesson_skip_wins)
	cfg.set_value("game", "hero_cleared", hero_cleared)
	DifficultyUnlock.ensure_opened(level_cleared)
	cfg.set_value("game", "level_cleared", level_cleared)
	cfg.set_value("game", "stage_records", stage_records)
	cfg.set_value("records", "run_records", run_records)
	cfg.set_value("game", "heroes_all_open", heroes_all_open)
	cfg.set_value("game", "hero_unlock_seen", hero_unlock_seen)
	cfg.set_value("game", "hero_unlock_pending", hero_unlock_pending)
	if language != "":
		cfg.set_value("display", "language", language)
	var store_err := PurchaseStore.save(path, full_unlocked)
	if store_err == OK and cfg.has_section_key("store", "full_unlocked"):
		cfg.erase_section_key("store", "full_unlocked")  # 구매 파일에 옮겨 쓴 뒤에만 옛 칸을 지운다
	cfg.set_value("store", "fake_store", fake_store)
	var err := SafeConfig.save(cfg, path)
	if err == OK and store_err != ERR_BUSY:
		err = store_err  # ERR_BUSY(구매 모름)는 실패가 아니다
	save_failed_path = "" if err == OK else path
	return err


## 저장 파일을 모두 지운다 (본·임시·백업·깨진 것, 구매 파일까지). 시험 정리용: 본 파일만 지우면 백업이 다음 시험으로 샌다.
static func remove_save_files(path: String = "") -> void:
	if path == "":
		path = settings_path
	SafeConfig.remove_all(path)
	SafeConfig.remove_all(PurchaseStore.path(path))
	save_failed_path = ""
	PurchaseStore.pending_owned = null


## 효과음·음악 크기를 오디오 버스(default_bus_layout.tres: Music, SFX)에 반영. 0이면 끈다.
static func apply_audio() -> void:
	for pair in [[&"Music", music_volume], [&"SFX", sfx_volume]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i < 0:
			continue
		var v: float = pair[1]
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
