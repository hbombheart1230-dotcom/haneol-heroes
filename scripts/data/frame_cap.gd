class_name FrameCap
extends RefCounted
## 120Hz 화면에서 그리기를 60으로 고르게 묶는다 (끊김 12-22, 사용자 폴드7: 화면 부드러움 '표준'(60Hz)으로 바꾸면 광개토 끊김이 덜함).
## 물리는 60틱 고정·보간 없음인데 그리기가 화면 주사율(120)대로 달리면 틀마다 물리 0걸음/1걸음이 섞여 8/17/25ms로 고르지 않게 보인다.
## Engine.max_fps = 60이면 안드로이드 Swappy(프레임 페이싱, 기본 켬)가 120Hz에서 스왑을 두 번에 한 번으로 맞춘다.
## 60·90Hz 폰은 건드리지 않는다 (90은 60으로 못 나눠 오히려 고르지 않음).
## 판 시작(MainWiring)에 넣는다. headless(시뮬·시험)와 빨리 돌리는 봇(초당 물리 ≠ 60)은 건드리지 않는다.

const CAP := 60
const MIN_HZ := 100.0
const MAX_HZ := 130.0


## 넣을 판인지 (순수 계산): 화면이 있고 제 빠르기(초당 물리 60)이고 주사율이 120 언저리일 때만.
static func wants(headless: bool, ticks: int, refresh_hz: float) -> bool:
	return not headless and ticks == PhysicsCatchup.BASE_TICKS and refresh_hz >= MIN_HZ and refresh_hz <= MAX_HZ


## 판 시작과 다시 볼 때: 120Hz 화면이면 그리기를 60으로 묶는다 (값이 바뀔 때만 적용). 지금 묶여 있는지는 이 클래스가 안다.
## 한번 묶으면 화면이 60 언저리로 내려와도 풀지 않는다 — 적응형 화면(폴드 7)은 우리가 60으로 그리면 화면도 60으로 내려와, 풀면 다시 120으로 올라가 2초마다 오락가락한다. 60에서 60 상한은 해가 없다.
## 푸는 것은 60으로 나눠지지 않는 값(약 70~99Hz)이나 130 위로 바뀔 때만.
static var _on := false
## 걸림·풀림 기록 (바뀔 때만, 판 기록 머리글에 실린다): "시각s on|off 화면Hz".
static var events := PackedStringArray()

const KEEP_BELOW := 70.0  ## 이 아래(60 언저리)면 묶인 채 둔다


## 원하는 상한 (순수 계산): 묶을 판이면 CAP, 묶여 있는 중이면 60 언저리에서는 그대로 CAP, 아니면 0(제한 없음).
static func desired(headless: bool, ticks: int, refresh_hz: float, already_on: bool = false) -> int:
	if wants(headless, ticks, refresh_hz):
		return CAP
	if already_on and not headless and ticks == PhysicsCatchup.BASE_TICKS and refresh_hz < KEEP_BELOW:
		return CAP
	return 0


## 화면이 바뀌었으면 상한을 맞춘다 (접었다 펴서 화면이 바뀌는 폴드, 처음 60으로 보고 나중에 120). 지금 묶여 있으면 참.
static func apply() -> bool:
	var hz := DisplayServer.screen_get_refresh_rate()
	var want := desired(DisplayServer.get_name() == "headless", Engine.physics_ticks_per_second, hz, _on)
	if want > 0 and not _on:
		Engine.max_fps = want
		_on = true
		events.append("%.1fs on %.0fHz" % [Time.get_ticks_msec() / 1000.0, hz])
		print("[HH framecap] 상한 %d 걸림 (화면 %.0fHz, %.1fs)" % [want, hz, Time.get_ticks_msec() / 1000.0])
	elif want == 0 and _on:
		Engine.max_fps = 0  # 우리가 묶은 것만 푼다 (남이 정한 상한은 건드리지 않는다)
		_on = false
		events.append("%.1fs off %.0fHz" % [Time.get_ticks_msec() / 1000.0, hz])
		print("[HH framecap] 상한 풀림 (화면 %.0fHz, %.1fs)" % [hz, Time.get_ticks_msec() / 1000.0])
	return _on


static func is_on() -> bool:
	return _on
