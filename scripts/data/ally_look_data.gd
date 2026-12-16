class_name AllyLookData
extends Resource
## 아군 지원 모습 시험 (12-16, 통합 아님 — 사용자 고르기 전): 정지 그림을 밀던 모습에 네 가지를 얹는다.
## 가: 붓으로 칠해지며 나타나고 마른 붓처럼 갉아지며 사라짐 (shaders/ally_reveal.gdshader, 몸 칸만).
## 나: 실제 지나간 길을 따라가는 자취 (배 물결·말 먼지·불꼬리, 길은 시간의 함수라 상태 없이 거슬러 그린다).
## 다: 움직임 — 노 젓기·말 다리를 몸 칸의 아래 띠만 기울여 흔든다 (띠 기울기, 리그 없이), 말은 앞뒤로 흔들리는 걸음.
## 라: GPUParticles2D 물보라·흙먼지·연기 + 0.15초 이하 붓 고리 충격.
## 판정·피해·박자와 무관 — 그리는 것만. on = false면 예전 모습 그대로.

@export var on: bool = false

@export_group("가 붓 칠함·마름")
## 칠하기 시작을 늦춤(초) — 화면 밖에서 들어오는 배가 보일 때 칠해지게.
@export var reveal_delay: float = 0.0
## 몸이 칠해지는 시간(초): 나타나기 시작(+ 늦춤)부터.
@export var reveal_time: float = 0.35
## 칠하는 방향 (몸 칸 UV): (0,1) = 위에서 아래로, (1,0) = 왼쪽에서 오른쪽으로.
@export var reveal_axis: Vector2 = Vector2(0.0, 1.0)
## 사라질 때 마름이 차는 시간(초) — 사라짐 끝에서 거슬러.
@export var dry_time: float = 0.45
## 앞머리 젖은 먹 진하기, 앞머리 폭(UV), 잡음 흔들림.
@export var wet_ink: float = 0.55
@export var soft: float = 0.1
@export var jitter: float = 0.22

@export_group("나 자취")
## 자취 길이(초, 이만큼 거슬러 지나간 길), 자취 마디 수, 머리·꼬리 굵기(px).
@export var trail_time: float = 0.45
@export var trail_steps: int = 10
@export var trail_width: Vector2 = Vector2(30, 6)
@export var trail_color: Color = Color(0.92, 0.96, 1.0, 0.6)
## 자취 뒤쪽 색 (불꼬리: 앞 불빛 → 뒤 먹 연기). 알파 0이면 trail_color 하나.
@export var trail_end: Color = Color(0, 0, 0, 0)
## 연기 말림: 지난 지 오래된 마디일수록 옆으로 흔들리는 폭(px) — 곧은 줄이 아니라 흩어지는 연기 (0이면 곧게).
@export var curl: float = 0.0
## 자취를 몸 가운데에서 비킨 자리 (몸 크기 비: 배는 물에 닿는 뱃전, 말은 발굽 높이).
@export var trail_anchor: Vector2 = Vector2(0.0, 0.3)

@export_group("다 띠 흔들기·걸음")
## 몸 칸에서 흔들 아래 띠 (칸 높이 비, 시작 → 끝). 끝 = 1이면 칸 바닥까지.
@export var band: Vector2 = Vector2(0.7, 1.0)
## 띠 기울기 최대 (띠 높이에 대한 옆 밀림 비), 초당 번 수.
@export var band_shear: float = 0.35
@export var band_hz: float = 2.6
## 걸음 흔들림: 앞뒤 기울기(도), 위아래(px) — 말 달리기의 흔들 목마 움직임. 0이면 없음.
@export var rock_deg: float = 0.0
@export var rock_bob: float = 0.0

@export_group("라 입자·충격")
## 입자 그림 (붓 칸 한 장), 한 번에 뿜는 수, 수명(초), 퍼지는 빠르기(px/초), 크기(px), 색.
@export var part_tex: Texture2D
@export var part_amount: int = 16
@export var part_life: float = 0.7
@export var part_speed: Vector2 = Vector2(60, 220)
@export var part_size: Vector2 = Vector2(18, 46)
@export var part_color: Color = Color(0.85, 0.88, 0.94, 0.7)
## 위로(-) / 아래로(+) 끌림 (연기는 오르고 물보라는 떨어진다).
@export var part_gravity: float = 120.0
@export var part_spread: float = 70.0
## 충격 고리 그림, 수명(초, 0.15 이하), 크기 (px, 처음 → 끝), 색. 수명 0이면 없음.
@export var ring_tex: Texture2D
@export var ring_life: float = 0.14
@export var ring_size: Vector2 = Vector2(60, 190)
@export var ring_color: Color = Color(0.9, 0.94, 1.0, 0.45)
