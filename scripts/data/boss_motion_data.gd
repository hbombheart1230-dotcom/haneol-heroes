class_name BossMotionData
extends Resource
## 우두머리급 몸 움직임 (손맛 연구 12-08, 그림만): 예고는 빨리 치켜들고 꼭대기에서 웅크려 버팀,
## 칠 때 치는 쪽으로 내딛고 늘어남, 친 자세를 잠깐 버틴 뒤 천천히 돌아옴. 판정·피해·시간은 그대로 (EnemySprite 자세만).

const PATH := "res://data/feel/boss_motion.tres"
static var _cache: BossMotionData

@export_group("예고")
## 예고의 이 비율에서 치켜든 자세(맞닿기 앞 칸 근처)에 닿는다 (빨리 올라감).
@export_range(0.05, 1.0) var apex: float = 0.4
## 꼭대기에 닿을 때 진행 (나머지는 맞닿기 앞까지 천천히 밀어 올림 = 버팀).
@export_range(0.0, 1.0) var hold_at: float = 0.88
## 버티는 동안 웅크림 (세로 줄고 가로 는다, 비율).
@export var crouch: float = 0.07
## 버티는 동안 치는 쪽 반대로 물러섬 (px) · 젖힘 (도).
@export var lean_px: float = 6.0
@export var lean_deg: float = 4.0
@export_group("침")
## 칠 때 치는 쪽으로 내딛는 그림 (px, 크기 배율 곱).
@export var lunge_px: float = 24.0
## 내딛는 시간 (초) · 친 자세를 버티는 회복 비율 · 돌아오는 곡선 세기.
@export var lunge_out: float = 0.06
@export_range(0.0, 0.9) var follow_hold: float = 0.35
## 칠 때 늘어남 (비율)과 그 시간 (초).
@export var stretch: float = 0.08
@export var stretch_time: float = 0.14
## 공격 종류별 내딛기 배율 (SLAM, SHOOT, SHOCKWAVE, CONE, CHARGE, PULL, THRUST). 사격은 뒤로 밀림.
@export var kind_lunge: PackedFloat32Array = PackedFloat32Array([1.0, -0.35, 0.5, 1.0, 0.0, 0.6, 1.2])
@export_group("등급")
## 중간 우두머리(우두머리 아님)는 이만큼만.
@export var mid_mult: float = 0.7
## 정예(적장)는 이만큼, 졸병은 grunt_mult (12-09 사용자: 적장은 더 크게, 졸병도 줄이지 않음). 0이면 안 씀.
@export var elite_mult: float = 0.7
@export var grunt_mult: float = 0.4
@export_group("졸병 예고 칸 (GruntSwing, 12-28)")
## 예고의 이 비율 안에 가장 크게 젖힌 칸에 닿고, 길어도 이 초를 넘지 않는다.
@export_range(0.05, 1.0) var grunt_rise: float = 0.25
@export var grunt_rise_max: float = 0.2
## 치기 이만큼 앞부터 내려치는 칸으로 넘어간다 (게임 초).
@export var grunt_snap: float = 0.05


static func get_default() -> BossMotionData:
	if _cache == null:
		_cache = load(PATH) as BossMotionData if ResourceLoader.exists(PATH) else BossMotionData.new()
	return _cache
