class_name BossFrenzySkillData
extends Resource
## 대장마다 하나인 광폭 새 기술 (사용자 12-23 '추천', build/plan/boss_frenzy_skills_12-23.md, 실행 BossFrenzySkill).
## BossFeelData.frenzy_skill에 건다. 예고는 여기 적은 값이 그대로 나온다 (광폭 예고 ×0.72·거인 넓이·내닫기 읽기를 안 거침).
## 보통은 가진 기술에 더하고, swap_out이 있으면 (시마즈) 그 기술 자리에 들어간다.

## 보통 기술 (사슬 머리, 이어치기는 follow_up). move_name + move_rank 1 = 이름이 화면에 뜬다.
@export var attack: EnemyAttackData
## 어려움·지옥의 더 긴 판 (순번 0 = 어려움, 1 = 지옥, 모자라면 마지막 값). 비면 보통 것.
@export var harder: Array[EnemyAttackData] = []
## 비어 있지 않으면 광폭 목록에서 이 이름(move_name)의 기술을 빼고 그 자리에 넣는다. 그때 every 시계는 쓰지 않는다 (고르기가 낸다).
@export var swap_out: String = ""
## 광폭 목록에서 이 이름의 기술 하나를 trade_in으로 바꿔 넣는다 (29, 디버프: 갈다합·묵포공·시마즈). swap_out과 따로 — 간판 기술은 그대로 남는다.
## 난이도 차이는 디버프 자료의 배열로, 지옥의 겹치는 수는 hell_follow로.
@export var trade_out: String = ""
@export var trade_in: EnemyAttackData
@export_group("언제")
## 포효 뒤 맨 첫 번째만 예고를 이만큼(초) 더 길게.
@export var first_extra: float = 0.3
## 그 뒤로 끝난 때부터 이 초마다 한 번.
@export var every: float = 9.0
## 0보다 크면 첫 번째만 이 거리(px)에서도 시작한다 (포효 동안 멀어진 영웅에게 달려드는 기술). 0 = 기술 제 거리.
@export var first_range: float = 0.0
## 첫 번째를 이 초 안에 못 시작하면 (영웅이 계속 멀리) 기다리던 졸병·정예를 풀어 주고 다음 차례로.
@export var first_wait: float = 6.0
## 필살 바로 뒤라 다른 종류의 평소 공격을 먼저 치게 비켜 줄 때 (BossFrenzySkill._yields), 그것이 안 닿아도 이 초까지만 기다린다.
@export var yield_max: float = 1.5
## 첫 번째가 혼자인 동안의 상한 (초): 사슬이 화면 밖 등으로 멎어도 여기까지만 다른 적이 기다린다.
@export var alone_max: float = 12.0
## 포효가 끝나기 이 초 전부터 다른 적이 새로 겨누지 않는다 (그 전에 날린 화살이 첫 기술과 겹치지 않게).
@export var quiet_lead: float = 1.5
## 시계로 낀 것이 이 초 안에 못 시작하면 접고, retry초 뒤 다시 본다.
@export var give_up: float = 2.5
@export var retry: float = 1.0
## 기술 이름이 떠 있는 초 (다른 간판 기술은 MoveNameStyle.time .8 — 처음 보는 기술이라 더 오래).
@export var name_time: float = 1.3
@export_group("붓 획 (비면 그 대장의 지금 그림)")
## 붓 그림(wind_stroke)은 제 폭의 절반쯤만, 한쪽으로 치우쳐 칠해져 있다: 띠·원 획의 폭 × band_fill, 폭 × band_shift만큼 옮겨 판정을 꽉 채운다.
@export var band_fill: float = 1.7
@export var band_shift: float = 0.14
## 돌진·찌르기 띠 · 부채꼴 · 내려찍기 원 · 속 빈 고리. 색은 body_color·rim_color·light_color.
@export var line: ElementStrokeData
@export var fan: ElementStrokeData
@export var slam: ElementStrokeData
@export var ring: ElementStrokeData
## 있으면 돌진(CHARGE)은 획(line) 대신 이 색으로 눈을 갈고 지나간다 (SnowWake, 갈다합 33). plough_big = 눈발 크기 배율.
@export var plough: FlowPaletteData
@export var plough_big: float = 1.2
## 있으면 찌르기·부채는 획 대신 이 색의 불칼 자국 (FireScar, 시마즈 33). scar_tall = 불 혀의 키 px, scar_stay = 그을린 금이 남는 초 (다음 타까지).
@export var scar: FlowPaletteData
@export var scar_tall: float = 128.0
@export var scar_stay: float = 1.5
## 있으면 돌진(CHARGE)은 획 대신 이 색 띠의 바람 (GaleThrust, 와키자카 34): 치기 gale_lead초 전부터 gale_reach px 안의 바람이 몸 뒤로 당겨졌다가 한 번에 꿰뚫는다.
@export var gale: GradientTexture1D
@export var gale_lead: float = 0.55
@export var gale_reach: float = 230.0


## 고른 난이도(0 보통·1 어려움·2 지옥)의 기술.
func attack_for(mode: int) -> EnemyAttackData:
	if mode <= 0 or harder.is_empty():
		return attack
	return harder[mini(mode - 1, harder.size() - 1)]


func stroke_for(kind: int) -> ElementStrokeData:
	match kind:
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST:
			return line
		EnemyAttackData.Kind.CONE:
			return fan
		EnemyAttackData.Kind.SLAM:
			return slam
		EnemyAttackData.Kind.SHOCKWAVE:
			return ring
	return null
