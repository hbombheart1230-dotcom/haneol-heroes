class_name BranchBoltLook
extends Resource
## 번개 튐 그림 수치만 (BranchBoltLayer가 그린다, 동작 BranchRuleBolt와 나눔). 옅은 보랏빛 붓 번개 선 — 흰·빨강·금 X.

@export var tex: Texture2D
@export var color: Color = Color(0.62, 0.56, 0.92, 0.75)
@export var shade: Color = Color(0.05, 0.04, 0.09, 0.5)
@export var thick: float = 12.0
@export var life: float = 0.2
@export var erode_from: float = 0.6
@export var z: int = 5
## 두 끝에서 이만큼 비움 (적 몸 위를 지나지 않게).
@export var edge_gap: float = 26.0
## 끊긴 획 수와 한 획이 차지하는 비율.
@export var dashes: int = 3
@export var dash_share: float = 0.7
