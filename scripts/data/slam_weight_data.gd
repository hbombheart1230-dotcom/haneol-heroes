class_name SlamWeightData
extends Resource
## 떨어지는 쇳덩이 추 (SlamWeight, 사용자 시험판 12 "보스 무게추 좀 멋있게 바꿔 주고, 너무 짧게 팍 나와" — 붉은 원 위에
## 낙관 도장이 '애매하게 떨어지는' 것처럼 보이던 내려찍기): 예고 동안 그림자가 커지고 짙어지며, 예고 뒤쪽에서 사슬 달린 추가
## 하늘에서 내려와 치는 순간 바닥에 닿는다 → 쿵(땅 갈라짐·돌먼지·흔들림). 예고 시간·위력·보이기 규칙(난이도별 바닥 보이기)은 그대로 —
## 바닥 예고가 안 보이는 동안(지옥 몸 예고만, 어려움 마지막 앞)은 그림자·추도 안 보인다. 모두 붓 그림 (기본 도형 금지).

## 무엇이 떨어지나 (사용자 2026-12-04 개구리 '빨간 낙인' — "떨어지는 것 보여 주기", 낙관은 이 데이터가 있으면 꺼진다):
## IRON 사슬 쇳덩이 추 · SHADOW 그림자만 (몸이 덮치는 기술, 그림자 진하기 0이면 낙관만 끔) · DROP 적 입·손에서 날아오는 붓 방울(침·단지)
## · POLE 꽂히는 깃대.
enum Falls { IRON, SHADOW, DROP, POLE }
@export var falls: Falls = Falls.IRON
## DROP: 방울 색·크기(원 반지름 × 배)·날아오는 호 높이(px). POLE: 깃대 색은 drop_color, 길이 = 원 반지름 × pole_length.
@export var drop_color: Color = Color(0.36, 0.52, 0.22, 0.95)
@export var drop_size: float = 0.32
@export var drop_arc: float = 220.0
@export var pole_length: float = 1.6
@export_group("떨어짐")
## 추가 나타나는 예고 진행 비율 (0~1, 그 뒤 끝까지 점점 빠르게 떨어져 치는 순간 닿는다).
@export_range(0.0, 0.95) var appear_at: float = 0.45
## 나타날 때 높이(px, 화면 위쪽).
@export var height: float = 560.0
## 추 크기 = 예고 원 반지름 × 이 배율.
@export var size_scale: float = 1.0
## 사슬 길이(px, 추 위로) · 고리 수 · 고리 굵기(px).
@export var chain_length: float = 300.0
@export var chain_links: int = 4
@export var link_width: float = 9.0
@export_group("그림자")
## 그림자 반지름 (원 반지름 × 처음 → 닿을 때)과 진하기 (처음 → 닿을 때).
@export var shadow_scale: Vector2 = Vector2(0.25, 0.85)
@export var shadow_alpha: Vector2 = Vector2(0.12, 0.6)
## 갈라짐·먼지의 바닥 눌림 (땅에 누운 그림).
@export var shadow_squash: float = 0.45
## 그림자만의 세로 눌림 (1 = 둥글게). 예고 원·판정이 둥글어(telegraph_style.circle_squash 1) 그림자도 같은 꼴로 (12-22). 기본은 예전 0.45.
@export_range(0.2, 1.0) var shadow_flat: float = 0.45
@export_group("색")
## 쇳덩이 (먹빛 쇠), 띠·밑동 어둠, 비친 빛, 사슬. 붉은색은 예고 전용이라 쓰지 않는다.
@export var iron: Color = Color(0.44, 0.44, 0.47)
@export var iron_dark: Color = Color(0.1, 0.1, 0.12)
@export var iron_light: Color = Color(0.85, 0.83, 0.78, 0.75)
@export var chain: Color = Color(0.5, 0.5, 0.55)
## 몸·사슬 둘레 밝은 종이 테 (어두운 바닥에서도 쇳덩이 윤곽이 읽히게, 알파 0이면 없음)와 테 두께(px).
@export var halo: Color = Color(0.95, 0.92, 0.84, 0.7)
@export var halo_px: float = 5.0
## 몸 윤곽 붓 획 굵기 (추 크기 × 배).
@export var outline: float = 0.24
@export_group("쿵")
## 닿은 뒤 남는 시간·사라지는 시간(초), 닿는 순간 눌림(세로 배율)과 그 시간.
@export var hold: float = 0.25
@export var fade: float = 0.25
@export var squash: float = 0.8
@export var squash_time: float = 0.09
## 땅 갈라짐 획 수·길이(원 반지름 × 배)·굵기(px)·진하기, 갈라짐이 다 뻗는 시간.
@export var cracks: int = 6
@export var crack_length: float = 1.05
@export var crack_width: float = 12.0
@export var crack_alpha: float = 0.8
@export var crack_grow: float = 0.08
## 갈라짐 밑 밝은 테 (px, 갈라짐보다 넓게)와 쿵 먼지 붓 튐 진하기 (halo 색, 0이면 없음).
@export var crack_halo_px: float = 8.0
@export var dust_alpha: float = 0.8
## 땅 눌림 (12-22, 추 없이도 무게가 느껴지게): 닿는 순간 그림자가 press_scale배로 확 퍼지며 press_alpha까지 짙어졌다가 이 시간(초) 안에 제 크기로.
## 눌린 동안 같은 그림자를 한 번 더 겹쳐 짙게. 새 고리·새 그림 없음. 0 = 없음.
@export var press_time: float = 0.0
@export_range(0.5, 2.0) var press_scale: float = 1.17  # 0.85 × 1.17 ≈ 예고 원 끝 (판정 밖으로 안 나감)
@export var press_alpha: float = 0.95
## 돌먼지 (SkillVfxData, 비면 없음)와 화면 흔들림 (Feedback.add_trauma).
@export var dust: SkillVfxData
@export var trauma: float = 0.32
## 추를 그리는 층 (생성기 안 z, 적·영웅 위).
@export var top_z: int = 40
