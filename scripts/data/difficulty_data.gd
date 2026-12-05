class_name DifficultyData
extends Resource
## 난이도 한 단계 (보통·어려움·지옥). 보통·어려움은 수치를 올리지 않는다 — 어려워지는 것은 적이 영리해지는 것
## (우두머리 기술 뽑기 BossDraw의 draws_by_level, 중간 우두머리 특성 등이 level을 읽는다).
## 예외: 지옥만 stats로 정예·우두머리 수치를 올린다 (사용자 2026-12-07, DifficultyStats).

@export var id: StringName = &"normal"
## 화면에 나오는 이름 (한국어).
@export var title: String = "보통"
## 0 보통, 1 어려움, 2 지옥. 다른 데이터(draws_by_level 같은 배열)의 순번.
@export var level: int = 0
## 단추 아래 한 줄 풀이 (한국어).
@export var summary: String = ""
## 열리는 조건 (사용자 2026-12-01): 그 전장(주인 영웅의 캠페인)의 만든 칸을 이 단계로 다 깨면 열린다. -1 = 처음부터 열림.
## 보통 -1, 어려움 0(보통 1~3칸), 지옥 1(어려움 1~3칸). 원정 여는 규칙은 따로 (CampaignProgress).
@export var opens_after_level: int = -1
## 잠겼을 때 단추에 쓰는 한 줄 (한국어).
@export var unlock_hint: String = ""
## 수치 손잡이 (DifficultyStatsData, 전장별 줄 + 기본 줄). 지옥만 — 보통·어려움은 빈 칸 (test_difficulty_stats).
@export var stats: Array[DifficultyStatsData] = []
