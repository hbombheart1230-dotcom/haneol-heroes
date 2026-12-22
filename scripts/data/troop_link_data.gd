class_name TroopLinkData
extends Resource
## 합이 보이게 (메인 12-22 두 번째 판, 23용 한산 시안): 버퍼 머리 위 붓 표시(BufferMark) + 대형이 북 박자에 같이 움직임(FormationDrum).
## 첫 판(몸마다 작은 먹 깃)은 북적이는 화면에서 잡티로 보여 버렸다. 피해·탄 수·예고 길이는 그대로.

enum Level { NOW, NEW }

@export var level: Level = Level.NOW
@export_group("버퍼 표시")
## 적 id → 표시 그림 (북·나팔·방울·징). 자리·크기는 막힘 방패(GuardIconData)와 같다.
@export var marks: Dictionary = {}
## 울릴 때 이 배율까지 커졌다 돌아옴 (초).
@export var pulse_scale: float = 1.4
@export var pulse_time: float = 0.26
## 끊김: 두 동강 나며 떨어지는 시간(초)·거리(px)·벌어짐(px).
@export var break_time: float = 0.7
@export var break_fall: float = 70.0
@export var break_apart: float = 26.0
@export_group("북")
## 북 치는 동작 (있는 시트 동작), 박자보다 이만큼 먼저 시작, 보이는 시간(초).
@export var pose: StringName = &"attack"
@export var pose_lead: float = 0.2
@export var pose_time: float = 0.45
## 첫 박에 북에서 줄로 굵은 한 획 (초, 굵기 px). 0초면 없음.
@export var stroke_time: float = 0.2
@export var stroke_width: float = 30.0
@export_group("북 맞춤 줄")
## 마지막 박자 앞뒤 이만큼(초)은 줄이 제 박자로 쏘지 않는다.
@export var quiet: float = 2.0
## 북이 끊기면 겨눔을 풀고 이 세기로 저마다 흩어졌다 (넉백 px/s) 다시 선다.
@export var scatter: float = 260.0
@export var scatter_pose: float = 0.5
