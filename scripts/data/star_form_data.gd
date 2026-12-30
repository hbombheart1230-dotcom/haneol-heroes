class_name StarFormData
extends Resource
## 성좌진 변형 둘의 수치 (32): 터지는 별(StarPopFx) · 모이는 별빛(StarGatherFx). 피해 비율은 ConstellationSkill (패가 켠다).

const PATH := "res://data/vfx/star_forms.tres"

## 마지막 별이 박힌 뒤 시작까지 (초): 큰 별이 떨어진 다음이라야 따로 보인다.
@export var wait: float = 0.8
## 별 줄에 맞은 한 타를 졸병이 받는 몫, 넓게 장 수마다 (줄 폭 197 → 110: 닿는 적이 준 만큼, 31의 같은 장 수). 별 터짐·큰 별은 그대로.
@export var line_by_wide: PackedFloat32Array = PackedFloat32Array([1.0, 1.1, 1.2, 1.25, 1.3])
## 남는 별자리(갈라진 땅)의 맞는 폭, 넓게 장 수마다: 별 줄은 가늘어도 마지막 땅 갈라짐은 31 크기 그대로 (사용자 12-26 "땅 갈라짐 좋은데"). 그림도 맞는 곳도 이 폭.
@export var seam_by_wide: PackedFloat32Array = PackedFloat32Array([62.0, 83.0, 111.0, 148.0, 197.0])
## 거듭 긋는 완성의 별 줄이 그 위에 더 주는 몫 (31의 떼 피해만큼).
@export var line_crowd: float = 1.2
## 대장과 중장이 성좌진의 모든 타(별 줄·별·큰 별·남는 별자리·변형)에서 받는 몫, 넓게 장 수마다. 넓게 패의 글에 적혀 있다 (39: 세종은 떼에 세고 대장에게 약했다).
@export var boss_by_wide: PackedFloat32Array = PackedFloat32Array([1.0, 1.15, 1.3, 1.5, 1.7])
@export_group("터지는 별 (쓸어버리기)")
## 빛점이 튀어 나가 선까지 다 이어지는 시간, 그 가운데 선이 이어지는 몫, 터진 뒤 먹 선이 끊기기 시작하는 때 (짝패의 글자도 이때 시작), 번쩍부터 다 사라지기까지 (초).
@export var pop_swell: float = 0.32
@export var pop_link: float = 0.15
@export var pop_flash: float = 0.07
@export var pop_glow: float = 0.42
## 빛점이 찾는 적: 별마다 이 반경 안. 점끼리 가장 가까운 거리, 점의 가장 많은 수, 적이 적을 때 별로 채우는 수.
@export var pop_radius: float = 170.0
@export var pop_apart: float = 85.0
@export var pop_dots: int = 11
@export var pop_least: int = 5
## 빛점 지름 (작은 것, 큰 것), 발에서 뜬 높이, 먹 선 굵기, 터지는 별의 빛살 굵기 (px).
@export var pop_dot: Vector2 = Vector2(14, 20)
@export var pop_lift: float = 30.0
@export var pop_ink_px: float = 9.0
@export var pop_flash_px: float = 34.0
## 별을 잇는 획이 옆으로 휘는 몫과 그 끝 (px: 맞는 폭 pop_line 안), 점 너머로 뻗는 몫 (선 길이의).
@export var pop_bow: float = 0.15
@export var pop_bow_max: float = 32.0
@export var pop_over: float = 0.04
## 점마다 터지는 붓 별: 빛살의 길이 (px, 가로·세로; 맞는 폭 pop_line + 졸병 몸 안), 잇는 획의 굵기 몫.
@export var pop_star: Vector2 = Vector2(54, 68)
@export var pop_thin: float = 0.5
## 선에서 이만큼(px, 몸 반지름은 따로) 안의 적이 맞는다. 졸병이 튕겨 나가는 거리 (px), 흔들림.
@export var pop_line: float = 48.0
@export var pop_push: float = 90.0
@export var pop_shake: float = 0.5
## 대장·중장은 이 몫만 (떼를 쓰는 기술: 대장에게는 완성보다 약하게).
@export var pop_boss: float = 0.17
@export_group("모이는 별빛 (몰아치기)")
## 별이 제자리에서 적에게 가는 시간, 뒤 별이 늦는 몫, 터진 뒤 다 사라지기까지 (초).
@export var gather_flow: float = 0.38
@export var gather_late: float = 0.12
@export var gather_glow: float = 0.4
## 별빛 지름 (px), 가는 길이 옆으로 휘는 몫 (모두 한쪽으로: 감기며 빨려 든다).
@export var gather_dot: float = 18.0
@export var gather_bow: float = 0.26
## 별이 끄는 붓 꼬리의 반 굵기 (px), 꼬리가 따라오는 몫 (길의).
@export var gather_brush: float = 22.0
@export var gather_trail: float = 0.5
## 터지는 큰 별의 붓 빛살: 긴 넷과 짧은 넷의 길이 (gather_star의 몫), 긴 빛살의 반 굵기 (px), 짧은 것의 굵기 몫.
@export var gather_ray: Vector2 = Vector2(1.0, 0.48)
@export var gather_ray_px: float = 23.0
@export var gather_ray_thin: float = 0.7
## 큰 별의 가로·세로 몫: 위아래가 더 길어야 꽃이 아니라 별로 읽힌다.
@export var gather_ray_tall: Vector2 = Vector2(0.95, 1.3)
## 닿기 이만큼 전에 자리를 정함 (초), 그 자리에서 맞는 반경 (px, 몸 반지름은 따로).
@export var gather_lock: float = 0.1
@export var gather_hit: float = 65.0
## 터지는 큰 별의 빛살이 닿는 끝 (px, gather_ray_tall을 곱하기 전), 한순간의 빛이 꺼지는 시간 (초), 흔들림.
@export var gather_star: float = 170.0
@export var gather_flash: float = 0.18
@export var gather_shake: float = 0.55
## 센 적을 찾는 반경 (별마다, px).
@export var gather_reach: float = 200.0

static var _d: StarFormData


static func get_default() -> StarFormData:
	if _d == null:
		_d = load(PATH) as StarFormData
	return _d
