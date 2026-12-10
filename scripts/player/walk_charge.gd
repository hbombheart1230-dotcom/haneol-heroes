class_name WalkCharge
extends RefCounted
## 걸음 기운 셈 (순수 로직, WalkChargeData): 걸으면 고리가 차고(서 있으면 빠짐), 다 차면 찬 노란 내닫기 칸 하나가 파란 칸(긴 내닫기)이 된다.
## 파란 칸은 내닫기 칸 수까지 (찬 칸보다 많을 수 없다). 내닫을 때 파란 칸을 먼저 쓴다: 긴 내닫기 (거리·피해 배율).
## 찬 노란 칸이 없으면(모두 쿨 중·이미 다 파랑) 고리는 가득 찬 채 기다렸다가, 칸이 차는 순간 바꾼다 (숨은 쌓임 없음 — 보이는 것이 전부).
## (사용자 2026-12-01: 숫자 대신 노란 칸에 같이 쌓기, 색은 파랑, 고리는 조용히·바뀌는 순간만 반짝)
## DashAutoSkill이 매 틱 굴리고(시뮬에서도) 내닫기 시작·끝을 알린다. WalkBandDrawer(고리·숫자)·LongDashFx(자국)가 그린다.

## 처음 알려 주기(FirstTimeTip)용: 하나가 쌓인 순간마다, 쌓인 것을 써서 긴 내닫기가 나간 순간.
## 읽는 길: SkillCaster.dash_auto.walk (영웅의 SkillCaster 노드).
signal filled
signal spent_full
## 파란 칸이 긴 내닫기 없이 비었다 (칸이 모두 파랑일 때 백스텝 등 보통 내닫기가 칸을 씀): 그 칸이 비는 것을 그린다.
signal lost
## 긴 내닫기 시작(자리·방향)·끝(시작 자리·끝 자리): LongDashFx가 멈춤·소리·자국을 낸다.
signal long_started(at: Vector2, dir: Vector2)
signal long_ended(from: Vector2, to: Vector2)

var data: WalkChargeData
## 고리 0 → 1 (1이 되어 바꿀 노란 칸이 있으면 하나 바꾸고 0부터 다시, 없으면 1에서 기다림).
var k: float = 0.0
## 파란 칸 수 (긴 내닫기, 0 ~ 찬 내닫기 칸 수).
var stacks: int = 0
## 지금 걸어온 쪽.
var dir := Vector2.RIGHT
## 지금 내닫기가 긴 내닫기인지 (시작할 때 하나를 썼다). 끝나면 꺼진다.
var long_dash := false
## 마지막으로 칸이 파랑으로 바뀐 뒤 흐른 시간(초): 그 칸 반짝.
var since_full: float = 99.0
## 마지막으로 파란 칸이 그냥 빈 뒤 흐른 시간(초)과 그 칸 자리 (WalkBandDrawer가 빠지는 모양을 그림).
var since_lost: float = 99.0
var lost_at: int = -1
var _long_from := Vector2.ZERO


func _init(d: WalkChargeData = null) -> void:
	data = d if d else WalkChargeData.get_default()


## 쌓인 긴 내닫기가 있는지.
func full() -> bool:
	return data.enabled and stacks > 0


## vel: 걷는 속도, top: 최고 속도, charges: 지금 찬 내닫기 칸 수 (파란 칸의 한도). 내닫는 동안은 그대로 둔다.
func tick(delta: float, vel: Vector2, top: float, dashing: bool, charges: int = 1 << 20) -> void:
	if not data.enabled:
		k = 0.0
		stacks = 0
		return
	since_full += delta
	since_lost += delta
	# 보통 내닫기(백스텝)는 노란 칸부터 쓴다: 파란 칸은 찬 칸의 오른쪽 끝이 아니라 남은 찬 칸 안에 그대로 (사용자 2026-12-01).
	# 칸이 모두 파랑일 때만 파란 칸 하나가 빈다 — 조용히 없어지지 않게 그 칸 자리를 알린다.
	if stacks > maxi(charges, 0):
		stacks = maxi(charges, 0)
		since_lost = 0.0
		lost_at = stacks
		lost.emit()
	if dashing:
		return
	if vel.length() > 1.0:
		dir = vel.normalized()
	if k < 1.0:
		var walking := vel.length() > top * data.min_ratio
		k = clampf(k + (delta / maxf(data.fill_time, 0.01) if walking else -data.stand_drain * delta), 0.0, 1.0)
	if k >= 1.0 and stacks < charges:  # 바꿀 노란 칸이 있을 때만 (없으면 가득 찬 채 기다림)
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
	since_lost = 99.0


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
