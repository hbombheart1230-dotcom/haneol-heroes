class_name WalkCharge
extends RefCounted
## 걸음 기운 셈 (순수 로직, WalkChargeData): 걸으면 고리가 차고(서 있으면 빠짐), 다 차면 '긴 내닫기 1회'가 쌓인다 (최대 max_stacks).
## 내닫을 때 쌓인 것이 있으면 하나를 써서 긴 내닫기 (거리·피해 배율), 없으면 보통 내닫기.
## (사용자 2026-12-01: 노란 내닫기 게이지 바깥 녹색 고리 → 다 차면 단추가 녹색·숫자로 쌓임, 최대 3, 자동 사용 — 메인 기본값)
## DashAutoSkill이 매 틱 굴리고(시뮬에서도) 내닫기 시작·끝을 알린다. WalkBandDrawer(고리·숫자)·LongDashFx(자국)가 그린다.

## 처음 알려 주기(FirstTimeTip)용: 하나가 쌓인 순간마다, 쌓인 것을 써서 긴 내닫기가 나간 순간.
## 읽는 길: SkillCaster.dash_auto.walk (영웅의 SkillCaster 노드).
signal filled
signal spent_full
## 긴 내닫기 시작(자리·방향)·끝(시작 자리·끝 자리): LongDashFx가 멈춤·소리·자국을 낸다.
signal long_started(at: Vector2, dir: Vector2)
signal long_ended(from: Vector2, to: Vector2)

var data: WalkChargeData
## 고리 0 → 1 (1이 되면 하나 쌓이고 0부터 다시). 다 쌓였으면 0에 머문다.
var k: float = 0.0
## 쌓인 긴 내닫기 수 (0 ~ max_stacks).
var stacks: int = 0
## 지금 걸어온 쪽.
var dir := Vector2.RIGHT
## 지금 내닫기가 긴 내닫기인지 (시작할 때 하나를 썼다). 끝나면 꺼진다.
var long_dash := false
## 마지막으로 하나 쌓인 뒤 흐른 시간(초): 단추 번쩍.
var since_full: float = 99.0
var _long_from := Vector2.ZERO


func _init(d: WalkChargeData = null) -> void:
	data = d if d else WalkChargeData.get_default()


## 쌓인 긴 내닫기가 있는지.
func full() -> bool:
	return data.enabled and stacks > 0


func maxed() -> bool:
	return stacks >= data.max_stacks


## vel: 걷는 속도, top: 최고 속도. 내닫는 동안은 그대로 둔다.
func tick(delta: float, vel: Vector2, top: float, dashing: bool) -> void:
	if not data.enabled:
		k = 0.0
		stacks = 0
		return
	since_full += delta
	if dashing:
		return
	if vel.length() > 1.0:
		dir = vel.normalized()
	if maxed():
		k = 0.0
		return
	var walking := vel.length() > top * data.min_ratio
	k = clampf(k + (delta / maxf(data.fill_time, 0.01) if walking else -data.stand_drain * delta), 0.0, 1.0)
	if k >= 1.0:
		k = 0.0
		stacks += 1
		since_full = 0.0
		filled.emit()


## 고리를 비운다 (구역 넘기: 차던 고리·긴 내닫기 표시가 새 자리로 이어지지 않게). 쌓인 것은 남긴다 (벌어 둔 것). 신호 없음.
func reset() -> void:
	k = 0.0
	long_dash = false


## 모두 비운다 (쓰러짐).
func reset_all() -> void:
	reset()
	stacks = 0
	since_full = 99.0


## 지금 내닫기의 내닫아 치기 피해 배율 (긴 내닫기면 damage_mult, 아니면 1).
func mult() -> float:
	return data.damage_mult if long_dash and data.enabled else 1.0


## 내닫기 시작: 쌓인 것이 있으면 하나를 쓰고 긴 내닫기로. 반환: 거리 배율 (아니면 1).
func begin_dash(at: Vector2, d: Vector2) -> float:
	long_dash = false
	if not full():
		return 1.0
	spend()
	long_dash = true
	_long_from = at
	long_started.emit(at, d)
	return data.dash_mult


## 내닫기 끝 (이어 내닫기로 끊겨도): 긴 내닫기였으면 자국을 알린다.
func end_dash(at: Vector2) -> void:
	if long_dash:
		long_dash = false
		long_ended.emit(_long_from, at)


## 쌓인 것 하나를 쓴다: 쓴 배율 (없으면 1).
func spend() -> float:
	if not full():
		return 1.0
	stacks -= 1
	spent_full.emit()
	return data.damage_mult
