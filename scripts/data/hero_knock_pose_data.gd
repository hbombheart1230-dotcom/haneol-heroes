class_name HeroKnockPoseData
extends Resource
## 날아감·뜸·내려찍힘·밀려남 동안 3D 영웅 몸 (HeroKnockPose, 그림만). 동작 둘: fly = 배를 맞고 접히며 뒤로 날아가 눕기,
## fall = 허리가 접혔다 무릎이 꺾이며 뒤로 눕기 (둘 다 저장소 졸병 동작을 영웅 뼈대로 옮긴 것, tools/live3d/hero_hit_clips.gd).
## 곡선은 (날기 진행 0~1, 동작 시각 초) 점들 — 사이는 곧게.

const PATH := "res://data/feel/hero_knock_pose.tres"

@export var fly_anim: StringName = &"knock_fly"
@export var fall_anim: StringName = &"knock_fall"
@export var fly_curve: PackedVector2Array
@export var launch_curve: PackedVector2Array
@export var slam_curve: PackedVector2Array
@export var push_curve: PackedVector2Array
## 발로 버티는 밀림 (화면 끝·잡아 던지기): 접힌 채 밀리다 편다.
@export var feet_curve: PackedVector2Array
## 찔려 밀리는 동안(발로 버티는 밀림 포함) 허리를 더 접는 각(도)과 접혀 있는 구간의 끝 (날기 진행, 그 뒤 풀리며 눕는다).
@export var push_bend: float = 48.0
@export var push_bend_until: float = 0.75
## 벽에 튕겨 떨어지는 동안의 fly 시각 (처음, 끝).
@export var bounce_span: Vector2 = Vector2(0.45, 0.72)
## 착지 뒤 자리 잡는 시간(초), 누운 자세의 시각 (fly, fall).
@export var settle: float = 0.25
@export var lie_fly: float = 1.4
@export var lie_fall: float = 1.75
## 일어나기: 쓰러짐이 이만큼(초) 남으면 fall을 거꾸로 되감아 rise_to까지 (못 움직이는 시간은 안 늘어남).
@export var rise_show: float = 0.3
@export var rise_to: float = 0.5
## 공중에서 도는 바퀴 수와 그 구간 (날기 진행).
@export var spin_turns: float = 1.0
@export var flip_turns: float = 1.0
@export var turn_span: Vector2 = Vector2(0.02, 0.6)
## 옆으로 빙글은 처음이 빠르다 (1 = 고르게, 클수록 처음에 몰아서).
@export var spin_ease: float = 2.2
## 솟구침: 재주는 솟는 동안 끝내고, 꼭대기에서 팔다리를 활짝 편 채 머문다 (퍼지는 구간 처음·끝, 접히는 구간 처음·끝 — 날기 진행).
@export var launch_turn_span: Vector2 = Vector2(0.02, 0.36)
@export var spread_in: Vector2 = Vector2(0.22, 0.36)
@export var spread_out: Vector2 = Vector2(0.72, 0.92)
## 재주넘는 축 높이 (m, 허리).
@export var waist: float = 0.9

static var _cached: HeroKnockPoseData


static func get_default() -> HeroKnockPoseData:
	if _cached == null:
		_cached = load(PATH) as HeroKnockPoseData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = HeroKnockPoseData.new()
	return _cached


## 곡선 값 (점이 없으면 0).
static func sample(c: PackedVector2Array, u: float) -> float:
	if c.is_empty():
		return 0.0
	if u <= c[0].x:
		return c[0].y
	for i in range(1, c.size()):
		if u <= c[i].x:
			return remap(u, c[i - 1].x, c[i].x, c[i - 1].y, c[i].y) if c[i].x > c[i - 1].x else c[i].y
	return c[c.size() - 1].y
