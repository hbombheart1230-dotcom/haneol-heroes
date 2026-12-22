class_name TroopLinkData
extends Resource
## 합이 보이게 (사용자 12-22 "버퍼들 효과 잘 안보이는거", 23): 버퍼 머리 위 붓 표시(BufferMark) + 대형이 북 박자에 같이 움직임(FormationDrum).
## 첫 판(몸마다 작은 먹 깃)은 북적이는 화면에서 잡티로 보여 버렸다. 피해·탄 수·예고 길이는 그대로.

@export_group("버퍼 표시")
## 적 id → 표시 그림 (북·나팔·방울·징). 자리 셈은 막힘 방패(GuardIconData)와 같다.
@export var marks: Dictionary = {}
## 막힘 방패 크기 × 이 배율 (붐비는 한산에서 38px은 줄 병사 사이에 묻혔다).
@export var size_k: float = 1.4
## 그림 칸 머리 끝 × 이 배율: 3D 중장은 그림 칸 위가 많이 비어 표시가 다른 적 자리까지 떠올랐다.
@export var head_k: float = 0.68
## 머리 위로 더 띄우는 거리(px), 적마다 덤 (기마·키 큰 관: 표시가 얼굴을 가리지 않게, 12-22 버퍼 판에서 맞춤).
@export var lift_px: float = 20.0
@export var lifts: Dictionary = {}
## 예고 채움(21)·테(22)에 물들지 않게 그 위.
@export var mark_z: int = 23
## 울릴 때 이 배율까지 커졌다 돌아옴 (초).
@export var pulse_scale: float = 1.4
@export var pulse_time: float = 0.26
## 끊김: 두 동강 나며 떨어지는 시간(초)·거리(px)·벌어짐(px).
@export var break_time: float = 0.7
@export var break_fall: float = 70.0
@export var break_apart: float = 26.0
@export_group("북")
## 북 치는 동작 (있는 시트 동작)을 보일 적: 실제로 북을 멘 적만 (다른 적은 공격 동작이 휘두르기라 예고 없는 공격으로 보인다).
## 박자보다 pose_lead초 먼저 시작, pose_time초 보임.
@export var pose_ids: PackedStringArray = PackedStringArray()
@export var pose: StringName = &"attack"
@export var pose_lead: float = 0.2
@export var pose_time: float = 0.45
## 첫 박에 북에서 줄로 굵은 한 획 (초, 굵기 px). 0초면 없음.
@export var stroke_time: float = 0.2
@export var stroke_width: float = 30.0
@export_group("북 맞춤 줄")
## 첫 박에 무릎 꿇는 동작 (있는 시트 동작, 겨눔 시작까지).
@export var arm_pose: StringName = &"attack"
## 마지막 박자 앞뒤 이만큼(초)은 줄이 제 박자로 쏘지 않는다.
@export var quiet: float = 2.0
## 함께 겨눈 줄의 예고를 한 덩어리로 (VolleyFan). 채움 진하기 (처음, 끝), 가장자리 획 굵기 px.
@export var fan_fill: Vector2 = Vector2(0.26, 0.5)
@export var fan_edge: float = 11.0
## 붓 결: 결마다 대고 떼는 길이(px, 가장 짧게~길게), 가장자리 시작 진하기, 쏘기 직전 번쩍임 때 채움 덤.
@export var fan_head: Vector2 = Vector2(14.0, 60.0)
@export var fan_tail: Vector2 = Vector2(60.0, 210.0)
@export var fan_edge_start: float = 0.7
@export var fan_flash: float = 0.12
## 북이 끊기면 겨눔을 풀고 이 세기로 저마다 흩어졌다 (넉백 px/s) 다시 선다.
@export var scatter: float = 260.0
@export var scatter_pose: float = 0.5
