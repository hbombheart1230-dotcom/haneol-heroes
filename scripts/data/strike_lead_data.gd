class_name StrikeLeadData
extends Resource
## 맞기 전부터 긋는 공통 박자(StrikeLead·SlamBeat, 35)를 쓰는 기술 (메인 12-28): 맞는 틀부터 12틀까지 획이 덮는 넓이 × 진하기를
## 전/후로 재서 예전의 95% 이상인 것만 적는다. 약해지는 것·못 잰 것·적지 않은 것은 예전 그대로.

const PATH := "res://data/vfx/strike_lead.tres"

static var _made: StrikeLeadData

## 쓰는 기술: "적 이름/기술 이름", 이름 없는 기술은 "적 이름/종류/반지름/길이" (key). 이름이 같은 타 가운데 한 종류만이면 뒤에 "/종류" (모용희 칼 휘두르기의 베기만).
@export var moves: PackedStringArray = PackedStringArray()
## 그 가운데 미리 긋지 않고 맞는 틀에 한 번에 터지는 큰 내려찍기 (낙뢰식, StrikeSnap).
@export var snap: PackedStringArray = PackedStringArray()
## 그 땅의 답: 튀는 조각의 종류 (GroundHitData.kinds).
@export var snap_floor: StringName = &"ice"
## 맞은 뒤 마르기 시작을 늦추는 초 (열쇠 → 초). 징 둘째 물결 0.15 = 맞은 뒤 10틀쯤까지 꽉 차고 12틀에 고리 모양이 남는 값 (0.067은 12틀에 조각만).
@export var linger: Dictionary = {}

var every := false  ## 시험용: 목록과 상관없이 모두
var _set: Dictionary = {}


static func data() -> StrikeLeadData:
	if _made == null:
		_made = load(PATH) as StrikeLeadData
		for m in _made.moves:
			_made._set[m] = true
	return _made


## 판에서 난이도에 맞춰 복제한 적은 파일 이름이 없으므로 화면 이름으로 적는다.
static func key(e: Enemy, d: EnemyAttackData) -> String:
	var id := BossElementFx.move_id(d)
	return "%s/%s" % [e.data.display_name, id] if id != "" else "%s/%d/%d/%d" % [e.data.display_name, d.kind, int(d.radius), int(d.length)]


## 이 기술은 예전 그대로인가.
static func skips(e: Enemy, d: EnemyAttackData) -> bool:
	if e == null or e.data == null or d == null:
		return true
	var k := key(e, d)
	return not (data().every or data()._set.has(k) or data()._set.has("%s/%d" % [k, d.kind]))


## 맞는 틀에 한 번에 터지는 기술인가.
static func snaps(e: Enemy, d: EnemyAttackData) -> bool:
	return not data().snap.is_empty() and e != null and e.data != null and d != null and data().snap.has(key(e, d))


static func linger_of(e: Enemy, d: EnemyAttackData) -> float:
	return float(data().linger.get(key(e, d), 0.0)) if e != null and e.data != null and d != null else 0.0
