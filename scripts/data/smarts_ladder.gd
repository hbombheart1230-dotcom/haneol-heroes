class_name SmartsLadder
extends Resource
## 난이도 사다리 (사용자 2026-12-01, build/plan/difficulty_structure.md 8-1장):
## 자기 전장 보통은 지도 칸마다 어려워짐 < 원정(다른 영웅의 전장) < 어려움 < 지옥(극악).
##   똑똑함 단계 s = 지도 칸(0·1·2) + 난이도 덤(어려움 +2, 지옥 +3). 보통은 0 (영리함 끔, 메인 12-08 — 원정 덤도 이제 안 씀).
##   적 수치 단계(DifficultyCurve) = 지도 칸 + 원정이면 한 칸 더. 난이도는 수치를 올리지 않는다.
## 영웅 영구 성장은 따라가지 않는다 (강해지는 맛). 원정 덤은 고정 — 원정을 몇 번 했는지로 오르지 않는다. 바퀴는 세지 않는다.
## s를 읽는 곳: 잡몹 성질(Enemy.difficulty_level → EnemyData.active_traits), 중간 우두머리 성질 수(MidBossTraits.for_level),
## 우두머리 뽑기 수(BossDraw.apply), 물결 똑똑함 대형(WaveData.smarts_formations).
## 난이도만 보는 곳: 지옥 우두머리 단계 하나 더(BossFeelData.extra_phase_from), 지옥 전용 성질(EnemyTraitData.min_mode 2), 장치 박자.

const PATH := "res://data/difficulty/smarts_ladder.tres"

## 원정(다른 영웅의 전장)의 똑똑함 덤 (보통에서만; 어려움·지옥은 자기·원정 같음).
@export var expedition_smarts: int = 1
## 원정의 수치 단계 덤 (모든 난이도): 원정 갈 때쯤 영웅이 성장해 있어 똑똑함만으로는 '원정이 더 어렵다'가 안 될 수 있어서 둔 칸.
## 데이터 값은 지금 0 (사용자 2026-12-01): 전장 넷뿐인 0.4.4에서는 원정 = 자기 전장 하나 깬 영웅(성장 +8%)이라
## 수치 한 칸(체력 ×1.11·피해 ×1.1)을 얹으면 서툰 봇 0/12로 지옥만큼 어려웠다 (사다리 측정 씨앗 12). 0.5에서 전장이 늘면 다시 본다.
@export var expedition_tier: int = 1
## 난이도 단계(0 보통·1 어려움·2 지옥)마다 똑똑함 덤. 표 끝을 넘으면 마지막 값.
@export var difficulty_smarts: PackedInt32Array = PackedInt32Array()  # 값은 smarts_ladder.tres (0·2·3)


func difficulty_bonus(level: int) -> int:
	if difficulty_smarts.is_empty() or level <= 0:
		return 0
	return difficulty_smarts[mini(level, difficulty_smarts.size() - 1)]


## 난이도 level, 지도 칸 step, 원정 여부에서 똑똑함 단계.
## 보통(level 0)은 장·원정과 상관없이 0 — 영리함(이어치기 한 고리·졸병 성질·똑똑 대형·앞질러 겨누기·뽑기)은 끈다 (사용자 규칙
## '보통은 개성 장치 켬, 영리함 끔', 메인 12-08). 보통에서 장이 깊을수록 어려운 몫은 개성 장치·큰 박자·우두머리 손잡이·능력치 배율 표.
func smarts(level: int, step: int, expedition: bool = false) -> int:
	var lv := maxi(level, 0)
	if lv == 0:
		return 0
	return boss_smarts(lv, step, expedition)


## 우두머리 고유 수단의 단계 (길막 벽 수·격노 외침 정예 수): 보통에서도 장·원정을 따른다 (영리함이 아니라 우두머리 손잡이, 메인 12-08).
func boss_smarts(level: int, step: int, expedition: bool = false) -> int:
	var lv := maxi(level, 0)
	return maxi(step, 0) + (expedition_smarts if expedition and lv == 0 else 0) + difficulty_bonus(lv)


## 적 수치 단계 (DifficultyCurve): 지도 칸 + 원정 덤.
func tier(step: int, expedition: bool = false) -> int:
	return maxi(step, 0) + (expedition_tier if expedition else 0)


static func get_default() -> SmartsLadder:
	return load(PATH) as SmartsLadder


## 판의 똑똑함 단계: 판 설정의 난이도(BossDraw.level_of) + 이번 판 전장의 지도 칸·원정 (RunPick).
static func level_of(m: Object) -> int:
	var l := get_default()
	var level := BossDraw.level_of(m)
	return l.smarts(level, RunPick.map_step(m), RunPick.is_expedition(m)) if l else maxi(level, 0)


## 판의 우두머리 고유 수단 단계 (boss_smarts).
static func boss_level_of(m: Object) -> int:
	var l := get_default()
	var level := BossDraw.level_of(m)
	return l.boss_smarts(level, RunPick.map_step(m), RunPick.is_expedition(m)) if l else maxi(level, 0)


## 판의 적 수치 단계.
static func tier_of(m: Object) -> int:
	var l := get_default()
	return l.tier(RunPick.map_step(m), RunPick.is_expedition(m)) if l else RunPick.map_step(m)
