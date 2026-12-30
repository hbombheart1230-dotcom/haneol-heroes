class_name TellTurnData
extends Resource
## 예고 차례 (TellTurn, 사용자 12-28 세 번째 "아직도 중장들 너무 뭉치고 공격이 겹쳐"). 값은 data/combat/tell_turn.tres.
## 수·피해·예고 길이는 그대로: 언제 새 예고를 시작하는지만. 배열은 난이도 [보통, 어려움, 지옥].

@export var on: bool = true
## 졸병이 치는 순간은 앞뒤 다른 침 (큰 몸 것도)과 이만큼(초) 벌어진다 (탁, 탁, 탁). 0.45에서는 졸병 침이 분당 8.8 → 5.1로 너무 줄었다 (12-29 재기).
@export var grunt_beat: PackedFloat32Array = PackedFloat32Array([0.35, 0.3, 0.25])
## 큰 몸끼리는 이만큼(초).
@export var big_beat: PackedFloat32Array = PackedFloat32Array([0.65, 0.5, 0.42])
## 새 도형이 이미 뜬 도형과 겹치면, 앞 것이 칠 때까지 이만큼(초) 넘게 남은 동안은 시작하지 않는다.
## 0.2·0.3·0.35에서는 졸병 예고 끝 0.15초쯤이 늘 겹쳤다 (12-30 재기, 물결에서 가장 큰 짝). 보통 0.1은 받은 피해가 5% 올라 (288짝) 그 중간.
@export var place_left: PackedFloat32Array = PackedFloat32Array([0.15, 0.12, 0.15])
## 큰 몸은 졸병 도형 위에도 겹쳐 시작하지 않되, 졸병 때문에는 많아야 이만큼(초)만 기다린다 (0 = 안 기다림).
@export var big_over_wait: PackedFloat32Array = PackedFloat32Array([0.25, 0.5, 0.5])
## 대장은 중장·정예·무사의 도형과 겹치는 새 예고를, 앞 것이 칠 때까지 boss_left초 안으로 남을 때까지 미룬다. 많아야 boss_wait초 (0 = 안 미룸). 이어치기와 쏘기는 그대로.
@export var boss_left: float = 0.12
@export var boss_wait: float = 0.6
## 협공이 떠 있으면 졸병은 그것이 떨어지고 이만큼(초) 넘게 지나 칠 예고만 시작한다 (다 쉬면 줄이 많은 한산·노량에서 졸병이 절반만 쳤다, 12-29 재기).
@export var joint_gap: PackedFloat32Array = PackedFloat32Array([0.3, 0.25, 0.2])
## 동시에 뜨는 큰 몸 예고 수 · 저 혼자 치는 졸병 예고 수.
@export var big_cap: PackedInt32Array = PackedInt32Array([2, 3, 4])
@export var grunt_cap: PackedInt32Array = PackedInt32Array([2, 3, 3])
## 이만큼(초) 기다렸으면 풀어 준다: 침이 clash초 안에 겹치는 것만 피한다 (영영 못 치는 적이 없게).
@export var grunt_wait: PackedFloat32Array = PackedFloat32Array([1.6, 1.4, 1.2])
@export var big_wait: PackedFloat32Array = PackedFloat32Array([2.4, 2.0, 1.8])
@export var clash: float = 0.15
## 나보다 이만큼(초) 넘게 먼저 기다린 같은 급이 있으면 그가 먼저.
@export var senior: float = 0.35
## 적장끼리 (어려움·지옥): 도형이 겹치면 앞 것이 칠 때까지 이만큼(초) 안으로 남아야 한다. hold_max 넘게 기다렸으면 long 값.
@export var chief_left: PackedFloat32Array = PackedFloat32Array([0.0, 0.35, 0.3])
@export var chief_left_long: float = 0.6
## 차례를 기다리는 졸병·큰 몸이 옆으로 도는 걸음 (제 빠르기의 몫).
@export var wait_step: float = 0.38

## 대형 밖에서 쏘는 졸병의 차례 (ShotTurns): 이 난이도부터 · 묶음 사이(초, 난이도별) · 함께 겨누는 창(초) · 한 묶음에 몇 · 같은 쪽으로 치는 각도.
@export var shot_from: int = 1
@export var shot_gap: PackedFloat32Array = PackedFloat32Array([0.0, 1.5, 1.2])
@export var shot_join: float = 0.15
@export var shot_most: int = 3
@export var shot_side_deg: float = 50.0


func at(a: PackedFloat32Array, mode: int) -> float:
	return a[clampi(mode, 0, a.size() - 1)]


func cap(big: bool, mode: int) -> int:
	var a := big_cap if big else grunt_cap
	return a[clampi(mode, 0, a.size() - 1)]
