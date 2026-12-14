class_name EvadeRimData
extends Resource
## 영웅 몸 둘레 테두리 (EvadeRim)의 금빛 색·굵기 (피하는 내닫기 금테 등), 기술 무적 동안 몸 색. 네 영웅 공통.
## 회피 성공 무적 금테(옅어짐·깜빡임)는 12-14에 뺐다 (회피 무적 0).

const PATH := "res://data/feel/evade_rim.tres"

@export var color: Color = Color(1.0, 0.82, 0.35, 0.9)
## 무적 동안 몸 전체 색 (예전 진한 금빛 Color(1, 0.9, 0.55)이 테두리를 덮어 옅게).
@export var body_tint: Color = Color(1.0, 0.96, 0.86)
## 테두리 두께(px, 화면): 실루엣을 둘레 8방향으로 이만큼 밀어 그린다.
@export var width_px: float = 3.0
