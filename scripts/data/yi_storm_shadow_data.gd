class_name YiStormShadowData
extends Resource
## 칼바람 그림자 값 (YiStormShadow): 순신이 도중에 떠나면 시전 자리에 남아 이어 베는 짙은 쪽빛 먹 그림자. 그림만.

@export_group("먹빛")
## 몸 먹색, 붓결 사이 옅은 쪽빛, 몸 바깥 끊긴 옅은 붓 테 (어두운 바닥·적 무리 속에서도 꼴이 읽히게, 알파 = 세기).
@export var deep: Color = Color(0.045, 0.055, 0.15, 0.94)
@export var wash: Color = Color(0.12, 0.17, 0.4, 1.0)
@export var rim: Color = Color(0.74, 0.81, 0.95, 0.65)
@export var rim_px: float = 2.4
## 옷 농담이 비치는 몫 (순신 두정갑·전립이 읽히게), 칼날 옅은 줄 세기.
@export_range(0.0, 1.0) var detail: float = 0.6
@export_range(0.0, 1.0) var blade: float = 0.5
## 붓 가장자리: 흔들리는 폭(그림 px), 마른 붓처럼 끊기는 몫 0~1.
@export var edge_px: float = 3.0
@export_range(0.0, 1.0) var fray: float = 0.45
## 붓결 방향 (그림 px 기준).
@export var stroke: Vector2 = Vector2(0.88, -0.47)
@export_group("몸짓")
## 앞 벰 자세가 이만큼(초) 마르며 남는다, 처음 진하기.
@export var trail_life: float = 0.16
@export_range(0.0, 1.0) var trail_alpha: float = 0.45
## 막타 자세: 동작, 막타 이만큼(초) 앞부터, 앞으로 내딛는 거리(px).
@export var final_anim: StringName = &"attack3"
@export var final_lead: float = 0.16
@export var final_px: float = 46.0
## 막타 가로 베기 (BodyMotionData.pull_sheet = cast_dash)의 칸마다 그림 속 손 → 칼끝 각 (도, 오른쪽 0·아래 90): 쪽 8 × 칸 6.
## 획과 같은 각의 칸을 골라 그림자도 칼과 획이 함께 돈다 (12-28). 0·1칸은 앞 동작이라 안 쓴다.
@export var swing_deg := PackedFloat32Array([
	-115, 22, -167, 180, -78, -17,
	-125, 82, -119, -143, -43, 11,
	-114, 155, -45, -90, -18, 84,
	-103, -177, 0, -39, 0, 168,
	-76, -146, 27, -3, 174, -165,
	-60, -97, 67, 27, -165, -139,
	-53, -39, 131, 86, -144, -93,
	-77, -7, 173, 153, -119, -45])
@export var hand_px: float = 42.0  ## 그림자 손의 높이: 막타 획의 뿌리를 발밑에서 이만큼 위로
@export var cam_px: float = 90.0  ## 떠난 뒤 막타까지 화면이 시전 자리 쪽으로 덜 따라가는 px, 많아야 (StormLagCam, 0 = 끔)
@export var cam_py: float = 230.0  ## 위아래로는 이만큼까지 (세로로 긴 화면이라 여유가 있다: 뒤로 멀리 달아나도 그림자와 막타가 보이게, 01-02)
@export var cam_ahead: float = 260.0  ## 위아래로 잡을 때 그림자에서 겨눈 쪽으로 이만큼 앞(적과 막타 획)까지 화면에 든다
@export var cam_after: float = 0.15  ## 막타 뒤 이만큼(초) 더 잡고 있다가 돌아온다
@export var cam_margin: float = 110.0  ## 그림자가 화면 끝에서 이만큼 안에 들어올 만큼만 (넓은 화면이면 안 움직인다)
@export_group("사라짐")
## 막타 뒤 머무는 시간, 붓결로 흩어지는 시간, 그만둘 때(다시 시전·쓰러짐·구역 넘기) 흩어지는 시간 (초), 흩어지며 흐르는 거리(px).
@export var hold: float = 0.1
@export var dissolve: float = 0.42
@export var vanish: float = 0.14
@export var drift_px: float = 16.0
