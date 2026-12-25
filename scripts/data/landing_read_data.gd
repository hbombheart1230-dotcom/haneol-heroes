class_name LandingReadData
extends Resource
## 내린 자리 이어 노리기의 값 (LandingRead, data/combat/landing_read.tres, 12-25): 한 적장의 공격을 내닫기로 피하면 다른 적장 하나가 내린 자리를 노린다.
## 피해·체력·적 수는 그대로 — 노리는 적장이 제 공격 가운데 하나를 쓴다.

## 난이도별 켬 [보통, 어려움, 지옥].
@export var on_by_mode: PackedInt32Array = PackedInt32Array([0, 1, 1])
## 끝난 뒤 다음 이어 노리기까지 (초).
@export var every: float = 5.0
## 노리는 적장이 몸을 낮추고 영웅을 보는 초. 이 뒤에 예고가 시작된다.
@export var look_time: float = 0.35
## 앞 공격의 예고가 남아 있으면 이만큼 (초)까지만 기다리고, 넘으면 그만둔다.
@export var wait_max: float = 0.8
## 피한 뒤 이만큼 (초)까지 노릴 적장을 찾는다: 바쁘거나 먼 적장이 채비를 마치거나 다가오는 틈 (겨눔은 늘 지금 영웅 자리).
@export var pick_wait: float = 1.0
@export_group("걸어서 벗어날 여유")
## 사람 반응 (초) · 치면서 걷는 몫 (제 걷는 빠르기의 배율) · 그러고도 남아야 하는 초.
@export var react: float = 0.35
@export var walk_k: float = 0.75
@export var spare: float = 0.05
@export_group("상")
## 빗나가면 노린 적장이 이만큼 (초) 빈틈을 보인다 (제 회복이 더 길면 그대로).
@export var open_time: float = 1.3
## 치고 난 뒤 다른 적장이 새 공격을 미루는 초 (이어서 셋이 없게, 되받아칠 틈).
@export var hush_after: float = 0.6
## 빗나갔을 때는 이만큼 (빈틈의 대부분: 되받아치는 상이 다른 적장의 공격에 묻히지 않게).
@export var hush_missed: float = 1.1
@export_group("겨눔")
## 줄 꼴은 영웅을 이만큼 (px) 더 지나 닿을 때만 노린다.
@export var reach_spare: float = 30.0
