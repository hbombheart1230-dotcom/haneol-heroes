class_name DifficultyGate
extends RefCounted
## 난이도 문 한 곳 (코드 정리 12-20): '이 난이도·단계에서 켜지나'를 여기서만 묻는다.
## 두 축: mode = 고른 난이도 (0 보통·1 어려움·2 지옥, Enemy.difficulty_mode) — 우두머리 읽는 수·지옥 수·성질 min_mode.
##         level = 똑똑함 단계 (SmartsLadder: 지도 칸 + 난이도 덤, Enemy.difficulty_level) — 성질 min_level·EnemyAIData *_level.
## 예전 지옥 전용 표시(hell_only)는 min_mode 2와 같아 합쳤다 (어려움에 새지 않게 test_difficulty_gate).

const NORMAL := 0
const HARD := 1
const HELL := 2


## 고른 난이도가 min_mode 이상인가.
static func mode_ok(min_mode: int, mode: int) -> bool:
	return mode >= min_mode


static func hell(mode: int) -> bool:
	return mode_ok(HELL, mode)


## 똑똑함 단계 문 (EnemyAIData *_level): -1 = 끔, 아니면 level 이상에서 켬.
static func level_ok(gate: int, level: int) -> bool:
	return gate >= 0 and level >= gate


## 성질 하나가 켜지나: 고른 난이도(min_mode)를 먼저, 그다음 똑똑함 단계(min_level) 또는 보통의 물결 문(normal_from_wave).
static func trait_on(t: EnemyTraitData, level: int, wave: int, mode: int) -> bool:
	if t == null or not mode_ok(t.min_mode, mode):
		return false
	return t.min_level <= level or (t.normal_from_wave > 0 and wave >= t.normal_from_wave)
