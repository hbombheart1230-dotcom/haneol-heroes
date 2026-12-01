class_name WalkCharge
extends RefCounted
## 걸음 기운 셈 (순수 로직, WalkChargeData): 걸으면 차고, 서 있으면 빠지고, 가득 찬 채 내닫으면 그 내닫기가 길게 나가며 비운다.
## DashAutoSkill이 매 틱 굴리고(시뮬에서도) 내닫기 시작·끝을 알린다. WalkBandDrawer(게이지 띠)·LongDashFx(자국)가 그린다.

## 처음 알려 주기(FirstTimeTip)용: 기운이 가득 찬 순간(0 → 1을 넘을 때마다), 가득 찬 채 써서 긴 내닫기가 나간 순간.
## 읽는 길: SkillCaster.dash_auto.walk (영웅의 SkillCaster 노드).
signal filled
signal spent_full
## 긴 내닫기 시작(자리·방향)·끝(시작 자리·끝 자리): LongDashFx가 멈춤·소리·자국을 낸다.
signal long_started(at: Vector2, dir: Vector2)
signal long_ended(from: Vector2, to: Vector2)

var data: WalkChargeData
## 0 → 1 (1 = 가득).
var k: float = 0.0
## 지금 걸어온 쪽 (꼬리 방향).
var dir := Vector2.RIGHT
## 지금 내닫기가 긴 내닫기인지 (시작할 때 가득 찬 기운을 썼다). 끝나면 꺼진다.
var long_dash := false
## 가득 찬 뒤 흐른 시간(초, 안 찼으면 0): 게이지 띠 번쩍.
var since_full: float = 0.0
var _long_from := Vector2.ZERO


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
	since_full = since_full + delta if k >= 1.0 else 0.0


## 비운다 (쓰러짐·구역 넘기: 기운·꼬리가 새 자리로 이어지지 않게). 신호 없음.
func reset() -> void:
	k = 0.0
	long_dash = false
	since_full = 0.0


## 지금 내닫기의 내닫아 치기 피해 배율 (긴 내닫기면 damage_mult, 아니면 1).
func mult() -> float:
	return data.damage_mult if long_dash and data.enabled else 1.0


## 내닫기 시작: 가득 찼으면 기운을 쓰고 긴 내닫기로. 반환: 거리 배율 (아니면 1).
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


## 가득 찬 기운을 쓴다: 쓴 배율 (안 찼으면 1).
func spend() -> float:
	if not full():
		return 1.0
	k = 0.0
	spent_full.emit()
	return data.damage_mult
