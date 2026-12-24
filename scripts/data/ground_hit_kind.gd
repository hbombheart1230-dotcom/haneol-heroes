class_name GroundHitKind
extends Resource
## 바닥 한 가지가 '맞았을 때' 튀는 것 (GroundHitFx): 조각 (중력·두 번 튐) + 낮게 퍼지는 먼지 + 한 번 번쩍하는 금·들썩임·물기둥.
## 색은 전장 물들임 (StageLook.object_light·object_shade) 을 곱해 쓴다. 바닥에 자국은 남기지 않는다.

## 중갑 졸병의 무거운 내려찍기가 이 바닥을 때린 순간 (30, BossHitFx: 눌림·금·먼지·튐). 비면 조각만.
@export var heavy: BossHitData
## 켜면 무거운 것(중갑 내려찍기, 포격·화차·낙석 같은 장치)은 위 heavy만 그린다 — 아래 조각이 바닥색에 묻히는 흙.
@export var heavy_only: bool = false
@export_group("조각")
## 조각 그림 (비면 조각 없음), 수 (작게 ~ 크게), 크기(px, 긴 쪽 최소~최대), 가로세로 비 (1 = 둥근 알갱이, 0.2 = 길쭉한 널 조각).
@export var piece_art: Texture2D
@export var pieces: Vector2i = Vector2i(6, 10)
@export var piece_size: Vector2 = Vector2(9, 18)
@export_range(0.1, 1.0) var piece_ratio: float = 0.3
## 빛 받은 색 → 그늘 색 (조각마다 그 사이 어딘가).
@export var piece_light: Color = Color(0.8, 0.62, 0.4)
@export var piece_shade: Color = Color(0.3, 0.2, 0.12)
## 옆으로 나가는 빠르기(px/초, 맞은 자리 반지름 몫이 아니라 값), 위로 뜨는 빠르기, 중력, 튈 때 남는 힘, 도는 빠르기(rad/초).
@export var out_speed: Vector2 = Vector2(90, 260)
@export var up_speed: Vector2 = Vector2(300, 440)
@export var gravity: float = 4200.0
@export_range(0.0, 0.9) var bounce: float = 0.38
@export var spin: float = 16.0

@export_group("먼지 (낮게 퍼짐)")
@export var dust_art: Texture2D
@export var dust: Vector2i = Vector2i(0, 0)
## 조각 아랫면 색 (알파 0 = 없음): 같은 조각을 조금 아래에 이 색으로 한 번 더 — 윗면 밝고 아랫면 짙은 덩이 (흙).
@export var piece_under: Color = Color(0, 0, 0, 0)
## 조각이 화면 아래쪽 (바닥 쪽) 으로만 튄다 — 맞은 이의 몸 위로 안 올라가게 (종이 먹 방울).
@export var down_only: bool = false
@export var dust_size: Vector2 = Vector2(26, 44)
@export var dust_speed: float = 170.0
@export var dust_color: Color = Color(0.78, 0.7, 0.58, 0.5)

@export_group("한 번 (금·들썩임·물기둥)")
## 맞은 자리에 한 번 뜨는 획 (얼음 금, 널 들썩, 물기둥). 비면 없음. size = 길이·굵기 (반지름 1에 대한 몫), time = 떠 있는 시간.
@export var once_art: Texture2D
@export var once_size: Vector2 = Vector2(1.2, 0.12)
@export var once_time: float = 0.1
@export var once_color: Color = Color(1, 1, 1, 0.9)
## 세워서 (물기둥) / 눕혀서 (금·널). 세우면 위로 솟았다 꺼진다.
@export var once_upright: bool = false
## 들썩 (px): 눕힌 획이 이만큼 위로 떴다 돌아온다 (널).
@export var once_lift: float = 0.0
