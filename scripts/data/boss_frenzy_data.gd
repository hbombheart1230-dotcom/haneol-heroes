class_name BossFrenzyData
extends Resource
## 우두머리 광폭 (사용자 시험판 8: "우두머리 안 아파, 맞을 일이 없어" · "광폭 모드가 있어야 할 듯, 마지막에").
## 모든 난이도에서 체력이 hp_frac 아래로 내려가면 한 번 켜진다 (BossFrenzy). 체력·피해는 그대로 — 빠르고 똑똑하게만:
## 공격 간격·회복 짧게, 예고는 짧아지되 windup_min 밑으로는 안 (읽히게), 따라치기 한 번 이어 붙이기, 따라붙는 내닫기 자주.
## 지옥 단계(extra_phase, 15%)와 다른 문턱 — 광폭은 단계가 아니라 상태라 그 뒤 단계에도 그대로 걸린다.

@export var hp_frac: float = 0.25
@export_group("빠르게")
## 쿨타임 × (공격 사이 간격), 회복 × (치고 난 뒤 틈). 줄여도 쿨타임은 gap_min, 조합 끝 회복은 end_recovery_min 밑으로 안
## (원래 그보다 짧으면 그대로) — 우두머리 리듬 규칙(test_boss_rhythm: 때릴 틈)을 광폭에서도 아주 깨지 않게.
@export var cooldown_mult: float = 1.0
@export var gap_min: float = 1.2
@export var recovery_mult: float = 1.0
@export var end_recovery_min: float = 0.9
## 예고 × . 짧아져도 windup_min초 밑으로는 줄이지 않는다 (우두머리 예고는 이미 0.8초 바닥 — 읽히는 길이).
@export var windup_mult: float = 1.0
@export var windup_min: float = 0.8
@export_group("이어치기")
## 켜면 따라치기가 없는 근접 공격에 같은 공격을 한 번 더 이어 붙인다 (chain_gap초 뒤). 쏘기·부르기 공격은 그대로.
@export var chain_once: bool = false
@export var chain_gap: float = 0.3
@export_group("따라붙기")
## 따라붙는 내닫기(ChaseDashData) 쿨타임 ×.
@export var chase_cooldown_mult: float = 1.0
@export_group("보임")
## 몸에 두르는 먹 기운 (붉은색은 예고 전용이라 쓰지 않는다). 알파 0이면 없음. 반지름 = 몸 × aura_scale.
@export var aura_color: Color = Color(0.04, 0.03, 0.06, 0.65)
@export var aura_scale: float = 2.6
@export var aura_pulse_hz: float = 1.6
## 켜지는 순간 글 (비면 없음)과 멈춤(우두머리 공격만 hold초 쉼, 0이면 없음).
@export var label: String = "광폭"
@export var enter_hold: float = 0.6
@export_group("광폭 중 부르기 (시험판 9 \"몹 막 불러, 대형도 막 불러, 정하지 말고\")")
## 0보다 크면 광폭에 들어가는 순간과 그 뒤 summon_every초마다 무대 물결에서 무작위로 부른다 (FrenzySummons):
## formation_chance 확률로 원거리 대형 하나(살아 있는 대형이 없을 때만), 아니면 잡몹 무리 swarm_min~swarm_max마리.
## 어떤 무리·대형·자리도 고정하지 않고 뽑는다 (생성기 난수 — 시뮬은 씨앗대로). 모두 먹 번짐 예고 뒤 나온다 (warn_spawn).
## max_extra = 화면 위 동시 수 상한: 광폭이 부른 것만이 아니라 우두머리 말고 살아 있는 모든 적 + 나타나는 중인 예고의 합
## (물결 잔당·단계 부하도 센다 — 한꺼번에 너무 많아지지 않게). 넘으면 그만큼 줄이거나 건너뛴다.
@export var summon_every: float = 0.0
@export var formation_chance: float = 0.35
@export var swarm_min: int = 3
@export var swarm_max: int = 5
@export var max_extra: int = 8
## 무리는 영웅에게서 이 거리 띠(px) 무작위 각도에 (벽·바위 밖 safe_point).
@export var swarm_dist: Vector2 = Vector2(300, 440)
