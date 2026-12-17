class_name StrokeRevealData
extends Resource
## 붓 획 그어짐 수치 (StrokeReveal, 12-16 사용자 고름 '가'): 기술 그림이 한 번에 커지며 나타나는 대신 붓으로 그어지고, 끝에 마르며 갉아진다.
## heroes에 든 영웅의 기술 그림만 (영웅이 늘면 이름만 더한다).

## 그어짐을 쓰는 영웅 id.
@export var heroes: PackedStringArray = PackedStringArray(["yi_sun_sin", "gwanggaeto"])
## 획이 끝까지 칠해지는 시간(초).
@export var draw_on: float = 0.08
## 화가 차례 (사임당 12-16): 영웅 id → {"draw_on": 그림 조각 칠하는 시간(초, 없으면 draw_on), "rank": 차례 세기 0~0.9
## (한지 → 먹 선 → 색: 매화는 가지 먼저 꽃 나중), "scroll_on": 두루마리 그림을 칠하는 시간(초, 0 = 예전 펼침만),
## "pieces_on": 부채꼴 조각 그림(매화·풀벌레 고리)을 칠하는 시간(초, 0 = 예전 그대로),
## "critter_rank": 풀벌레 그려지기 차례 세기 (0 = 예전 위에서 아래로 자르기)}. 없는 영웅은 예전 그대로 (모두 함께).
@export var paint: Dictionary = {}
## 수명 끝 몇 몫 동안 마르며 갉아지는지 (그 전은 그대로 머묾).
@export var erode_share: float = 0.45
## 마름 세기 (셰이더 erode_gain): 그림이 대부분 불투명이라 1보다 커야 갉아짐이 보인다.
@export var erode_gain: float = 2.0
@export_group("셰이더")
@export var soft: float = 0.12
@export var jitter: float = 0.18
@export var front_ink: float = 0.45
## 젖은 앞머리·마른 가장자리 먹빛 (짙은 먹, 빨강·금빛 없음).
@export var ink: Color = Color(0.06, 0.08, 0.11, 1.0)
@export var noise_uv: float = 2.3
## 용 몸 띠: 꼬리가 먼저 마르는 몫.
@export var dragon_tail_dry: float = 0.5
@export_group("그림 조각 (VfxDecals)")
## 둥근 그림 조각: 가운데에서 바깥으로 그어지는 앞머리 부드러움·흔들림 (그림 반지름 몫), 젖은 앞머리 먹 몫.
@export var decal_soft: float = 0.22
@export var decal_jitter: float = 0.35
@export var decal_front_ink: float = 0.35
## 칠하는 동안 색 계산에 쓰는 수명 (1이면 띠 그림의 '나오는 번쩍'이 칠하는 내내 하얗게 — 광개토 낙뢰가 희게 떴다, Codex 12-16).
@export var decal_life: float = 0.85
