class_name HitLeanData
extends Resource
## 맞은 적장의 몸 쪽·세기 (사용자 12-23 "왼쪽을 맞으면 오른쪽으로 흔들, 휘청·기꺾·스킬·평타에 따라"). 그림만.
## 대장은 단계마다 (BossHitTier), 중장·정예는 한 줄씩. 무적은 안 흔들린다.

const PATH := "res://data/feel/hit_lean.tres"

@export var armor: HitLeanRow
@export var stagger: HitLeanRow
@export var groggy: HitLeanRow
@export var mid: HitLeanRow
@export var elite: HitLeanRow

@export_group("쪽")
## 칼 가는 쪽을 섞는 몫 (0 = 영웅 반대쪽만, 1 = 칼 쪽만): 적장 몸 / 쓰러진 잡몹 그림.
@export_range(0.0, 1.0) var blade_weight: float = 0.8
@export_range(0.0, 1.0) var trash_weight: float = 0.5

@export_group("박자")
## 맞은 그 순간 지금 자세에서 새 쪽으로 바로 가는 몫과, 나머지를 가는 시간(초).
@export_range(0.0, 1.0) var snap: float = 0.45
@export var in_time: float = 0.05
## 같은 쪽으로 이어 맞을 때 (칼바람): 새 타마다 이 몫만큼 되돌아왔다 다시 넘어간다 — 넘어간 채 굳지 않고 거듭 맞는 것이 읽히게.
@export_range(0.0, 1.0) var repeat_dip: float = 0.35
## 3타(연계 마지막 강타) 배율.
@export var heavy_mult: float = 1.35
## 제 예고·치는 순간·필살 동안: 이 배로 줄이고 발(그림)은 제자리. strike_guard = 친 뒤 이만큼(초)까지 치는 순간.
@export var busy_mult: float = 0.3
@export var strike_guard: float = 0.15
## 합쳐서 넘지 않는 각(도).
@export var cap_deg: float = 20.0
## 거인: 각 배율·돌아오는 시간 배율 (무겁게).
@export var giant_deg: float = 0.6
@export var giant_time: float = 1.7

@export_group("몸 (뼈)")
## 척추 셋이 나눠 넘어가고, 머리는 그 위에 이 몫만큼 더. 어깨는 이 몫만큼 그쪽으로 돈다.
@export var head_share: float = 0.6
@export var twist_share: float = 0.7
## 내려침: 넘어가는 대신 이 몫만큼 앞으로 숙인다 (머리·어깨가 꺼짐).
@export var dip_share: float = 1.4
## 척추 뼈가 없거나 돌려도 안 보이는 3D 몸 (live3d id): 그림을 통째로 기울인다.
@export var flat_ids: PackedStringArray = PackedStringArray()

static var _cached: HitLeanData


static func get_default() -> HitLeanData:
	if _cached == null:
		_cached = load(PATH) as HitLeanData
	return _cached
