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
## 열리는 조건 (사용자 2026-12-07): 그 전장 칸을 이 단계로 이기면 그 칸에서 열린다 (DifficultyUnlock). -1 = 처음부터 열림.
## 보통 -1, 어려움 0(보통 1~3칸), 지옥 1(어려움 1~3칸). 원정 여는 규칙은 따로 (CampaignProgress).
@export var opens_after_level: int = -1
## 잠겼을 때 단추에 쓰는 한 줄 (한국어).
@export var unlock_hint: String = ""
## 조건을 아직 못 채운 채 구매 창을 열 때 둘째 줄 (사기 전에 보인다, 12-22).
@export var buy_condition: String = ""
## 한눈에 보이는 난이도 (사용자 12-08 "배경색이랑 이런 거 바꿔서 어려움인지 지옥인지 보이게"): DifficultyLook이 그린다.
## 전장 고르기 바탕 색 (보통 = 지금 그대로).
@export var screen_tint: Color = Color(0.05, 0.04, 0.04, 0.97)
## 바탕 위 붓 번짐 색 (a = 0이면 없음). 붉은 먹은 적 예고 전용이라 지옥은 숯불 주황.
@export var wash_color: Color = Color(0, 0, 0, 0)
## 번짐 가운데 (화면 크기 비율: (0.5, -0.1) = 위 가운데 바깥) · 반지름 (화면 높이 비율).
@export var wash_at: Vector2 = Vector2(0.5, -0.1)
@export var wash_radius: float = 0.7
## 인장·도장 먹 (난이도 단추 테·판 중 작은 인장·깬 패의 이김 도장·한 단 위 인장). 보통 이김 도장은 예전 인주 그대로.
@export var seal_ink: Color = Color(0.78, 0.62, 0.3)
