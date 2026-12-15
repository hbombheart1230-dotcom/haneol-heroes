class_name EnemyLookUnifyData
extends Resource
## 적 보기값 한 벌 (12-15 시제품, 2·3장 적 품질 '들쑥날쑥'): 3D 빛·수묵과 붓 테·먹 테두리를 모든 적에 같은 값으로.
## 색(텍스처·군대 색·테두리 색)은 그대로, 조명과 선만. 폭은 세계 px라 적 크기(그림 배율)와 상관없이 화면에서 같은 굵기.
## EnemyLookUnify가 쓴다. 값이 음수면 그 항목은 그대로 둔다.

## 이름 (판·기록용).
@export var label: String = ""
## 3D 빛 (Live3DHeroData.light의 key·ambient를 덮어씀).
@export var light_key: float = 1.5
@export var light_ambient: float = 0.9
## 3D 수묵 (enemy_live.gdshader: wash_amount·inner_line·grain 등, Live3DHeroData.ink에 덮어씀).
@export var ink: Dictionary = {}
## 3D 몸 먹선 굵기 (세계 px → line_px).
@export var line_world: float = 1.8
## 붓 테 (망령 빛 테두리) 거리와 번짐 진하기 — 구운 그림·3D 같음 (세계 px → rim_width).
@export var rim_world: float = 6.0
@export var halo_alpha: float = 0.5
## 먹 테두리 (세계 px → ink_outline_px): 졸병·정예·중장·대장. 대장 음수 = 그대로 (거대 대장 굵은 먹 테두리는 정체성).
@export var outline_world: PackedFloat32Array = PackedFloat32Array([1.8, 2.4, 2.8, -1.0])
@export var outline_alpha: float = 0.85
## 3D 몸 밝힘·대비 (구운 그림은 전장 또렷하게 값을 그대로 둔다). 음수 = 그대로.
@export var live_body_lift: float = 0.02
@export var live_body_contrast: float = 1.12
