class_name FlagArtData
extends Resource
## 세운 깃발 붓 그림 (EnemyAuraData.flag_art, FlagArt가 그린다): 우두머리가 들던 깃발과 같은 빛·문장으로 (와키 군기 12-15 F1).
## 비면(null) 예전 한지빛 노보리 그대로.

## 그림 크기 배율 (몸 반지름 × 2.6 × 이 값이 한 칸): 깃폭이 영웅 머리 위로 올라와 겹쳐도 읽히게.
@export var scale: float = 1.6
## 깃폭 빛 (빨강은 예고 전용이라 쓰지 않는다).
@export var cloth: Color = Color(0.34, 0.2, 0.5, 1.0)
## 깃폭 테두리 먹 (영웅·바닥 위에서 깃폭 모양이 끊기지 않게).
@export var edge: Color = Color(0.06, 0.04, 0.08, 0.9)
## 테두리 굵기 (한 칸 대비).
@export var edge_k: float = 0.09
## 문장 빛 (한지빛 붓 문장: 초승달 획 + 먹 방울).
@export var crest: Color = Color(0.93, 0.89, 0.8, 0.95)
## 문장 크기 (한 칸 대비).
@export var crest_k: float = 0.75
