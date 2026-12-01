class_name WalkCharge
extends RefCounted
## 걸음 기운 셈 (순수 로직, WalkChargeData): 걸으면 차고, 서 있으면 빠지고, 내닫아 쳐서 쓰면 비운다.
## DashAutoSkill이 매 틱 굴리고(시뮬에서도), WalkChargeTail이 그린다.

## 처음 알려 주기(FirstTimeTip)용: 기운이 가득 찬 순간(0 → 1을 넘을 때마다), 가득 찬 채 내닫아 쳐서 쓴 순간.
## 읽는 길: SkillCaster.dash_auto.walk (영웅의 SkillCaster 노드).
signal filled
signal spent_full

var data: WalkChargeData
## 0 → 1 (1 = 가득).
var k: float = 0.0
## 지금 걸어온 쪽 (꼬리 방향).
var dir := Vector2.RIGHT


func _init(d: WalkChargeData = null) -> void:
	data = d if d else WalkChargeData.get_default()


func full() -> bool:
	return data.enabled and k >= 1.0


## vel: 걷는 속도, top: 최고 속도. 내닫는 동안은 그대로 둔다 (가득 찬 채 내닫아 쳐야 쓴다).
func tick(delta: float, vel: Vector2, top: float, dashing: bool) -> void:
	if not data.enabled:
		k = 0.0
		return
	if dashing:
		return
	if vel.length() > 1.0:
		dir = vel.normalized()
	var walking := vel.length() > top * data.min_ratio
	var was_full := k >= 1.0
	k = clampf(k + (delta / maxf(data.fill_time, 0.01) if walking else -data.stand_drain * delta), 0.0, 1.0)
	if k >= 1.0 and not was_full:
		filled.emit()


## 비운다 (쓰러짐·구역 넘기: 기운·꼬리가 새 자리로 이어지지 않게). 신호 없음.
func reset() -> void:
	k = 0.0


## 가득 찼을 때의 피해 배율 (쓰지는 않는다, 안 찼으면 1). 실제로 맞힌 게 확인되면 spend로 비운다.
func mult() -> float:
	return data.damage_mult if full() else 1.0


## 가득 찬 기운을 쓴다: 쓴 배율 (안 찼으면 1).
func spend() -> float:
	if not full():
		return 1.0
	k = 0.0
	spent_full.emit()
	return data.damage_mult
