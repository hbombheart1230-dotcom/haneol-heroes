class_name BranchEchoLook
extends Resource
## 되울림 그림 수치만 (BranchEchoLayer가 그린다, 동작 BranchRuleEcho와 나눔 — 효과 쪽이 바꿔 끼움).
## 소리 물결: 끊긴 붓 호(arcs개)가 바깥으로 퍼지는 쪽빛 먹 — 적 예고(빨강 채움·온 테)와 모양·색이 다르게. 몸 아래 층.

@export var tex: Texture2D
@export var color: Color = Color(0.16, 0.2, 0.36, 0.45)
@export var arcs: int = 3
## 호 하나가 둘레에서 차지하는 비율 (나머지는 빈틈 — 온 고리가 아님).
@export var arc_share: float = 0.55
@export var thick: float = 10.0
@export var life: float = 0.35
## 퍼짐: 반경 × (grow_from → 1).
@export var grow_from: float = 0.5
@export var erode_from: float = 0.6
@export var z: int = -1
