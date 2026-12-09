class_name GallopData
extends Resource
## 기마 돌진 지나가기 (EnemyBehaviourData.gallop, GallopRun). 사용자 19.0: "기마병은 무슨 회전목마냐 — 뛰는 맛이 없다".
## 공격권 없을 때 고리 둘레를 옆걸음으로 돌던 것 대신: 가속해 들어와 → 영웅을 겨눈 돌진 통로 예고(붉은 띠) → 그대로 달려 지나감 →
## 넘쳐 나간 뒤 넓게 돌아(느려지며 안쪽으로 기울어) → 다시 줄 맞춰 다음 지나가기. 몸은 달리는 쪽을 본다.

@export_group("빠르기 (move_speed 배율)")
## 곧게 달릴 때 / 도는 중 가장 느릴 때.
@export var run_mult: float = 1.2
@export var turn_mult: float = 0.5
## 빨라지기·느려지기 (px/s²).
@export var accel: float = 520.0
@export var decel: float = 640.0
@export_group("돌기")
## 머리 돌리는 빠르기 상한 (°/s). 낮을수록 넓게 돈다 (반지름 ≈ 빠르기 / 각속도).
@export var turn_rate_deg: float = 100.0
## 영웅 쪽과 이 각도(°) 안으로 줄을 맞춰야 돌진 예고를 시작한다 (옆으로 비스듬히 겨누지 않게).
@export var align_deg: float = 28.0
## 빠져나가기: 돌진 뒤나 영웅에게 close_px 안으로 붙으면 곧게 달려 runout_px 밖까지 나간 뒤에야 돈다 (곁에서 좁게 맴돌지 않게).
@export var close_px: float = 120.0
@export var runout_px: float = 300.0
@export_group("공격 중")
## 예고 동안 통로 안으로 달려 들어가는 빠르기 (move_speed 배율): 서서 기다리지 않고 모아 달린다.
@export var windup_run: float = 0.55
## 돌진·예고 달림 중 앞길의 졸병을 옆으로 밀친다 (말과 사람이 한 덩어리로 겹쳐 안 읽히던 것, Codex 12-09). 0이면 끔.
@export var shove_px: float = 64.0
@export var shove_knock: float = 540.0
## 돌진 예고·돌진 동안 기마를 둘레 졸병 위 층으로 (겹쳐도 말이 앞에 보이게).
@export var charge_z: int = 3
@export_group("그림 (판정 그대로)")
## 도는 쪽으로 기울기 (°, 가장 빨리 돌 때).
@export var lean_deg: float = 11.0
## 달리기 한 바퀴에 몸이 뜨는 수와 높이 (px, 곧게 달릴 때 최대).
@export var bounces_per_loop: int = 1
@export var bob_px: float = 6.0
## 디딤마다 말발굽 먼지 (붓 그림, 비면 없음)·소리. 빠르기가 run의 이 몫 아래면 없음.
@export var dust_vfx: SkillVfxData
@export var hoof_sfx: StringName = &"step"
@export var hoof_pitch: float = 0.62
@export var fx_min_ratio: float = 0.6
