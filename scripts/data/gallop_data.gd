class_name GallopData
extends Resource
## 말의 움직임 (GallopRun: 졸병 기마 · RiderStance: 졸병과 중장): 선다 → 제자리에서 모은다 → 터진다 → 버티며 멎는다 → 걸어 돌아간다.
## 19.0 "회전목마"(고리 둘레 옆걸음)와 37 "묵직함이 떨어져"(쉬지 않고 달려 지나가던 것)를 지나 지금 모양.

## 졸병 기마가 멀리서 달려올 때 (move_speed 배율).
@export var run_mult: float = 1.2
## 영웅 쪽과 이 각도(°) 안으로 줄을 맞춰야 돌진 예고를 시작한다 (옆으로 비스듬히 겨누지 않게).
@export var align_deg: float = 28.0
## 선 졸병 기마는 영웅이 이만큼(px) 붙어야 자리를 옮긴다.
@export var close_px: float = 120.0
@export_group("서고·터지고·멎기 (37, RiderStance)")
## 영웅에서 이만큼(px) 떨어져 선다. 졸병 기마는 ± stand_band 안이면 그 자리.
@export var stand_px: float = 310.0
@export var stand_band: float = 30.0
## 서서 노려보는 초 (짧게~길게, 설 때마다 다름).
@export var stand_sec: Vector2 = Vector2(0.6, 1.0)
## 가려는 걸음이 제 빠르기의 이 몫을 넘으면 떠나고, 이 몫 아래면 선다 (자리의 작은 흔들림은 따라가지 않는다).
@export var go_from: float = 0.9
@export var stop_below: float = 0.7
## 다른 큰 몸과 이만큼 겹치면 서 있을 초를 다 안 채우고 비킨다.
@export var part_from: float = 0.3
## 돌아서기: 볼 쪽이 turn_from도 넘게 어긋나면 turn_to도까지, 초마다 step_turn_deg도, step_speed px/s의 작은 걸음으로.
@export var turn_from: float = 24.0
@export var turn_to: float = 7.0
@export var step_turn_deg: float = 250.0
@export var step_speed: float = 110.0
## 중장이 서러 가는 걸음 (제 빠르기 배율).
@export var walk_mult: float = 1.4
## 영웅 곁에서 걸어 나갈 때 적어도 벌리는 px (돌진), 칼은 제 닿는 거리의 이 몫.
@export var near_px: float = 225.0
@export var near_melee: float = 0.85
## 중장은 영웅에서 stand_px + 이만큼 안이고 clear_px 안에 다른 큰 몸이 없으면, 정해진 자리까지 돌아가지 않고 거기 선다 (대장전은 BossRanks 자리 그대로).
@export var settle_px: float = 50.0
@export var clear_px: float = 230.0
## 영웅이 crowd_px 안에 이만큼(초) 붙어 있으면 걸어 나가기를 그만두고 그 자리에서 맞선다.
@export var crowd_px: float = 150.0
@export var crowd_sec: float = 1.3
## 걷는 중 머리 돌리기 (°/s)와 빨라지기 (px/s²).
@export var walk_turn_deg: float = 190.0
@export var walk_accel: float = 420.0
## 서느라 돌진을 미루는 끝 (초).
@export var wait_max: float = 3.5
## 돌진에 걸리는 초의 배율 (길이는 그대로), 끝에서 미끄러지는 초와 더 미끄러지는 px, 멎은 뒤 버티는 초.
@export var burst_mult: float = 0.8
@export var skid_sec: float = 0.26
@export var skid_px: float = 30.0
@export var brace_sec: float = 0.42
@export_group("공격 중")
## 돌진·예고 달림 중 앞길의 졸병을 옆으로 밀친다 (말과 사람이 한 덩어리로 겹쳐 안 읽히던 것, Codex 12-09). 0이면 끔.
@export var shove_px: float = 64.0
@export var shove_knock: float = 540.0
## 돌진 예고·돌진 동안 기마를 둘레 졸병 위 층으로 (겹쳐도 말이 앞에 보이게).
@export var charge_z: int = 3
@export_group("그림 (판정 그대로)")
## 달리기 한 바퀴에 몸이 뜨는 수와 높이 (px, 곧게 달릴 때 최대).
@export var bounces_per_loop: int = 1
@export var bob_px: float = 6.0
## 디딤마다 말발굽 먼지 (붓 그림, 비면 없음)·소리. 빠르기가 run의 이 몫 아래면 없음.
@export var dust_vfx: SkillVfxData
@export var hoof_sfx: StringName = &"step"
@export var hoof_pitch: float = 0.62
@export var fx_min_ratio: float = 0.6
