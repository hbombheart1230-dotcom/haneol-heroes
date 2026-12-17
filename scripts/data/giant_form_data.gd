class_name GiantFormData
extends Resource
## 거인 변신 (BossFeelData.giant_form, 12-16 사용자 "초대형은 적용시켜" — 요동 모용희 50% 얼음 거인):
## 광폭이 켜지는 순간(BossFrenzy 외침, 보스 틀이면 무적 외침 동안) 역사 장면 박자처럼 조짐 → 변신 → 충격파.
##   조짐 (omen_time): 몸 둘레에 조짐 그림이 피고 판이 조금씩 흔들린다 (몸은 그대로).
##   변신 (grow_time): 그림 크기 × look_mult, 몸 판정 × body_mult로 부드럽게 커진다.
##   충격파: 둘레 shock_radius 안 영웅을 밀어낸다 (피해 없음 — 외침 무적 동안이라 장면), 졸병은 밖으로 밀리고, 둘레에 장판.
## 변신 뒤 공격 목록은 넓이 × reach_mult, 예고 + windup_add, 거인 공격(stomp)이 붙는다 (BossFrenzy.tuned_for → GiantForm.reach_list).

## 그림 크기 배율 (art_mult에 곱함, 사람 대장 160 → 250이면 1.5625)과 몸 판정 배율 (size_mult에 곱함).
@export var look_mult: float = 1.5625
@export var body_mult: float = 1.4
## 변신 뒤 공격 넓이 배율 (반지름·길이·폭·거리)과 예고 덤 (초).
@export var reach_mult: float = 1.3
@export var windup_add: float = 0.1
## 변신 뒤 공격 목록에 붙는 거인 공격 (붙으면 맞는 발 구르기). 비면 없음.
@export var stomp: EnemyAttackData

@export_group("박자")
## 조짐·변신 시간 (초). 조짐이 시작되는 때 = 광폭 외침 + omen_delay.
@export var omen_delay: float = 0.4
@export var omen_time: float = 1.4
@export var grow_time: float = 1.0
## 조짐 동안 흔들림 (0~1, 0.35초마다)과 충격파 흔들림.
@export var omen_shake: float = 0.12
@export var shock_shake: float = 0.55
## 조짐 그림 (몸 둘레에 0.35초마다)·변신 그림 (커지는 동안 한 번)·충격파 그림 (발밑).
@export var omen_vfx: SkillVfxData
@export var grow_vfx: SkillVfxData
@export var shock_vfx: SkillVfxData
## 변신 끝 붓글씨 (비면 없음).
@export var label: String = ""

@export_group("충격파")
## 밀어내는 둘레 (변신 뒤 몸 판정 가장자리부터, px)·영웅 밀어낼 거리 (px, 0 = 안 밂)·졸병 밀어낼 세기.
@export var shock_radius: float = 260.0
@export var shock_push: float = 200.0
@export var shock_push_time: float = 0.3
@export var shock_grunt_push: float = 420.0
## 충격파 둘레 땅 갈라짐 그림 배율 (CrackMark, 몸 판정 반지름 기준, 0 = 없음).
@export var crack_scale: float = 3.2
## 충격파 뒤 둘레에 까는 장판 (얼음 판 등): 수·우두머리에서 거리(px).
@export var patch: GroundPatchData
@export var patch_count: int = 4
@export var patch_spread: float = 300.0
