class_name EnemyClarity
extends Resource
## 어두운 바닥 전장에서 적을 또렷하게 (StageTheme.enemy_clarity). 적 자료는 그대로 두고, 그 전장에서만
## 망령 효과를 약하게·몸 색을 맑게 한다. 겉모습만: 판정·수치는 그대로. 비우면 아무것도 안 바뀐다.
## 셰이더에 넘기는 값만 달라져 그리기 호출·텍스처 읽기는 그대로다.

## 망령 세기(EnemyData.ghost_color 알파) 배율: 발쪽 사라짐·테두리 물듦·일렁임이 함께 준다.
@export var ghost_scale: float = 1.0
## 테두리 바깥 옅은 번짐(rim_halo) 배율.
@export var halo_scale: float = 1.0
## 발밑 도깨비불 진하기 배율 (0이면 안 그린다).
@export var fire_scale: float = 1.0
## 아래 셋은 우두머리에는 안 입힌다.
## 몸 밝기에 더하는 값, 대비에 곱하는 값, 채도 (우두머리·중간 우두머리는 BossInk 값과 둘 중 큰 쪽).
@export var lift_add: float = 0.0
@export var contrast_mult: float = 1.0
@export var saturation: float = 1.0


## 망령 빛 색에 세기 배율을 입힌 것.
func ghost(color: Color) -> Color:
	return Color(color, color.a * ghost_scale)
