class_name RollingGround
extends RefCounted
## 정복자의 이어 솟는 땅 (33, 사용자 12-28 "땅 들어올리는거 그래픽 개선해"): 옥새 둘레의 갈라진 칸들이 안에서 밖으로 한 줄씩 확 솟았다가 바깥으로 기울어 무너지며 앉는다. 갈수록 크고 높다.
## 번지는 땅(쓸어버리기)은 바깥 줄이 두 칸씩 크게, 완성은 같은 물결이 낮게. 들린 면과 옆면은 그 자리 바닥 그림과 그 재질. 완성은 피해가 지나는 때에 서고 (ConquerorSkill.HeaveRun과 같은 속도), 번지는 땅은 그보다 앞서 서서 피해가 지난 뒤에 앉는다 (37).
## 그물·셰이더는 짝패 무너지는 땅의 것 (BrokenGroundFx), 그리기 하나. 그림뿐, 난수 없는 셈 (시험).

const BAND := Vector2(0.46, 0.97)  ## 들리는 칸의 가운데가 놓이는 데 (맞는 끝의 몫): 그 안은 가운데에 찍힌 옥새의 땅
const OUTER := 0.7   ## 여기부터 바깥 줄: 번지는 땅은 이웃한 두 칸을 한 덩어리로 든다
const MATE := 105.0  ## 한 덩어리가 되는 이웃 칸의 거리 (px)
const INSIDE := 8.0  ## 판의 축이 변에서 떨어지는 거리 (px)
const HIGH: Array[Vector2] = [Vector2(65.0, 105.0), Vector2(153.0, 204.0)]  ## 안쪽 줄, 바깥 줄이 서는 높이 (px, 가까운 데 → 먼 데)
const LOW := 0.38    ## 완성은 이만큼 낮게
const EARLY: Array[float] = [0.065, 0.03]  ## 피해보다 이만큼 (초) 먼저 솟기 시작한다: 안쪽은 이르고 바깥은 늦어 그 사이에 짧은 숨이 있다
## 번지는 땅 (37): 판은 피해보다 앞서 안에서 밖으로 솟아 (물결이 끝까지 가는 시간의 몫, 안쪽 → 바깥쪽), 피해가 그 판을 지난 뒤에 내려앉는다. 맞는 순간 발밑이 늘 들려 있다.
const AHEAD := Vector2(0.17, 0.46)
const STAY := 0.1    ## 피해가 지난 뒤 더 서 있는 시간 (초)
const CRUMB_LATE := 0.12  ## 부스러기가 판보다 가장 늦게 떨어지는 만큼 (초, BrokenGroundFx._crumble)
const CRUMBS := 2    ## 판마다 옆면에서 떨어지는 부스러기
const RISE := 0.07
const HOLD := 0.14   ## 솟기 시작해서 무너지기 시작할 때까지 (초)
const DROP := 0.11   ## 한 자리가 내려앉는 동안. 바깥 끝부터 차례로 (셰이더의 TOPPLE)
const TOPPLE := 0.07
const NICK := 300.0  ## 이보다 작게 (px²) 옥새에 걸친 칸은 들어도 된다: 옥새가 위에 그려진다
static var _last: WeakRef  # 마지막으로 세운 판들

var plates: Array[BrokenGround.Plate] = []
var _cells: GwQuakeCells
var _reach := 0.0
var _time := 0.0
var _big := true
var _hole := Rect2()
var _todo: Array[Vector2i] = []  # 아직 안 본 칸 (가까운 것부터)
var _begun := false
var _mesh: ArrayMesh


## reach = 맞는 끝 (px), time = 물결이 끝까지 가는 초, seal = 옥새가 누른 네모 (가운데에서의 px): 그 땅은 안 들린다. mark = 갈라진 땅의 씨앗, big = 번지는 땅.
static func plan(reach: float, time: float, seal: Rect2 = Rect2(), mark: float = 0.0, big: bool = true) -> Array[BrokenGround.Plate]:
	var r := _start(reach, time, seal, mark, big)
	while r.step():
		pass
	return r.plates


static func _start(reach: float, time: float, seal: Rect2, mark: float, big: bool = true) -> RollingGround:
	var r := RollingGround.new()
	r._cells = GwQuakeCells.new(mark)
	r._reach = reach
	r._time = time
	r._hole = seal
	r._big = big
	return r


## 쾅을 기다리는 동안 미리 셈할 준비 (step을 틀마다 하나씩): 물결이 서는 한 틀에 다 셈하면 그 틀이 무겁다.
static func ready_for(ctx: SkillContext, ground: GwQuakeGround, time: float, big: bool = true) -> RollingGround:
	var stamp := ConquerorSealFx.find(ctx, ground.center) if ctx.player else null
	var seal := Rect2()
	if stamp:
		seal = Rect2(stamp.global_position - ground.center - Vector2.ONE * stamp.size * 0.5, Vector2.ONE * stamp.size)
	return _start(ground.reach, time, seal, ground.mark, big)


## 칸 하나를 본다 (들 수 있으면 판이 된다). 더 볼 것이 없으면 false.
func step() -> bool:
	if not _begun:
		_begun = true
		_todo = _cells.between(BAND.x * _reach, BAND.y * _reach)
		_todo.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return _cells.site(x).length_squared() < _cells.site(y).length_squared())
		return true
	if _todo.is_empty():
		return false
	var c: Vector2i = _todo.pop_front()
	if not _free(_cells.cell(c), _hole, _reach):
		return true
	var mine := {c: _cells.cell(c)}
	var far := _cells.site(c).length() / _reach
	if _big and far > OUTER:
		_pair_up(c, mine)
	var shape := GwQuakeCells.outline(mine)
	var hub := GwQuakeCells.hub(shape, INSIDE) if shape.size() > 2 else Vector2.INF
	if hub.is_finite():
		plates.append(_plate(shape, hub, plates.size()))
	return true


## 칸을 다 본 뒤 그물도 미리 짠다 (한 번만): 판이 많아 물결이 서는 틀에 짜면 무겁다.
func bake() -> void:
	if _mesh == null and not plates.is_empty():
		_mesh = BrokenGroundFx.mesh(plates)


## 바깥 줄: 가장 가까운 이웃 칸을 한 덩어리로 (이어 붙인 둘레의 가운데에서 모든 변이 보일 때만).
func _pair_up(c: Vector2i, mine: Dictionary) -> void:
	var at := _cells.site(c)
	var near := _todo.filter(func(o: Vector2i) -> bool: return _cells.site(o).distance_to(at) < MATE)
	near.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return _cells.site(x).distance_squared_to(at) < _cells.site(y).distance_squared_to(at))
	for o: Vector2i in near.slice(0, 3):
		if not _free(_cells.cell(o), _hole, _reach):
			continue
		mine[o] = _cells.cell(o)
		var shape := GwQuakeCells.outline(mine)
		if shape.size() > 2 and GwQuakeCells.hub(shape, INSIDE).is_finite():
			_todo.erase(o)
			return
		mine.erase(o)


func _plate(shape: PackedVector2Array, hub: Vector2, i: int) -> BrokenGround.Plate:
	var p := BrokenGround.Plate.new()
	var far := hub.length() / _reach
	var row := 1 if far > OUTER else 0
	p.shape = shape
	p.at = hub
	p.way = hub.normalized().rotated(0.45 * _odd(row + 4, i))  # 바깥으로 기운다. 판마다 조금씩 다르게
	p.lean = 0.36 + 0.08 * _odd(row + 6, i)
	for v in shape:
		p.size = maxf(p.size, absf((v - hub).dot(p.way)))
	p.beat = row
	var k := clampf((far - BAND.x) / (OUTER - BAND.x) if row == 0 else (far - OUTER) / (0.9 - OUTER), 0.0, 1.0)
	p.high = lerpf(HIGH[row].x, HIGH[row].y, k) * (0.9 + 0.14 * _odd(row + 2, i)) * (1.0 if _big else LOW)
	p.high *= 1.0 - 0.3 * maxf(-p.way.y, 0.0)  # 뒤쪽 판은 옆면이 통째로 보여 낮아야 상자로 안 읽힌다
	if row == 0:
		p.high *= 1.0 - 0.35 * maxf(p.way.y, 0.0)  # 옥새 바로 앞의 판이 글자 안으로 솟지 않게
	p.when = _time * _ahead(far) if _big else maxf(_time * far - EARLY[row], 0.0)  # 피해가 그 판을 지나는 때에 거의 다 서 있다
	p.crumbs = CRUMBS
	return p


## 번지는 땅에서 가운데에서 far(닿는 끝 = 1)만큼 떨어진 판이 솟기 시작하는 때 (물결 시간의 몫).
static func _ahead(far: float) -> float:
	return lerpf(AHEAD.x, AHEAD.y, clampf((far - BAND.x) / (BAND.y - BAND.x), 0.0, 1.0))


## when에 솟기 시작한 판이 서 있는 시간 = x + y × when: 피해가 지나고 STAY초 뒤까지. 완성은 늘 HOLD.
static func hold(time: float, big: bool) -> Vector2:
	if not big:
		return Vector2(HOLD, 0.0)
	var slope := (BAND.y - BAND.x) / (AHEAD.y - AHEAD.x)  # 솟는 때 한 초에 피해는 이만큼 간다
	return Vector2(time * (BAND.x - AHEAD.x * slope) + STAY, slope - 1.0)


## 이 칸을 들어도 되나: 맞는 끝 안이고 옥새가 누른 네모에 안 걸린다.
static func _free(poly: Array, hole: Rect2, reach: float) -> bool:
	var shape := PackedVector2Array()
	for v: Array in poly:
		if (v[0] as Vector2).length() > reach * 0.985:
			return false
		shape.append(v[0])
	if not hole.has_area():
		return true
	for side: Array in [[hole.position, Vector2.LEFT], [hole.position, Vector2.UP], [hole.end, Vector2.RIGHT], [hole.end, Vector2.DOWN]]:
		shape = BrokenGround._cut(shape, side[0], side[1])
		if shape.size() < 3:
			return true
	var area := 0.0
	for i in shape.size():
		area += shape[i].cross(shape[(i + 1) % shape.size()]) * 0.5
	return absf(area) < NICK


## -1~1의 고른 어긋남 (난수 아님).
static func _odd(a: int, b: int) -> float:
	return sin(a * 12.9 + b * 4.7 + 1.3)


## 갈라진 땅(ground) 위에 물결을 얹는다 (ready = 미리 셈한 것). ground가 없거나 짝패가 그 땅을 이미 들어 올렸으면 아무 일도 안 한다.
static func roll(ctx: SkillContext, ground: GwQuakeGround, time: float, ready: RollingGround = null, big: bool = true) -> BrokenGroundFx:
	if ground == null or ctx == null or not is_instance_valid(ctx.fx):
		return null
	clear(ground.center)  # 앞 물결의 판은 새 물결에 자리를 내준다
	for c in ground.get_parent().get_children():
		if (c is BrokenGroundFx or c is GwGroundBurst) and not c.is_queued_for_deletion() and c.global_position.is_equal_approx(ground.center):
			return null
	var r := ready if ready else ready_for(ctx, ground, time, big)
	while r.step():
		pass
	if r.plates.is_empty():
		return null
	r.bake()
	var fx := BrokenGroundFx.spawn(ctx.fx, ground.center, r.plates, r._mesh)
	if fx:
		_pace(fx, hold(time, big))
		_last = weakref(fx)
	return fx


## at에 아직 서 있는 판을 걷는다: 그 땅을 짝패(무너지는 땅)가 새로 들어 올리면 같은 바닥이 두 벌 서지 않게.
static func clear(at: Vector2) -> void:
	var fx := _last.get_ref() as BrokenGroundFx if _last else null
	if fx and fx.global_position.is_equal_approx(at):
		fx.queue_free()


static func _pace(fx: BrokenGroundFx, stay: Vector2) -> void:
	fx.set_time(&"up_time", RISE)
	fx.set_time(&"own_hold", stay.x)
	fx.set_time(&"own_late", stay.y)
	fx.set_time(&"down_time", DROP)
	fx.set_time(&"rolling", 1.0)
	fx.set_time(&"wood", 1.0 if GroundHitFx.floor_kind() == &"wood" else 0.0)
	fx.life = 0.0
	for p in fx.plates:
		fx.life = maxf(fx.life, p.when * (1.0 + stay.y) + stay.x + DROP + TOPPLE + maxf(0.2, 0.15 + CRUMB_LATE * (1.0 + stay.y)))
