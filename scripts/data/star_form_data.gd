class_name StarFormData
extends Resource
## 성좌진 변형 둘의 수치 (32): 터지는 별(StarPopFx) · 모이는 별빛(StarGatherFx). 피해 비율은 ConstellationSkill (패가 켠다).

const PATH := "res://data/vfx/star_forms.tres"

## 마지막 별이 박힌 뒤 시작까지 (초): 큰 별이 떨어진 다음이라야 따로 보인다.
@export var wait: float = 0.8
@export_group("터지는 별 (쓸어버리기)")
## 별이 모두 부풀며 숨을 모으는 시간, 터진 별빛이 남는 시간 (초).
@export var pop_swell: float = 0.32
@export var pop_glow: float = 0.5
## 별 크기 (부풀기 전 → 다 부풀었을 때 → 터졌을 때, px), 납작한 몫 (바닥 원근).
@export var pop_px: Vector3 = Vector3(60, 140, 330)
## 크게 터지는 별끼리의 가장 가까운 거리 (몰린 별은 한 덩어리로 뭉치지 않게 하나만), 별마다 튀는 조각 수·날아가는 거리·굵기 (px).
@export var pop_apart: float = 100.0
@export var pop_shards: int = 7
@export var pop_fly: float = 210.0
@export var pop_shard_px: float = 30.0
@export var pop_flat: float = 0.7
## 별 하나가 맞는 반경, 졸병이 튕겨 나가는 거리 (px), 흔들림.
@export var pop_radius: float = 140.0
## 대장·중장은 이 몫만 (떼를 쓰는 기술: 대장에게는 완성보다 약하게).
@export var pop_boss: float = 0.35
@export var pop_push: float = 90.0
@export var pop_shake: float = 0.5
@export_group("모이는 별빛 (몰아치기)")
## 별빛이 별에서 적까지 흐르는 시간, 먼 별이 늦는 몫 (초), 다 모인 뒤 내리꽂는 빛이 남는 시간.
@export var gather_flow: float = 0.42
@export var gather_late: float = 0.18
@export var gather_glow: float = 0.55
## 별빛 줄 굵기 (px), 한 줄의 길이 (가는 길의 몫), 옆으로 휘는 몫.
@export var gather_px: float = 40.0
@export var gather_len: float = 0.7
@export var gather_bow: float = 0.16
## 닿기 이만큼 전에 자리를 정함 (초), 그 자리에서 맞는 반경 (px, 몸 반지름은 따로).
@export var gather_lock: float = 0.1
@export var gather_hit: float = 65.0
## 내리꽂는 빛: 높이, 굵기 (px), 적 등 뒤 별 크기 (적 키의 배), 흔들림.
@export var gather_fall: float = 520.0
@export var gather_fall_px: float = 130.0
@export var gather_star: float = 3.0
@export var gather_shake: float = 0.55
## 센 적을 찾는 반경 (별마다, px).
@export var gather_reach: float = 200.0

static var _d: StarFormData


static func get_default() -> StarFormData:
	if _d == null:
		_d = load(PATH) as StarFormData
	return _d
