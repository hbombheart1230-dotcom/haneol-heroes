class_name AnswerMarkData
extends Resource
## 필살 답 공용 표식 수치 (12-18 메인: 와키 군기·소다 화약통·시마즈 북수, 앞으로 모든 대장 답이 함께 씀). 그림은 AnswerMark.
## 한지빛 = 칠 곳 (빨강은 적 예고, 금은 기꺾·무력화라 쓰지 않는다).

@export_group("고리 (답 대상 발밑)")
@export var ring: float = 58.0  ## 고리 반지름 (px)
@export var near_mult: float = 1.35  ## 영웅에게 가장 가까운 것은 이만큼 크게
@export var color: Color = Color(0.96, 0.92, 0.82, 0.95)  ## 한지빛
@export var shadow: Color = Color(0.0, 0.0, 0.02, 0.45)  ## 먹 그림자
@export var pulse_hz: float = 1.6

@export_group("몸 테 (Codex 12-18 ①: 표식이 아니라 대상 자체가 목표로 보이게)")
@export var rim_color: Color = Color(0.96, 0.92, 0.82, 1.0)
@export var rim_width: float = 4.0  ## 그림 셰이더 테 굵기 (셰이더가 있는 몸만, 없으면 고리만)

@export_group("화살")
@export var near_arrow: float = 84.0  ## 가장 가까운 것 위에서 가리키는 화살 크기
@export var near_lift: float = 120.0  ## 그 화살 높이 (대상 위)
@export var edge_arrow: float = 110.0  ## 화면 밖 대상 쪽 가장자리 화살 (52는 두 획이 가늘어 안 보였음)
@export var edge_inset: float = 56.0

@export_group("길 (Codex 12-18 ②: 영웅 → 가장 가까운 대상)")
@export var path_dot: float = 26.0  ## 먹 번짐 방울 크기
@export var path_step: float = 40.0  ## 방울 간격
@export var path_alpha: float = 0.42
@export var path_flow: float = 60.0  ## 대상 쪽으로 흐르는 빠르기 (px/초)

@export_group("대장 낮추기 (Codex 12-18 ③: 답 창 동안 대장이 표식과 다투지 않게)")
@export var boss_dim: float = 0.72  ## 대장 몸·효과 밝기 배 (1 = 그대로)

@export_group("층")
@export var top_z: int = 22  ## 화살 층 (맞음 섬광 20 위)
@export var ground_z: int = 0  ## 고리·길 층 = 적 몸과 같은 층, 적 부모의 맨 앞 자식이라 몸 밑·바닥 위 (-1은 바닥에 묻힘, 16은 몸을 덮음 — 12-18 영상)
