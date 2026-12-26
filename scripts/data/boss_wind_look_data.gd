class_name BossWindLookData
extends Resource
## 휘어 흐르는 바람·물살 그림 (BossWindView, 12-25 메인 "곧고 가는 획은 칼날 같다 → 휘어 빨려 드는 붓결, 모래·물보라·나뭇조각이 함께").
## 그림만 — 판정·끌림은 부른 쪽 (BossFarWind · PilsalMix).

## 획: 다발 수 · 한 다발의 붓털 수와 사이 (px) — 넓은 획 하나는 비치는 칼날 조각처럼 보여 (12-25) 가는 털 다발로 · 털 굵기 (px) · 길이 (길의 몫) · 진하기 · 빠르기 (길의 몫/초) · 색 둘 (번갈아).
@export var streams: int = 9
@export var hairs: int = 5
@export var hair_gap: float = 9.0
@export var width: float = 8.0
@export var length: float = 0.5
@export var alpha: float = 0.85
@export var speed: float = 0.9
@export var tint_a: Color = Color(0.93, 0.93, 0.88)
@export var tint_b: Color = Color(0.72, 0.84, 0.86)
## 스쳐 가는 바람(WindPassFx) 가운데 다발의 색. 알파 0 = tint_a 그대로.
@export var pass_mid: Color = Color(0, 0, 0, 0)
## 길 모양: 시작 쪽 반 너비 (px) · 끝에서 남는 몫 (0에 가까울수록 한 점으로 빨려 든다) · 휘는 폭 (px).
@export var spread: float = 210.0
@export var narrow: float = 0.14
@export var bend: float = 62.0
## 예고 동안의 진하기 · 빠르기 몫 (부는 동안 = 1).
@export var tell_alpha: float = 0.6
@export var tell_speed: float = 0.5
@export_group("함께 끌려가는 것")
## 모래 (왼쪽이 머리인 그림) · 물보라 · 나뭇조각 (chips 그림의 네모 칸들).
@export var dust: Texture2D
@export var dusts: int = 5
@export var dust_size: Vector2 = Vector2(330, 66)
@export var spray: Texture2D
@export var sprays: int = 4
@export var spray_size: Vector2 = Vector2(230, 48)
@export var chips: Texture2D
@export var chip_rects: Array[Rect2] = []
@export var chip_count: int = 6
@export var chip_size: float = 46.0
