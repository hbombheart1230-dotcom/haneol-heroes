class_name FightClock
extends Node
## 싸움 시계 (초): EnemyAttack.now_sec()의 게임 쪽 (18.4 Codex high). 판(main)에 하나 붙어 매 프레임 게임 delta만큼 흐른다 —
## 트리 paused(패 고르기·배움 묻기·설정·광폭 멈춤) 동안은 안 흐르고, 기술 멈춤(Engine.time_scale)에는 같이 느려지고,
## 백그라운드에서 돌아온 첫 프레임처럼 긴 프레임은 MAX_STEP까지만 센다. 예전엔 실제 시각이라 멈춘 시간이 적 대기·예고 시각에
## 한꺼번에 더해졌다.
## 시뮬·시험의 결정적 시계(EnemyAttack.clock)가 있으면 그것이 먼저. 판이 없으면(단위 시험) 예전처럼 실제 시각.
## 값은 늘 늘어나기만 한다: 판이 붙을 때 실제 시각(≥ 지금까지 값)에서 이어 가고, 판이 없어지면 실제 시각(멈춤을 뺀 싸움 시계보다 늘 크거나 같음)으로.

## 한 프레임에 셀 수 있는 가장 긴 시간 (초). 보통 프레임(≤ 0.1초)은 그대로, 백그라운드·큰 끊김 뒤 한 프레임은 여기까지만.
const MAX_STEP := 0.25

static var _sec := 0.0
## 화면 박자 시계 (초, SceneBeat): _sec처럼 트리 멈춤·백그라운드(MAX_STEP)에는 안 흐르지만 슬로모션(Engine.time_scale)에는
## 안 느려진다 — '물결 끝 슬로를 보고 0.8초 뒤 패'처럼 사람이 보는 박자를 판 시계로 잰다 (18.8 Codex high: 실제 시각이면 앱을 내렸다 올리면 박자가 소모됨).
static var _beat_sec := 0.0
## 손 시계 (초, LateDodge): 그린 칸 사이의 실제 시각 차를 더한다. 트리 멈춤·백그라운드(MAX_STEP)에는 안 흐른다.
## 화면 박자 시계는 못 쓴다: 맞는 순간 멈춤이 걸리는 칸에 옛 배율의 delta를 새 배율로 나눠 한 번에 0.25초를 뛴다.
static var _hand_sec := 0.0
static var _hand_step := 0.0
static var _hand_ms := -1  # 앞 칸의 시각 (-1 = 새로 잡는다)
## 지금 시계를 돌리는 판의 노드 id (0 = 없음). 판이 둘이면(시험) 먼저 붙은 쪽.
static var _driver_id := 0


func _init() -> void:
	name = "FightClock"
	process_mode = Node.PROCESS_MODE_PAUSABLE  # main은 ALWAYS — 멈춤 동안 안 흐르게 따로
	process_priority = -100  # 이 프레임의 싸움 코드보다 먼저


func _enter_tree() -> void:
	_claim()


func _exit_tree() -> void:
	if _driver_id == get_instance_id():
		_driver_id = 0


func _process(delta: float) -> void:
	_claim()  # 새 판이 옛 판보다 먼저 붙었다가 옛 판이 떠나도 실제 시각으로 새지 않게 (독립 검토)
	if _driver_id == get_instance_id():
		_sec += step(delta)
		_beat_sec += beat_step(delta, Engine.time_scale)
		var ms := GameTime.now_ms()
		_hand_step = step((ms - _hand_ms) / 1000.0) if _hand_ms >= 0 else 0.0
		_hand_sec += _hand_step
		_hand_ms = ms


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_hand_ms = GameTime.now_ms()  # 멈춰 있던 시간은 세지 않는다


## 돌리는 판이 없으면 이 판이 이어 받는다 (실제 시각에서 이어 가 뒤로 가지 않음).
func _claim() -> void:
	if not driving():
		_sec = maxf(_sec, _wall())
		_beat_sec = maxf(_beat_sec, _sec)
		_hand_sec = maxf(_hand_sec, _sec)
		_hand_ms = -1
		_driver_id = get_instance_id()


## 순수 로직: 이 프레임에 셀 시간 (음수·긴 프레임 자름).
static func step(delta: float) -> float:
	return clampf(delta, 0.0, MAX_STEP)


## 순수 로직: 화면 박자 시계에 셀 시간 — 게임 delta를 배율로 되돌린 뒤(슬로모션 무시) 같은 MAX_STEP로 자름.
static func beat_step(delta: float, time_scale: float) -> float:
	return step(delta / maxf(time_scale, 0.01))


## 지금 화면 박자 시각 (초): 판이 있으면 멈춤·백그라운드를 뺀 시계, 없으면(단위 시험) now()와 같음.
static func beat_now() -> float:
	return _beat_sec if driving() else now()


## [지금 손 시계, 마지막 칸의 길이] (초). 칸 길이 = 눌림이 그 칸 안 어디였는지 모르는 만큼 (LateDodge).
static func hand() -> Array:
	return [_hand_sec, _hand_step] if driving() else [now(), 0.0]


static func driving() -> bool:
	return _driver_id != 0 and is_instance_id_valid(_driver_id)


## 지금 싸움 시각 (초): 판이 있으면 멈춤을 뺀 시계, 없으면 실제 시각.
static func now() -> float:
	return _sec if driving() else maxf(_sec, _wall())


static func _wall() -> float:
	return Time.get_ticks_msec() / 1000.0
