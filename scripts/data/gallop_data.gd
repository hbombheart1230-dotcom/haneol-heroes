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
@export_group("서고·터지고·멎기 (37, RiderStance)")
## 영웅에서 이만큼(px) 떨어져 선다. 졸병 기마는 ± stand_band 안이면 그 자리.
@export var stand_px: float = 330.0
@export var stand_band: float = 30.0
## 서서 노려보는 초 (짧게~길게, 설 때마다 다름).
@export var stand_sec: Vector2 = Vector2(0.8, 1.4)
## 가려는 걸음이 제 빠르기의 이 몫을 넘으면 떠나고, 이 몫 아래면 선다 (자리의 작은 흔들림은 따라가지 않는다).
@export var go_from: float = 0.9
@export var stop_below: float = 0.4
## 다른 큰 몸과 이만큼 겹치면 서 있을 초를 다 안 채우고 비킨다.
@export var part_from: float = 0.3
## 돌아서기: 볼 쪽이 turn_from도 넘게 어긋나면 turn_to도까지, 초마다 step_turn_deg도, step_speed px/s의 작은 걸음으로.
@export var turn_from: float = 32.0
@export var turn_to: float = 7.0
@export var step_turn_deg: float = 165.0
@export var step_speed: float = 75.0
## 걷는 중 머리 돌리기 (°/s)와 빨라지기 (px/s²).
@export var walk_turn_deg: float = 190.0
@export var walk_accel: float = 420.0
## 서느라 돌진을 미루는 끝 (초).
@export var wait_max: float = 3.5
## 돌진에 걸리는 초의 배율 (길이는 그대로), 끝에서 미끄러지는 초와 더 미끄러지는 px, 멎은 뒤 버티는 초.
@export var burst_mult: float = 0.7
@export var skid_sec: float = 0.26
@export var skid_px: float = 30.0
@export var brace_sec: float = 0.5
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
