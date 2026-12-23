class_name CommanderBasicData
extends Resource
## 대장 평타 (사용자 12-22 '응': 시마즈 광폭 전/광폭 시안): 기술 사이에 끼우는 가벼운 칼질과, 광폭 전·뒤 대장답게 싸우는 값.
## 대장 하나에 하나 (CommanderBasicTable). 칼붓(EnemyBladeTrail)만 그리고 고리·터짐·바닥 그림은 없다.
## 광폭 뒤 빠르기(BossSpeedAfter)와 곱하지 않는다 — 예고 길이는 늘 이 값, 광폭은 빈 틈만 줄인다.

## 끄면 이 대장은 예전처럼 기술만 (아래 광폭 값도 모두 안 건다).
@export var enabled: bool = true

## 평타 칼질이 닿을 때 그리는 한 획 (CommanderBasicFx, 12-23): 그림 없이 엔진이 그림. 비면 몸동작만.
@export var flow: FlowRibbonData

## 이미 있는 가까운 베기(기술)에 입히는 한 획 (12-23 메인: 새 평타를 더하지 않고 있는 칼 베기에 칼붓). 기술 값 그대로(평타 틀보다 굵고 길게).
@export var skill_flow: FlowRibbonData
## skill_flow를 입히는 기술 이름 (EnemyAttackData.move_name).
@export var skill_moves: Array[StringName] = []

@export_group("칼질")
## 번갈아 쓰는 칼질 (EnemyAttackData, 피해는 damage_by_level이 덮는다). 큰 한 방 문턱(BigHitData.min_damage) 아래여야 숨죽임을 안 부른다.
@export var swings: Array[EnemyAttackData] = []
## 피해 (보통·어려움·지옥).
@export var damage_by_level: PackedInt32Array = PackedInt32Array([8, 10, 12])

@export_group("광폭 전 차례")
## 기술을 친 뒤 칼질 예고까지 · 칼질 뒤 다음 기술까지 (때릴 틈) · 영웅이 안 닿으면 기다리는 시간 (초).
@export var rest_before: float = 0.35
@export var rest_after: float = 0.8
@export var give_up: float = 0.6
## 기술 하나 뒤 칼질 수. 친 기술의 쿨이 long_cooldown초 이상이면 swings_long번.
@export var swings_per_skill: int = 1
@export var swings_long: int = 2
@export var long_cooldown: float = 1.5

@export_group("광폭 차례")
@export var frenzy_rest_before: float = 0.2
@export var frenzy_rest_after: float = 0.2
@export var frenzy_give_up: float = 0.3
@export var frenzy_swings: int = 1
## 광폭 천장: 지난 10초에 이 대장이 이만큼 쳤으면 칼질을 끼우지 않는다 (칼질이 먼저 양보, 기술은 그대로). 0 = 없음.
@export var frenzy_strike_cap: int = 0

@export_group("묶어 두기 금지")
## 적장 모두가 함께 쓰는 칼질 틈 (벌주기 틈 punish_gap과 같은 원칙, 따로 셈).
@export var shared_gap: float = 0.8
## 맞은 뒤 이 대장의 다음 타가 닿기까지 적어도 이만큼(초).
@export var after_hit: float = 0.9
## 칼질 뒤 이어지는 기술이 걸어서 못 피하는 것(여유 < tight_margin)이면 쉼을 이만큼으로 — 내닫기를 두 번 잇달아 쓰게 하지 않는다.
@export var tight_rest: float = 0.45
@export var tight_margin: float = 0.1
## 여유 셈 = 예고 − 사람 반응 − 가장 나쁜 자리에서 걸어 나갈 시간.
@export var react: float = 0.35

@export_group("광폭 싸움 방식")
## 칼질이 남은 동안 물러남·둘레 돌기를 미룬다 (CommanderEngage).
@export var stay_for_swing: bool = true
## 광폭 동안: 늘 붙어 있음 · 끝 무렵 피하기(A) 끔 · 졸병은 큰 기술 동안에도 덤빔 (필살 동안은 모두 숨죽임, 정예·중장은 늘 숨죽임).
@export var frenzy_stay: bool = true
@export var frenzy_no_dodge: bool = true
@export var frenzy_trash_free: bool = true
## 졸병이 풀린 동안 졸병 동시 예고 상한 (겹친 예고로 나갈 틈이 없어지지 않게).
@export var frenzy_trash_cap: int = 2
## 광폭 걷기 = 광폭 전 걷기 × 이 값. 0보다 크면 뒤 단계 걷기 배율(BossSpeedAfter, 1.35)을 갈음한다 — 곱해지지 않는다.
## 12-22 재기: 1.35면 431px/s라 영웅(순신 393)보다 겨우 빨라 다가오는 게 안 느껴졌다.
@export var frenzy_move: float = 0.0
## 광폭에서도 화면 밖 따라붙기 (빠르기는 광폭 전과 같게, 곱하지 않음). 화면 안에 들어오면 바로 광폭 걷기.
@export var frenzy_catchup: bool = false
## 몸 동작 (그림만, 12-22 사용자 "광폭 전후 속도 차이를 못 느끼겠다"): 광폭 휘두름 빠르기 = 줄어든 예고 비율 (BossSpeedAfter),
## 예고가 그대로인 평타는 frenzy_swing_basic, 위 끝 frenzy_swing_max. 판정·예고 길이는 안 바뀐다.
@export var frenzy_swing_basic: float = 1.35
@export var frenzy_swing_max: float = 1.6


func rest(frenzy: bool, before: bool) -> float:
	if before:
		return frenzy_rest_before if frenzy else rest_before
	return frenzy_rest_after if frenzy else rest_after


func count_after(skill: EnemyAttackData, frenzy: bool) -> int:
	if frenzy:
		return frenzy_swings
	return swings_long if skill != null and skill.cooldown >= long_cooldown else swings_per_skill


func damage_at(level: int) -> int:
	return damage_by_level[clampi(level, 0, damage_by_level.size() - 1)] if not damage_by_level.is_empty() else 0


## 순수: 걸어서 피할 여유(초). 부채꼴은 몸 사이 가장 나쁜 거리에서 (바깥으로 나가기와 옆으로 나가기 가운데 짧은 쪽), 그 밖엔 반지름·폭 반.
static func walk_margin(d: EnemyAttackData, speed: float, react_s: float) -> float:
	return d.windup - react_s - out_px(d) / maxf(speed, 1.0)


## 순수: 가장 나쁜 자리에서 판정 밖까지 거리(px).
static func out_px(d: EnemyAttackData) -> float:
	match int(d.kind):
		EnemyAttackData.Kind.CONE:
			var half := deg_to_rad(d.angle_degrees * 0.5)
			var k := sin(half) if half < PI * 0.5 else 1.0
			return d.radius * k / (1.0 + k)  # 바깥 r−x 와 옆 x·sin이 같아지는 자리
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST:
			return d.width * 0.5
	return d.radius
