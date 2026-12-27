class_name BossEscortData
extends Resource
## 대장의 약점을 메우는 호위 하나 (BossEscort, 12-25 — 설계 build/plan/enemy_group_rules_12-23.md 6장). BossFrameCallsData.escort에 건다.
## 호위는 광폭이 부르는 정예나 중장 가운데 하나이고 (적 수는 그대로), 쓰는 공격은 그 호위의 제 공격 한 타뿐이다.

## 호위 적 번호 (EnemyData.id)와 약점 한 줄 (사람이 읽는 말, 화면에는 안 나옴).
@export var id: StringName = &""
@export_multiline var weakness: String = ""
## 끼어들 때 쓰는 제 공격의 종류 (EnemyAttackData.Kind): 줄이라야 한다 — 1 사격 한 발, 4 돌진, 6 찌르기.
@export var kind: EnemyAttackData.Kind = EnemyAttackData.Kind.SHOOT
## 지옥 겹침: 대장의 이 기술(첫 타 move_name)의 끝 타에만.
@export var move: StringName = &""

## 어려움부터: 대장 체력이 이 비율 아래로 내려가면 호위가 온다 (보통은 광폭에). 문턱에서 오던 중장 몫을 앞당긴 것이라 적 수는 그대로.
@export var arrive_hp: float = 0.9

@export_group("끼어드는 한 타")
## 예고(초)와 폭 상한(px): 앞 공격을 피한 뒤 걸어서 나갈 수 있게 (반응 0.35초를 빼고 약 75px).
@export var windup: float = 1.0
@export var max_width: float = 100.0
## 호위가 화면 끝에서 이만큼(px) 넘게 안에 있을 때만 시작한다 (12-26 낱장: 쏘는 이가 화면 끝에 잘려 누가 치는지 몰랐다).
@export var edge: float = 60.0

@export_group("어려움: 빈틈 메우기")
## 그로기가 끝난 뒤·큰 공격이 지나간 뒤 이 초 안에 대장이 쉬는 때 끼어들고 (호위가 맞아 비틀거리는 동안 놓치지 않게 길다), 한 번 끼어들면 이 초 동안 쉰다.
@export var cover_time: float = 5.0
@export var cover_every: float = 6.0
@export var cover_every_hell: float = 4.5
## 끼어들 때를 이만큼(초)까지만 기다린다 (제 공격을 미루는 동안). 넘으면 제 공격을 한 번 한다.
@export var wait_max: float = 3.0

@export_group("짝으로 보이기 (BossEscortWalk)")
## 빈틈을 기다리는 호위가 대장 곁에 설 때 두 몸 사이 틈(px)과, 이만큼(px) 안이면 다 온 것, 걸어오는 빠르기 배율.
@export var beside_gap: float = 26.0
@export var beside_near: float = 14.0
@export var beside_speed: float = 1.25
## 대장이 멀리 있을 때 앞으로 나서는 거리 (영웅에서, 치는 거리의 몫).
@export var front_at: float = 0.8
## 호위가 칠 때 대장이 그 줄에서 비켜서는 거리(px)와 빠르기 배율.
@export var yield_px: float = 80.0
@export var yield_speed: float = 1.6
## 그 순간 둘의 머리 위에 같은 표식이 떠 있는 초.
@export var mark_time: float = 0.8

@export_group("지옥: 정해진 겹침")
## 대장이 치기 이만큼(초) 전에 호위가 예고를 시작한다.
@export var lead: float = 0.3
@export var overlap_every: float = 4.5
## 정해진 기술이 이만큼(초) 더 안 나오면 묶지 않는 다른 기술에도 붙는다 (판마다 고르는 기술이 달라 한 번도 못 보는 일이 없게).
@export var any_after: float = 1.5
## 겹친 타가 떨어진 뒤 대장이 쉬는 초 (이어치기는 건너뛴다): 다음 예고가 아무리 짧아도(0.45초) 호위의 타 뒤에 온다.
@export var rest: float = 0.9

@export_group("지옥: 이어받기 (BossEscortHeir)")
## 호위가 쓰러지고 이만큼(초) 뒤에 나와 있는 다른 적장이 잇는다 (음수 = 안 이음). 이어받은 뒤 이만큼(초)은 끼어들지 않는다 (누가 잇는지 볼 틈).
@export var heir_after: float = 1.5
@export var heir_rest: float = 1.0
## 이어받는 순간 제자리에 서서 무기를 치켜드는 초 (외침 동작이 있는 적만, 0 = 안 함). heir_rest 안에 끝난다.
@export var heir_show: float = 0.6
