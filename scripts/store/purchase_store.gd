class_name PurchaseStore
extends RefCounted
## 구매 상태 저장 (진행 저장 settings.cfg와 따로: <settings 이름>_store.cfg, SafeConfig로 쓴다).
## 값: 소유(GameSettings.full_unlocked), 출처(source), 확인(acknowledge) 안 된 구매 토큰(unacked), 버전.
## 복구 정책이 진행과 다르다 (진행은 SafeConfig 기본: 본 → 백업 → 새로 시작):
##   · 구매 파일이 깨졌으면 백업에서는 확인 못 한 토큰만 살리고 소유는 열지 않는다 (백업은 환불 전 상태일 수 있다).
##     needs_recheck를 켜고, 다음 Play 조회가 다시 연다. 백업도 깨졌으면 토큰도 없이 잠금.
##   · 출시(디버그 아님) 판은 출처가 Play인 소유만 믿는다: 시험판의 가짜 구매·옛 저장(출처 없음)은 업데이트 뒤 잠긴다.
## 옛 저장(이 파일이 없음)은 settings.cfg의 [store] full_unlocked를 출처 "legacy"로 옮긴다.

const VERSION := 1
const SOURCE_PLAY := "play"
const SOURCE_TEST := "test"
const SOURCE_LEGACY := "legacy"

## 소유가 어디서 왔나 ("play" · "test" (가짜·시험 창구) · "legacy" (옛 settings.cfg) · "" (안 가짐)).
static var source: String = ""
## 확인 안 된 구매 토큰 (다음 조회에서 다시 확인한다).
static var unacked: PackedStringArray = PackedStringArray()
## 구매 파일이 깨져 복구했거나 믿지 못했다: Play 조회로 맞춰야 한다.
static var needs_recheck: bool = false
static var last_load: SafeConfig.Loaded = SafeConfig.Loaded.MISSING


## 진행 저장 경로에 딸린 구매 저장 경로 (비면 지금 GameSettings.settings_path).
static func path(settings: String = "") -> String:
	return (settings if settings != "" else GameSettings.settings_path).get_basename() + "_store.cfg"


## 진행 저장이 없을 때(지웠거나 처음): 구매 파일에 Play가 알려 준 소유가 있으면 그것만 읽는다
## (다음 저장이 기본값으로 덮어 Play 구매·확인 안 된 토큰을 잃지 않게). 시험·가짜 구매는 진행과 함께 새로 시작.
static func load_play_only(settings: String = "") -> void:
	var got := SafeConfig.read(path(settings))
	var cfg: ConfigFile = got[0]
	if got[1] == SafeConfig.Loaded.MISSING or got[1] == SafeConfig.Loaded.CORRUPT:
		return
	var toks := PackedStringArray(cfg.get_value("store", "unacked", PackedStringArray()))
	if str(cfg.get_value("store", "source", "")) != SOURCE_PLAY and toks.is_empty():
		return
	last_load = got[1]
	needs_recheck = last_load != SafeConfig.Loaded.OK
	unacked = toks
	if got[1] == SafeConfig.Loaded.OK and str(cfg.get_value("store", "source", "")) == SOURCE_PLAY:
		source = SOURCE_PLAY
		GameSettings.full_unlocked = bool(cfg.get_value("store", "owned", false))


## 읽어서 GameSettings.full_unlocked에 넣는다. legacy = 읽은 settings.cfg (옛 [store] 칸을 옮길 때).
## release: 출시 판인지 (시험은 true를 넘겨 업데이트 상황을 본다).
static func load_state(legacy: ConfigFile, release: bool = not OS.is_debug_build(), settings: String = "") -> void:
	var got := SafeConfig.read(path(settings))
	var cfg: ConfigFile = got[0]
	last_load = got[1]
	needs_recheck = last_load != SafeConfig.Loaded.OK and last_load != SafeConfig.Loaded.MISSING
	var owned := false
	match last_load:
		SafeConfig.Loaded.MISSING:
			owned = bool(legacy.get_value("store", "full_unlocked", GameSettings.full_unlocked)) if legacy else GameSettings.full_unlocked
			source = SOURCE_LEGACY if owned else ""
			unacked = PackedStringArray()
		SafeConfig.Loaded.CORRUPT:
			owned = false  # 깨진 구매 기록은 믿지 않는다: Play 조회로만 다시 연다
			source = ""
			unacked = PackedStringArray()
		SafeConfig.Loaded.FROM_BACKUP:  # 백업은 환불 전 상태일 수 있다: 소유는 Play 조회가 다시 연다, 확인 못 한 토큰만 살린다
			owned = false
			source = ""
			unacked = PackedStringArray(cfg.get_value("store", "unacked", PackedStringArray()))
		_:
			owned = bool(cfg.get_value("store", "owned", false))
			source = str(cfg.get_value("store", "source", ""))
			unacked = PackedStringArray(cfg.get_value("store", "unacked", PackedStringArray()))
	if release and owned and source != SOURCE_PLAY:
		owned = false  # 출시 판: Play가 알려 준 소유만
		source = ""
	GameSettings.full_unlocked = owned


static func save(settings: String = "") -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	cfg.set_value("store", "owned", GameSettings.full_unlocked)
	cfg.set_value("store", "source", source if GameSettings.full_unlocked else "")
	cfg.set_value("store", "unacked", unacked)
	return SafeConfig.save(cfg, path(settings))
