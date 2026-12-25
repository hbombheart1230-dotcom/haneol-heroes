class_name CommanderThreatData
extends Resource
## 적장 위협 (사용자 12-09 승인, 적장 위협 분석 고치기 1~4): 정예·중간 우두머리의 리듬 손잡이.
## 우두머리는 건드리지 않는다 (우두머리 틀은 우두머리 세션 몫). 값은 data/combat/commander_threat.tres.
## 쓰는 곳: CommanderKit(두 속도·피한 자리 이어치기)·Brace(정예 버티기·밀쳐내기)·GruntJoin(졸병 함께 치기)·BigHit(FRAC).

@export_group("켜기 (측정 짝을 같은 SHA로 돌리려고 나눔)")
@export var stagger_on: bool = true  ## 고치기 3: 정예 짧은 멈춤·예고 중 버티기·연타 밀쳐내기
@export var read_on: bool = true  ## 고치기 1: 내닫기 끝을 겨누는 이어치기
@export var two_speed_on: bool = true  ## 고치기 2: 빠른 작은 공격 + 느린 큰 공격 + 늦게 치기
@export var join_on: bool = true  ## 고치기 4: 큰 공격 예고에 둘레 졸병이 같은 박자로

@export_group("정예 버티기 (Brace)")
## 정예 개별 멈춤 길이 배수 (중간 우두머리 EnemyAIData.mid_freeze_scale과 같은 생각). 1 = 그대로.
@export var elite_freeze_scale: float = 0.5
## 정예가 예고 중엔 멈추지 않고 떨기만 (우두머리급 boss_windup_keeps_going과 같은 규칙).
@export var elite_windup_brace: bool = true
## 연타 털기 (Brace, 12-10 보스 틀 욕심 벌과 하나로): 이어 맞으면 멈춤을 털고 짧은 밀쳐내기 (피해 작음, 밀기만).
@export var brace: BraceData

@export_group("두 속도 (CommanderKit)")
## 큰 공격 예고 길이 (초) 사이로 맞춘다.
@export var big_windup_min: float = 1.0
@export var big_windup_max: float = 1.3
## 큰 공격 피해: 영웅 최대 체력 대비 (보통·어려움·지옥).
@export var big_frac_by_level: PackedFloat32Array = PackedFloat32Array()
## 작은 공격 예고 (초)·피해 (영웅 최대 체력 대비, 난이도별).
@export var small_windup: float = 0.5
@export var small_frac_by_level: PackedFloat32Array = PackedFloat32Array()
## 큰 공격에서 만든 작은 공격의 닿는 넓이 배수·회복·쉬는 시간.
@export var small_area: float = 0.7
@export var small_recovery: float = 0.45
@export var small_cooldown: float = 1.3
## 이미 있는 공격 가운데 예고가 이보다 짧으면 그것을 작은 공격으로 쓴다.
@export var small_if_under: float = 0.7
## 큰 공격 가운데 이만큼(0~1)은 다 찬 고리에서 late_hold초 더 숨 고르고 친다.
@export var late_share: float = 0.4
@export var late_hold: float = 0.25

@export_group("피한 자리 이어치기 (CommanderKit)")
## 큰 공격을 피하면 (맞으면 없음) 이 공격으로 내닫기 끝을 다시 겨눈다. 피해는 작은 공격 띠.
@export var read_attack: EnemyAttackData
## 이어치기 예고 길이 (초, 보통·어려움·지옥). 비면 read_attack 그대로. 보통만 길게 (12-25: 걸어서 나갈 틈 -0.18초, 사용자·봇 모두 다른 공격보다 자주 맞음).
## 떨어지는 때는 거의 그대로고 (CommanderBeat가 무적 끝에 맞춤) 예고가 먼저 보인다.
@export var read_windup_by_level: PackedFloat32Array = PackedFloat32Array()
## 큰 공격 친 뒤 이어치기 예고까지 (초).
@export var read_gap: float = 0.1
## 이어치기가 붙은 큰 공격의 회복 상한 (초).
@export var read_base_recovery: float = 0.2
## 피한 뒤 영웅 무적(Player 피하기 무적 1.0초)이 풀리고 이만큼(초) 뒤에 이어치기가 떨어지게 예고 시작을 미룬다.
## 무적 안에 떨어지면 맞을 수 없다 (12-10 측정: 내닫기 끝 맞음 1.0% 그대로였던 까닭).
@export var read_after_invuln: float = 0.05

@export_group("졸병 함께 치기 (GruntJoin)")
@export var join_count: int = 3
## 졸병 공격 닿는 거리 × 이 배수 안에 영웅이 있어야 함께 친다.
@export var join_range_mult: float = 1.3
## 졸병 쉬는 시간이 이만큼(초) 남아 있어도 함께 친다.
@export var join_cooldown_slack: float = 1.0


static func frac_at(arr: PackedFloat32Array, level: int) -> float:
	if arr.is_empty():
		return 0.0
	return arr[clampi(level, 0, arr.size() - 1)]
