class_name HeroSelectAura
extends Resource
## 영웅 고르기 카드 둘레 기운 (HeroSelect, HeroData.select_aura): 영웅마다 다른 모양. 붉은 인주는 적 위험 전용이라 영웅 색만 쓴다.

enum Kind { WAVE, LIGHTNING, GLYPH, PETAL }

@export var kind: Kind = Kind.WAVE
@export var color: Color = Color(0.5, 0.7, 0.95)
## 보조 색 (번개 속심·먹 점 등).
@export var color2: Color = Color(1, 1, 1)
## 한 번에 보이는 조각 수와 움직임 빠르기 배율.
@export var count: int = 6
@export var speed: float = 1.0
