class_name DashCopyData
extends Resource
## 내닫기 따라 하기 (EnemyData.dash_copy, EnemyDashCopy — 노량 검은 닌자, 적 다양화 2묶음 12-08): 가까운 영웅이 내닫으면
## delay초 뒤 같은 방향으로 같은 거리를 내닫아 들러붙는다 (먹빛 잔상). 대응: 내닫은 뒤 바로 돌아 치기. 보통부터 (개성 장치).

## 영웅이 이 거리(px) 안에서 내닫을 때만 따라 한다.
@export var range_px: float = 420.0
## 따라 내닫기까지 늦춤(초).
@export var delay: float = 0.3
## 따라 내닫는 시간(초)·거리 배율 (영웅 내닫기 거리 ×).
@export var duration: float = 0.16
@export var distance_mult: float = 1.0
## 한 번 따라 한 뒤 다시 따라 하기까지(초).
@export var cooldown: float = 2.0
## 잔상 먹 꼬리: 굵기(px)·색·남는 시간(초).
@export var streak_width: float = 26.0
@export var streak_color: Color = Color(0.05, 0.04, 0.07, 0.55)
@export var streak_life: float = 0.35
## 따라 내닫는 순간 떠난 자리 먹 터짐 (12-09 보이게, 비면 없음).
@export var burst_vfx: SkillVfxData
