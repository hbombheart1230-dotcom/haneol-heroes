class_name FoePairSyncData
extends Resource
## 협공의 새 뼈대 (메인 12-26, FoePairSync): 적장 둘의 원래 공격의 때와 자리를 맞춘다. 난이도 칸은 [보통, 어려움, 지옥].

## 켜기. 꺼져 있으면 예전 협공 (FoePairs) 그대로.
@export var on: bool = false
## 앞 적장이 친 뒤 짝이 치기까지 (초).
@export var gaps: PackedFloat32Array = PackedFloat32Array([0.8, 0.5, 0.35])
## 짝의 겨눔: 0 선 자리 · 1 앞 공격을 피해 갈 쪽 · 2 넓은 쪽을 막고 좁은 쪽은 비움.
@export var aims: PackedInt32Array = PackedInt32Array([0, 1, 2])
## 같은 짝이 다시 맞추기까지 (초).
@export var every: float = 6.0
## 걸어 나갈 자리가 없으면 짝을 이만큼 늦춰 한 번 더 본다 (초). 그래도 없으면 이번은 없다.
@export var late: float = 0.3
## 늦어도 되는 만큼 (초): 짝의 예고가 길어 이보다 늦게 떨어지면 안 쓴다.
@export var slack: float = 0.1
@export_group("쉼 당겨 쓰기")
## 짝의 남은 쉼이 이만큼 이하면 쉼을 끊고 때를 맞춘다 (초, 메인 12-26). 준비된 적장은 바로 제 공격을 해서, 준비된 짝만 쓰면 한 판에 0.5번뿐이었다.
@export var pull: PackedFloat32Array = PackedFloat32Array([0.3, 0.5, 0.8])
## 제 공격이 끝났거나 기절·휘청에서 깨어난 뒤 이만큼은 당기지 않는다 (초): 때릴 틈은 늘 남는다.
@export var opening: float = 0.6
## 당긴 만큼 다음 쉼에 돌려주나 (공격 횟수는 그대로, 때만 맞춤).
@export var give_back: Array[bool] = [true, true, false]
@export_group("걸을 자리")
## 영웅이 걷는 빠르기의 몫 (치면서 걷는 느린 쪽) · 도형에서 떨어질 여유 (px) · 피할 쪽을 겨눌 때 도형 밖으로 더 나간 거리 (px).
@export var walk_k: float = 0.75
@export var react: float = 0.35  # 예고를 보고 움직이기까지 (초)
@export var clear_px: float = 10.0
@export var side_px: float = 40.0
## 좌우 가운데 어느 쪽이 넓은지 볼 거리 (px).
@export var side_look: float = 320.0
@export_group("알림")
## 때를 맞추는 순간 둘 머리 위 한패 표식 (HeadMark PAIR, 초). 예고 안에 들어간다.
@export var mark_time: float = 0.45
## 앞 적장의 이어치기는 짝이 친 뒤 이만큼 지나 친다 (초): 셋이 한꺼번에 떨어지지 않게.
@export var follow_after: float = 0.45
