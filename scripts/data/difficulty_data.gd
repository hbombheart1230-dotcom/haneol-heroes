class_name DifficultyData
extends Resource
## 난이도 한 단계 (보통·어려움·지옥). 수치를 올리는 칸은 두지 않는다 — 어려워지는 것은 적이 영리해지는 것
## (우두머리 기술 뽑기 BossDraw의 draws_by_level, 중간 우두머리 특성 등이 level을 읽는다). 여기서는 이름·단계·풀이만.

@export var id: StringName = &"normal"
## 화면에 나오는 이름 (한국어).
@export var title: String = "보통"
## 0 보통, 1 어려움, 2 지옥. 다른 데이터(draws_by_level 같은 배열)의 순번.
@export var level: int = 0
## 단추 아래 한 줄 풀이 (한국어).
@export var summary: String = ""
