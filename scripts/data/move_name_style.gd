class_name MoveNameStyle
extends Resource
## 대장 기술 이름 붓글씨 (BossMoveName) 수치. 한지빛 글씨 + 먹 테두리 — 외침과 같음 (빨강·금색 없음; 12-14 메인: 먹 글씨는 청록·보라 바닥에서 안 읽혀 바꿈).

## 떠 있는 시간(초).
@export var time: float = 0.8
## 판마다 이름 하나당 처음 이만큼은 크게, 그다음부터 작게.
@export var big_count: int = 2
## 글씨 크기 (px): 필살 큼, 간판 큼, 작게.
@export var pilsal_size: int = 72
@export var signature_size: int = 48
@export var small_size: int = 32
## 자리 = 대장 몸 가운데 + (몸 반지름 × 크기 배율) × 이 값. 머리 위는 우두머리 이름패(붉은 인장 글)와 겹쳐
## 옆으로 비킨다 (와키자카 12-13 캡처). x는 오른쪽, y는 위(-).
@export var offset_k: Vector2 = Vector2(1.9, -1.3)
## 간판 기술 이름 자리: 대장 머리 위 작게 (군기 꽂기 때 위쪽 큰 '깃발을 꺾어라' 알림과 겹치지 않게, boss-big-beat 12-13).
@export var signature_offset_k: Vector2 = Vector2(0.0, -2.9)
## 윗줄 HUD(체력 막대·경지 구슬·시간) 아래 끝 = 화면 높이 × 이 값. 이름 글은 이보다 아래에 (12-14, 330x587 캡처에서 HUD 끝 ≈ 0.19).
@export var top_frac: float = 0.2
## 글씨 색 (한지빛, UiStyle.PAPER와 같음). 테두리는 ImpactFeelData.number_outline_color(먹).
@export var color: Color = Color(0.95, 0.91, 0.82)
