class_name PilsalMixData
extends Resource
## 필살 두 가지를 섞어 낸다 (PilsalMix, BossFrameData.pilsal_mix — 12-25 사용자 "매번 문제 답이 나오네 … 필살을 섞는 게 맞는지").
##   ㉮ 푸는 필살: 틀의 답(pilsal_answer) 그대로, 풀면 기꺾.  ㉯ 문제 없는 필살(plain): 범위 밖으로 피하기만, 끝나면 대장이 지쳐 칠 틈 (기꺾 아님).
## 차례: 첫째 ㉮, 둘째 ㉯, 그 뒤는 둘씩 묶어 하나씩 무작위 차례 (같은 것이 셋 잇달지 않는다).

## ㉯의 큰 박자 (사슬·지침 초). 사슬 한 타의 몫 + 포격 몫 = 틀의 pilsal_hit_frac ('다 맞으면 50%').
@export var plain: BigBeatData
## ㉯ 뒤따르는 포격: 표시 모양, 발 수, 발 사이(초), 예고(초), 한 발 몫 (영웅 최대 체력 대비).
@export var shell: BossMarkData
@export var shells: int = 3
@export var shell_gap: float = 0.35
@export var shell_tell: float = 1.0
@export var shell_frac: float = 0.05
## ㉯ 뒤 지친 초 [보통, 어려움, 지옥]. 보통이 긴 까닭: 둘째 필살이 기꺾을 못 주게 되어 (한 판 1.8 → 1.1번) 보통 이김이 36 → 30/48로 준 것을 메운다.
@export var tired_time: PackedFloat32Array = PackedFloat32Array([5.0, 3.0, 3.0])
## ㉯ 시작 소리 (BigMoment id)와 몸짓 (BossHeldPose: 동작·버틸 칸 초·드는 초).
@export var arm_moment: StringName = &"pilsal_tide"
@export var pose: String = ""
@export var pose_to: float = 0.5
@export var pose_raise: float = 0.9
## ㉯ 시작부터 덮치는 쪽에 모이는 바람·물살 (PilsalTyphoonView 그림 자료).
@export var look: PilsalHindranceData
