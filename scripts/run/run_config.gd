class_name RunConfig
extends Resource
## 한 판(런)의 진행 규칙: 경험치 곡선, 선택지 수, 보스 등장 시각, 난이도 상승.

## 다음 레벨까지 필요 경험치 = xp_base + xp_growth × (현재 레벨 - 1).
@export var xp_base: int = 5
@export var xp_growth: int = 4
@export var choice_count: int = 3
## 보스 등장 시각(초). 보스를 쓰러뜨리면 승리.
@export var boss_time: float = 150.0
## 적 생성 간격이 최소가 되기까지(초).
@export var ramp_time: float = 120.0
## 0보다 크면 이 시간을 버티면 승리 (P0 방식). 0이면 보스 처치만 승리.
@export var survive_time: float = 0.0
## 정예 등장 시각(초). 처치하면 큰 변형(금빛 인장)을 고른다.
@export var elite_times: PackedFloat32Array = PackedFloat32Array([60.0, 110.0])
## 결과 화면 "다시 하기"로 시작한 판: 첫 물결 전에 고르는 패 수 (지난 판의 가르침 패 뒤에 한 화면씩 이어서).
## 2026-12-03 사용자 "맨 처음부터 고르게 하자". 진 판 뒤라 가르침을 물으면 덤은 없다 (고른 수 = 받는 장 수, 15판 신고).
@export var replay_picks: int = 1
## 지난 판의 가르침 패 수 (DefeatLesson.cards): 연패 수 n이면 n번째 칸, 넘으면 마지막 칸 (= 상한).
## 2026-12-04 사용자 "계속 죽으면 몇 장 정도까지": 1패 1장, 2연패 2장, 3연패 이상 3장.
@export var lesson_cards: PackedInt32Array = PackedInt32Array([1, 2, 3])
## 판 안 레벨 곡선·카드 규칙. 비우면 옛 곡선(xp_base·xp_growth), 레벨업 효과 없음.
@export var levels: LevelRules
## 처치 외 점수(연타 마무리·회피·반격·충전)와 상한. 비우면 처치 점수만.
@export var score: ScoreTable
## 난이도 단계 (0 보통·1 어려움·2 지옥). 음수면 고른 난이도(GameSettings.difficulty_id)를 판 시작 때 따른다.
## BossDraw.level_of 같은 곳이 읽는다. 시험이 직접 정하면 그 값을 쓴다.
@export var difficulty_level: int = -1
## 무대 (바닥·소품·시작 문구). docs/scenario.md 3.2의 연표.
@export var stage: StageTheme
