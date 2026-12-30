class_name FallPoseData
extends Resource
## 넘어짐 동작("down")이 없는 졸병이 넘어지는 몸짓 (FallPose, 그림만). 시간은 ImpactFeelData.down_time·down_lift_time 그대로, 여기는 그 안의 박자.

const PATH := "res://data/feel/fall_pose.tres"
static var _cache: FallPoseData

## 적 id → 죽는 동작에서 쓸 칸 [땅에 닿는 칸, 가장 낮은 칸, 주저앉는 칸] (엎드린 칸은 칼끝이 그림 칸에서 잘려 무릎까지만). 없는 적은 예전대로 눕힌다 (down_tilt_deg).
@export var cells: Dictionary = {}
## 죽는 동작의 앞뒤는 시트가 돌려 준다 (SpriteSheetSet.row_shifts). 더 돌릴 방향 수.
@export var turn: int = 0
## 넘어진 시간의 몫: 다 눕는 때, 일어나기 시작하는 때.
@export var lie_at: float = 0.48
@export var rise_at: float = 0.6
## 땅에 닿은 뒤 눌림 한 번 (모양, 초). 뜬 적의 착지(AirJuggleData.touch_*)와 같은 값.
@export var touch_squash: Vector2 = Vector2(1.14, 0.84)
@export var touch_time: float = 0.13
## 뜬 채 죽은 졸병 (EnemyDeathPose): 날던 몸은 죽는 동작을 이 칸부터 (0~2는 아직 선 자세라 공중에서 벌떡 선다), 떠 있던 자리에서 바닥까지 내려오는 시간(초), 이 높이(px)부터 뜬 것.
@export var air_cell: int = 3
@export var air_drop: float = 0.08
@export var air_min: float = 16.0


static func get_default() -> FallPoseData:
	if _cache == null:
		_cache = load(PATH) as FallPoseData if ResourceLoader.exists(PATH) else FallPoseData.new()
	return _cache
