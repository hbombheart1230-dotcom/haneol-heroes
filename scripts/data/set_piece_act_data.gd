class_name SetPieceActData
extends Resource
## 판이 움직이는 역사 장면 (12-16 "그림 휙 지나가는건 안된다"): 조짐 → 첫 타 → 큰 타 → 뒤끝, 박자마다 적이 하나씩 반응한다.
## AllyShowData.act에 달린다 (kind CROW·HOST). 시간 u는 AllyShow와 같다 — 0 = 친 순간(큰 타, 피해는 BattleEvent가).
## 반응 세기는 모두 SetPieceTrigger.share 몫(우두머리 0, 적장 절반)을 곱해 건다.

## 주 그림 (삼족오 / 깃발 줄), 조각 그림 (깃털 / 화살), 빛 (해 — 흰 먹 번짐), 고리 (빛 고리·돌풍), 자국 (바닥 먹), 등성이 (언덕 붓 획).
@export var main_tex: Texture2D
@export var piece_tex: Texture2D
@export var glow_tex: Texture2D
@export var ring_tex: Texture2D
@export var mark_tex: Texture2D
@export var ridge_tex: Texture2D
## 주 그림 크기 (삼족오: 날개 너비 × 높이 / 깃발 줄: 화면 폭 배수 × 높이px).
@export var main_size: Vector2 = Vector2(760, 380)
@export var ink_color: Color = Color(0.05, 0.05, 0.07, 0.95)
@export var pale_color: Color = Color(0.97, 0.96, 0.9, 0.85)
@export var shadow_color: Color = Color(0.02, 0.02, 0.04, 0.42)

@export_group("박자")
## 첫 타가 시작하는 u (음수: 예고 중), 첫 타 길이(초).
@export var first_u: float = -0.75
@export var first_time: float = 0.6
## 뒤끝 길이(초): 자국·꽂힌 화살이 남아 있다 바랜다.
@export var after_time: float = 3.0

@export_group("반응")
## 조짐: 적이 멈칫 (초).
@export var omen_freeze: float = 1.0
## 정예·적장의 멈칫 (초, 몫을 곱하기 전): 졸병만 길게 멈추는 장면에서 따로 둔다 (-1 = 졸병과 같음).
@export var omen_commander: float = -1.0
## 첫 타에 넘어뜨리나 (졸개만 — 적장은 밀기만), 첫 타 밀림.
@export var first_knock: bool = true
@export var first_push: float = 160.0
## 큰 타 돌풍/흩어짐: 밀림 세기, 퍼지는 끝 거리(px), 퍼지는 시간(초).
@export var gust_push: float = 260.0
@export var gust_reach: float = 560.0
@export var gust_time: float = 0.45

@export_group("쓸기 (다른 장면의 공통 박자)")
## 첫 타 바람이 판을 쓰는 쪽 (그림이 들어오는 쪽에서: (1, 0) = 왼쪽→오른쪽, (0, 1) = 위→아래), 바람 붓 그림.
@export var sweep_dir: Vector2 = Vector2(0, 1)
@export var sweep_tex: Texture2D

@export_group("조각")
## 깃털·화살 수, 크기(px).
@export var piece_count: int = 18
@export var piece_size: Vector2 = Vector2(90, 62)
## 바닥 자국 크기 (px).
@export var mark_size: Vector2 = Vector2(70, 150)
@export var mark_color: Color = Color(0.03, 0.03, 0.05, 0.55)
