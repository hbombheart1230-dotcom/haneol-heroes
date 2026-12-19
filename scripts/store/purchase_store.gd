class_name PurchaseStore
extends RefCounted
## 구매 상태 저장 (진행 저장 settings.cfg와 따로: <settings 이름>_store.cfg, SafeConfig로 쓴다).
## 값: 소유, 출처(source), 확인(acknowledge) 안 된 구매 토큰(unacked), 다시 확인할지(recheck), 버전.
## GameSettings를 부르지 않는다 (서로 부르는 고리 없게): 경로·소유는 부르는 쪽이 넘기고, 읽은 소유는 돌려준다.
## 복구 정책이 진행과 다르다 (진행은 SafeConfig 기본: 본 → 백업 → 새로 시작):
##   · 구매 파일이 깨졌으면 백업을 본 파일 자리로 되돌리지 않는다 (백업은 환불 전 상태일 수 있다).
##     백업에서는 확인 못 한 토큰만 살리고 소유는 닫은 채, 그 상태(recheck 켬)를 바로 본 파일로 쓴다.
##     다음 Play 조회가 다시 연다. 백업도 깨졌으면 토큰도 없이 잠금.
##   · 출시(디버그 아님) 판은 출처가 Play인 소유만 믿는다: 시험판의 가짜 구매(test)·옛 저장(legacy)은 업데이트 뒤 잠긴다.
##     옛 저장의 소유는 가짜 구매뿐이다 (이 판 전에는 전체판 잠금이 늘 꺼져(enabled=false) 실제 결제가 없었다, git 기록 확인 12-20).
##     혹시 실제로 산 사람이면 Play 조회가 다시 연다.
## 옛 저장(이 파일이 없음)은 settings.cfg의 [store] full_unlocked를 출처 "legacy"로 옮긴다.

const VERSION := 1
const SOURCE_PLAY := "play"
const SOURCE_TEST := "test"
const SOURCE_LEGACY := "legacy"

## 소유가 어디서 왔나 ("play" · "test" (가짜·시험 창구) · "legacy" (옛 settings.cfg) · "" (안 가짐)).
static var source: String = ""
## 확인 안 된 구매 토큰 (다음 조회에서 다시 확인한다).
static var unacked: PackedStringArray = PackedStringArray()
## Play 조회로 맞춰야 한다 (구매 파일을 복구했거나 믿지 못함, 옛 소유). 파일에도 적어 다음 실행까지 간다.
static var needs_recheck: bool = false
static var last_load: SafeConfig.Loaded = SafeConfig.Loaded.MISSING


## 진행 저장 경로에 딸린 구매 저장 경로.
static func path(settings: String) -> String:
	return settings.get_basename() + "_store.cfg"


## 진행 저장이 없을 때(지웠거나 처음): 구매 파일에 Play가 알려 준 소유·확인 안 된 토큰이 있으면 그것만 읽는다
## (다음 저장이 기본값으로 덮어 Play 구매·토큰을 잃지 않게). 시험·가짜 구매는 진행과 함께 새로 시작.
## 돌려주는 값: 소유 (구매 파일에 Play 것이 없으면 current 그대로).
static func load_play_only(settings: String, current: bool) -> bool:
	var got := _read(settings)
	var cfg: ConfigFile = got[0]
	if got[1] == SafeConfig.Loaded.MISSING or got[1] == SafeConfig.Loaded.CORRUPT:
		return current
	var toks := PackedStringArray(cfg.get_value("store", "unacked", PackedStringArray()))
	var play: bool = got[1] == SafeConfig.Loaded.OK and str(cfg.get_value("store", "source", "")) == SOURCE_PLAY
	if not play and toks.is_empty():
		return current
	last_load = got[1]
	needs_recheck = last_load != SafeConfig.Loaded.OK or bool(cfg.get_value("store", "recheck", false))
	unacked = toks
	if not play:
		return current
	source = SOURCE_PLAY
	return bool(cfg.get_value("store", "owned", false))


## 읽은 소유를 돌려준다. legacy = 읽은 settings.cfg (옛 [store] full_unlocked를 옮길 때), current = 지금 소유.
## release: 출시 판인지 (시험은 true를 넘겨 업데이트 상황을 본다).
static func load_state(settings: String, legacy: ConfigFile, current: bool, release: bool = not OS.is_debug_build()) -> bool:
	var got := _read(settings)
	var cfg: ConfigFile = got[0]
	last_load = got[1]
	needs_recheck = last_load != SafeConfig.Loaded.OK and last_load != SafeConfig.Loaded.MISSING
	var owned := false
	match last_load:
		SafeConfig.Loaded.MISSING:
			owned = bool(legacy.get_value("store", "full_unlocked", current)) if legacy else current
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
			needs_recheck = bool(cfg.get_value("store", "recheck", false))
	if release and owned and source != SOURCE_PLAY:
		owned = false  # 출시 판: Play가 알려 준 소유만
		source = ""
	if last_load == SafeConfig.Loaded.FROM_BACKUP or last_load == SafeConfig.Loaded.CORRUPT:
		save(settings, owned)  # 닫은 상태를 바로 본 파일로 (다음 실행이 깨진 파일·백업을 다시 읽지 않게)
	return owned


static func save(settings: String, owned: bool) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	cfg.set_value("store", "owned", owned)
	cfg.set_value("store", "source", source if owned else "")
	cfg.set_value("store", "unacked", unacked)
	cfg.set_value("store", "recheck", needs_recheck)
	return SafeConfig.save(cfg, path(settings))


## 구매 파일 읽기: 깨졌어도 백업을 본 파일 자리로 되돌리지 않는다 (restore = false).
static func _read(settings: String) -> Array:
	return SafeConfig.read(path(settings), false)
