class_name SmartsLadder
extends Resource
## 똑똑함 단계 s = 난이도 단계(보통 0·어려움 1·지옥 2) + 지도 덤 (사용자 2026-12-01, build/plan/growth_smarts_plan.md 2판):
## 영웅 영구 성장은 적이 따라가지 않고(강해지는 맛), 지도(전장 차례)를 따라 적이 똑똑해진다.
## s를 읽는 곳: 잡몹 성질(Enemy.difficulty_level → EnemyData.active_traits), 중간 우두머리 성질 수(MidBossTraits.for_level),
## 우두머리 뽑기 수·지옥 단계 더(BossDraw.apply). 무대 장치 박자는 난이도만 본다 (StageApply._wire_hazards).
## 지도 첫 칸(차례 0)은 덤 0 = 지금과 같다.

const PATH := "res://data/difficulty/smarts_ladder.tres"

## 지도 차례가 이 값들 이상이면 덤 +1씩 (오름차순). 예: [1, 2] → 차례 0: +0, 1: +1, 2: +2.
@export var map_steps: PackedInt32Array = PackedInt32Array([1, 2])


## 지도 차례 step의 덤.
func bonus(step: int) -> int:
	var n := 0
	for v in map_steps:
		if step >= v:
			n += 1
	return n


## 난이도 단계 level과 지도 차례 step에서 똑똑함 단계.
func smarts(level: int, step: int) -> int:
	return maxi(level, 0) + bonus(step)


static func get_default() -> SmartsLadder:
	return load(PATH) as SmartsLadder


## 판의 똑똑함 단계: 판 설정의 난이도(BossDraw.level_of) + 이번 판 전장의 지도 차례(RunPick.map_step) 덤.
static func level_of(m: Object) -> int:
	var l := get_default()
	var level := BossDraw.level_of(m)
	return l.smarts(level, RunPick.map_step(m)) if l else level
