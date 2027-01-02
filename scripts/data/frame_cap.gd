class_name FrameCap
extends Resource
## 120Hz 화면에서 그리기를 60으로 고르게 묶는다 (끊김 12-22, 사용자 폴드7: 화면 부드러움 '표준'(60Hz)으로 바꾸면 광개토 끊김이 덜함).
## 물리는 60틱 고정·보간 없음인데 그리기가 화면 주사율(120)대로 달리면 틀마다 물리 0걸음/1걸음이 섞여 8/17/25ms로 고르지 않게 보인다.
## Engine.max_fps = 60이면 엔진이 틀마다 1/60초가 되도록 자서 물리 한 걸음에 그림 하나가 된다 (S20 120Hz 실측: 물리 0걸음 틀 33% → 0.3%).
## 예전 설명(Swappy가 스왑을 맞춘다)은 틀렸다: 4.7.2의 Swappy는 Vulkan에만 이어져 있고 이 게임은 gl_compatibility다.
## 그 잠은 시계만 보고 화면이 바뀌는 때는 안 본다 → FramePacer가 화면 박자에 맞춘다 (40, 아래 pace).
## 60·90Hz 폰은 건드리지 않는다 (90은 60으로 못 나눠 오히려 고르지 않음).
## 판 시작(MainWiring)에 넣고, FrameCapWatch가 판 도중 화면이 바뀌면 다시 맞춘다. headless(시뮬·시험)와 빨리 돌리는 봇(초당 물리 ≠ 60)은 건드리지 않는다.
## 수치는 data/feel/frame_cap.tres.

const PATH := "res://data/feel/frame_cap.tres"

## 그리기 상한 (초당 틀).
@export_range(30, 120) var cap: int = 60
## 이 범위(Hz)의 화면이면 묶는다 (120 언저리). 90은 60으로 안 나눠져 제외.
@export var min_hz: float = 100.0
@export var max_hz: float = 130.0
## 묶은 뒤 화면이 이 아래(60 언저리)로 내려와도 묶은 채 둔다 — 적응형 화면(폴드 7)은 우리가 60으로 그리면 화면도 60으로 내려와, 풀면 다시 120으로 올라가 오락가락한다.
@export var keep_below_hz: float = 70.0
## 판 도중 화면을 다시 보는 간격 (ms, 실제 시간).
@export_range(500, 10000) var watch_ms: int = 2000

@export_group("화면 박자 (FramePacer)")
## 켬: 그림을 화면이 가져가는 때에서 늘 같은 만큼 앞에 낸다. 끔: 시계만 보는 예전 상한.
@export var pace: bool = true
## 화면이 가져가는 마감보다 더 앞에 낼 여유 (ms). 크면 늦은 틀에 너그럽고 그만큼 늦게 보인다. 화면 한 번의 반까지만 쓴다.
@export_range(0.5, 8.0) var pace_margin_ms: float = 4.0
## 안드로이드에 화면 시각을 다시 묻는 간격 (ms).
@export_range(100, 2000) var pace_ask_ms: int = 250
## 받은 화면 시각이 이보다 낡으면 예전 상한으로 (ms).
@export_range(500, 5000) var pace_stale_ms: int = 1500
## 켜진 동안 엔진 상한을 cap보다 이만큼 위에 둔다 (둘이 함께 자면 박자가 밀린다).
@export_range(1, 30) var pace_spare_fps: int = 4

static var _data: FrameCap
static var _on := false
## 걸림·풀림 기록 (바뀔 때만, 판 기록 머리글에 실린다): "시각s on|off 화면Hz".
static var events := PackedStringArray()


static func data() -> FrameCap:
	if _data == null:
		_data = load(PATH) as FrameCap
		if _data == null:
			_data = FrameCap.new()
	return _data


## 넣을 판인지 (순수 계산): 화면이 있고 제 빠르기(초당 물리 60)이고 주사율이 120 언저리일 때만.
static func wants(headless: bool, ticks: int, refresh_hz: float) -> bool:
	var d := data()
	return not headless and ticks == PhysicsCatchup.BASE_TICKS and refresh_hz >= d.min_hz and refresh_hz <= d.max_hz


## 원하는 상한 (순수 계산): 묶을 판이면 cap, 이미 묶였고 화면이 60 언저리로 내려온 중이면 그대로 cap, 아니면 0(제한 없음).
## 푸는 것은 60으로 나눠지지 않는 값(약 70~99Hz)이나 max_hz 위로 바뀔 때만.
static func desired(headless: bool, ticks: int, refresh_hz: float, already_on: bool = false) -> int:
	var d := data()
	if wants(headless, ticks, refresh_hz):
		return d.cap
	if already_on and not headless and ticks == PhysicsCatchup.BASE_TICKS and refresh_hz < d.keep_below_hz:
		return d.cap
	return 0


## 상태 바꿈 (순수 계산): 1 = 묶는다, -1 = 푼다, 0 = 그대로 (값이 바뀔 때만 적용하려고).
static func transition(on: bool, want: int) -> int:
	if want > 0 and not on:
		return 1
	if want == 0 and on:
		return -1
	return 0


## 판 시작과 다시 볼 때: 화면에 맞춰 상한을 건다·푼다. 지금 묶여 있으면 참.
## 판이 끝나 FrameCapWatch가 사라져도 상한은 일부러 남긴다 — 메뉴·다음 판도 같은 화면이라 같은 60이고, 판마다 풀었다 걸면 그 순간 화면이 출렁인다.
static func apply() -> bool:
	var hz := DisplayServer.screen_get_refresh_rate()
	var want := desired(DisplayServer.get_name() == "headless", Engine.physics_ticks_per_second, hz, _on)
	var t := transition(_on, want)
	if t > 0:
		Engine.max_fps = want
		_on = true
		events.append("%.1fs on %.0fHz" % [Time.get_ticks_msec() / 1000.0, hz])
		print("[HH framecap] 상한 %d 걸림 (화면 %.0fHz, %.1fs)" % [want, hz, Time.get_ticks_msec() / 1000.0])
	elif t < 0:
		Engine.max_fps = 0  # 우리가 묶은 것만 푼다 (남이 정한 상한은 건드리지 않는다)
		_on = false
		events.append("%.1fs off %.0fHz" % [Time.get_ticks_msec() / 1000.0, hz])
		print("[HH framecap] 상한 풀림 (화면 %.0fHz, %.1fs)" % [hz, Time.get_ticks_msec() / 1000.0])
	return _on


static func is_on() -> bool:
	return _on
