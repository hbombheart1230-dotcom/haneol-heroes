class_name PurchaseLockTest
extends RefCounted
## 시험판 '구매 잠금 켜기' (사용자 12-22 "넣어"): 규칙 파일은 enabled=false 그대로 두고, 켠 동안만 잠금이 걸린 것처럼 본다
## (FullUnlock). 사 보기는 가짜 창구(TrialPurchaseService). 켬·산 기록은 제 파일(<settings>_locktest.cfg)에만 쓴다 —
## 진행 저장(settings.cfg)과 진짜 구매 기록(full_unlocked·구매 파일)은 읽지도 쓰지도 않는다. 켠 동안은 '모두 열기'를 무시한다.
## 출시 빌드(디버그 아님)는 늘 꺼짐 (OpenAll과 같은 기준).

static var _path := ""
static var _on := false
static var _bought := false


static func on() -> bool:
	if not (allowed(OS.is_debug_build()) and TestToggles.enabled()):
		return false
	_sync()
	return _on


## 이 빌드에서 쓸 수 있나. ReleaseGate가 본다.
static func allowed(debug_build: bool) -> bool:
	return debug_build


static func bought() -> bool:
	_sync()
	return _bought


static func set_bought(v: bool) -> void:
	_sync()
	_bought = v
	_write()


## 설정 줄: 끔 ↔ 켬. 어느 쪽이든 시험 구매는 지운다 (다시 켜면 안 산 상태부터).
static func toggle() -> void:
	if not allowed(OS.is_debug_build()):
		return
	_sync()
	_on = not _on
	_bought = false
	_write()


static func value_text() -> String:
	_sync()
	if not _on:
		return "끔"
	return "켬·샀음" if _bought else "켬"


static func path() -> String:
	return GameSettings.settings_path.get_basename() + "_locktest.cfg"


## 시험 뒷정리: 파일과 읽어 둔 값을 지운다.
static func clear() -> void:
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(path())
	_path = ""


static func _sync() -> void:
	if _path == path():
		return
	_path = path()
	var cfg := ConfigFile.new()
	var ok := cfg.load(_path) == OK
	_on = ok and bool(cfg.get_value("lock", "on", false))
	_bought = ok and bool(cfg.get_value("lock", "bought", false))


static func _write() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("lock", "on", _on)
	cfg.set_value("lock", "bought", _bought)
	var err := cfg.save(_path)
	if err != OK:
		push_warning("PurchaseLockTest: 쓰기 실패 %s" % error_string(err))
