class_name ReleaseLookMode
extends RefCounted
## 시험판 '열림' 한 줄 세 단계 (12-23 메인: 모두 열기·구매 잠금 두 줄을 하나로): 모두 열기 → 출시판처럼 (안 삼) → 출시판처럼 (삼).
## 스위치를 새로 만들지 않는다 — 있는 둘(OpenAll의 test_open_all, PurchaseLockTest)을 합쳐 돌릴 뿐이다.
## 지금 모습은 저장된 값을 따른다: 구매 잠금이 켜져 있으면 샀나 여부, 아니면 모두 열기 여부. 둘 다 끔 = 기록만 보고 사야 하는 것도 열린 예전 기본 → 넷째 모습 '깬 만큼 (예전 기본)'으로 있는 그대로 적는다
## (12-23 독립 검토: '삼'으로 적어 첫 누름이 '안 삼'을 건너뛰었다). 눌러 가는 차례: 깬 만큼 → 모두 열기 → 안 삼 → 삼 → 모두 열기 (한 칸도 건너뛰지 않음, 깬 만큼은 시작 때만).
## 출시판처럼일 때만 전장 화면 위에 작은 글 (시험판에서만 — PurchaseLockTest는 출시 빌드에서 늘 꺼짐).

enum Mode { OPEN_ALL, LAUNCH_NOT_BOUGHT, LAUNCH_BOUGHT, RECORDED }

const TEXTS := ["모두 열기", "출시판처럼 (안 삼)", "출시판처럼 (삼)", "깬 만큼 (예전 기본)"]
const NEXT := [Mode.LAUNCH_NOT_BOUGHT, Mode.LAUNCH_BOUGHT, Mode.OPEN_ALL, Mode.OPEN_ALL]  # 모습 → 누르면 가는 모습


static func current() -> int:
	if PurchaseLockTest.on():
		return Mode.LAUNCH_BOUGHT if PurchaseLockTest.bought() else Mode.LAUNCH_NOT_BOUGHT
	return Mode.OPEN_ALL if GameSettings.test_open_all else Mode.RECORDED


static func text(m: int = -1) -> String:
	return TEXTS[current() if m < 0 else m]


## 한 단계 다음으로 (NEXT 표 그대로).
static func cycle() -> void:
	set_mode(NEXT[current()])


## 고른 단계로: 모두 열기는 구매 잠금을 끄고(난이도·연 목록을 돌려놓음) 모두 열기를 켠다. 출시판처럼은 모두 열기를 끄고 잠금을 켠 뒤 샀음 여부를 맞춘다.
static func set_mode(m: int) -> void:
	if not (PurchaseLockTest.allowed(OS.is_debug_build()) and TestToggles.enabled()):
		return
	if m == Mode.OPEN_ALL:
		if PurchaseLockTest.on():
			PurchaseLockTest.toggle()
		GameSettings.test_open_all = true
	elif m == Mode.RECORDED:
		if PurchaseLockTest.on():
			PurchaseLockTest.toggle()
		GameSettings.test_open_all = false
	else:
		GameSettings.test_open_all = false
		if not PurchaseLockTest.on():
			PurchaseLockTest.toggle()
		PurchaseLockTest.set_bought(m == Mode.LAUNCH_BOUGHT)
	GameSettings.save_settings()


## 전장 화면 위쪽 작은 글: 출시판처럼일 때만 ("출시판처럼 · 안 삼/삼"), 아니면 "".
static func badge() -> String:
	if not PurchaseLockTest.on():
		return ""
	return "출시판처럼 · " + ("삼" if PurchaseLockTest.bought() else "안 삼")
