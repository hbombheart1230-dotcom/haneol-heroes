class_name RollingGround
extends RefCounted
## 정복자 쓸어버리기 '번지는 땅'의 그림 (33): 갈라진 땅의 큰 판이 옥새 양옆 둘, 그 바깥 위쪽 둘 차례로 크게 들렸다 떨어진다. 갈수록 크고 높다. 들린 면은 밝은 흙빛.
## 줄이 서는 때 = 물결의 피해가 그 줄을 지나는 때 (ConquerorSkill.HeaveRun과 같은 속도). 그물·셰이더는 짝패 무너지는 땅의 것 (BrokenGroundFx), 그리기 하나.
## 그림뿐, 난수 없는 셈 (시험).

const BAND := Vector2(0.5, 0.97)  ## 판을 이루는 칸의 가운데가 놓이는 데 (맞는 끝의 몫): 그 안은 가운데에 찍힌 옥새의 땅
const MIDS: Array[float] = [0.7, 0.8]
## 줄마다 큰 판의 가운데 쪽(도, -90 = 화면 위)과 바닥의 칸 몇을 한 덩어리로 드는가. 아래쪽은 비운다: 거기 선 판은 옥새의 아랫변을 가린다.
const TURNS: Array[Array] = [[170.0, 10.0], [-125.0, -55.0]]
const MANY: Array[Array] = [[3, 3], [4, 4]]
const TRY := 10      ## 판 하나에 견주어 보는 칸
const INSIDE := 8.0  ## 판의 축이 변에서 떨어지는 거리 (px)
const HIGH: Array[float] = [80.0, 98.0]  ## 줄마다 서는 높이 (px): 위쪽이 주연. 더 높으면 (150) 나무 그루터기로 보였다
const CRUMBS := 3    ## 판마다 옆면에서 떨어지는 흙덩이
const RISE := 0.07
const HOLD := 0.2    ## 서기 시작해서 넘어가기까지 (초): 바깥 줄이 설 때 안쪽 줄은 눕는다
const DROP := 0.1
const NICK := 60.0   ## 이보다 작게 (px²) 옥새에 걸친 칸은 들어도 티가 안 난다
const GLINT := 0.6   ## 서는 순간 깨진 가장자리를 스치는 빛 (짝패가 1)
static var _last: WeakRef  # 마지막으로 세운 판들

var plates: Array[BrokenGround.Plate] = []
var _cells: GwQuakeCells
var _reach := 0.0
var _time := 0.0
var _hole := Rect2()
var _all: Array[Vector2i] = []
var _used := {}
var _row := 0
var _i := 0


## reach = 맞는 끝 (px), time = 물결이 끝까지 가는 초, seal = 옥새가 누른 네모 (가운데에서의 px): 그 땅은 안 들린다. mark = 갈라진 땅의 씨앗.
static func plan(reach: float, time: float, seal: Rect2 = Rect2(), mark: float = 0.0) -> Array[BrokenGround.Plate]:
	var r := _start(reach, time, seal, mark)
	while r.step():
		pass
	return r.plates


static func _start(reach: float, time: float, seal: Rect2, mark: float) -> RollingGround:
	var r := RollingGround.new()
	r._cells = GwQuakeCells.new(mark)
	r._reach = reach
	r._time = time
	r._hole = seal
	return r


## 쾅을 기다리는 동안 미리 셈할 준비 (step을 틀마다 하나씩): 물결이 서는 한 틀에 다 셈하면 그 틀이 무겁다.
static func ready_for(ctx: SkillContext, ground: GwQuakeGround, time: float) -> RollingGround:
	var stamp := ConquerorSealFx.find(ctx, ground.center) if ctx.player else null
	var seal := Rect2()
	if stamp:
		seal = Rect2(stamp.global_position - ground.center - Vector2.ONE * stamp.size * 0.5, Vector2.ONE * stamp.size)
	return _start(ground.reach, time, seal, ground.mark)


## 판 하나를 셈한다. 더 할 것이 없으면 false.
func step() -> bool:
	if _row >= MIDS.size():
		return false
	if _i == 0:
		_all = _cells.between(BAND.x * _reach, BAND.y * _reach)
	var p := _plate(_cells, _all, _used, _hole, _row, _i, _reach)
	if p:
		p.when = maxf(_time * p.at.length() / _reach - RISE * 0.6 + 0.02 * _odd(_row + 1, _i), 0.0)  # 피해가 그 판을 지나는 때에 거의 다 서 있다
		plates.append(p)
	_i += 1
	if _i >= TURNS[_row].size():
		_i = 0
		_row += 1
	return true


## 판 하나: 제 자리에서 가까운 칸부터 붙여 간다 (바닥의 금대로 뜯긴 들쭉날쭉한 덩어리: 매끈한 호는 잘라 놓은 빵으로 보였다, 메인 12-28).
static func _plate(cells: GwQuakeCells, all: Array[Vector2i], used: Dictionary, hole: Rect2, row: int, i: int, reach: float) -> BrokenGround.Plate:
	var to := Vector2.from_angle(deg_to_rad(float(TURNS[row][i]))) * MIDS[row] * reach
	var near := all.filter(func(c: Vector2i) -> bool: return not used.has(c))
	near.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return cells.site(x).distance_squared_to(to) < cells.site(y).distance_squared_to(to))
	var mine := {}
	var p := BrokenGround.Plate.new()
	for c: Vector2i in near.slice(0, TRY):
		if mine.size() >= int(MANY[row][i]):
			break
		var poly := cells.cell(c)
		if not _free(poly, hole, reach):
			continue
		mine[c] = poly
		var shape := GwQuakeCells.outline(mine)
		var hub := GwQuakeCells.hub(shape, INSIDE) if shape.size() > 2 else Vector2.INF
		if not hub.is_finite():
			mine.erase(c)
			continue
		used[c] = true
		p.shape = shape
		p.at = hub
	if mine.is_empty():
		return null
	p.way = p.at.normalized().rotated(0.7 * _odd(row + 4, i))  # 판마다 저마다 다른 쪽으로 기운다
	p.lean = 0.3 + 0.1 * _odd(row + 6, i)
	for v in p.shape:
		p.size = maxf(p.size, absf((v - p.at).dot(p.way)))
	p.beat = row
	p.high = HIGH[row] * (0.9 + 0.2 * _odd(row + 2, i))
	p.crumbs = CRUMBS
	return p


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
static func roll(ctx: SkillContext, ground: GwQuakeGround, time: float, ready: RollingGround = null) -> BrokenGroundFx:
	if ground == null or ctx == null or not is_instance_valid(ctx.fx):
		return null
	clear(ground.center)  # 앞 물결의 판은 새 물결에 자리를 내준다
	for c in ground.get_parent().get_children():
		if c is BrokenGroundFx and not c.is_queued_for_deletion() and c.global_position.is_equal_approx(ground.center):
			return null
	var r := ready if ready else ready_for(ctx, ground, time)
	while r.step():
		pass
	if r.plates.is_empty():
		return null
	var fx := BrokenGroundFx.spawn(ctx.fx, ground.center, r.plates)
	if fx:
		_pace(fx)
		_last = weakref(fx)
	return fx


## at에 아직 서 있는 판을 걷는다: 그 땅을 짝패(무너지는 땅)가 새로 들어 올리면 같은 바닥이 두 벌 서지 않게.
static func clear(at: Vector2) -> void:
	var fx := _last.get_ref() as BrokenGroundFx if _last else null
	if fx and fx.global_position.is_equal_approx(at):
		fx.queue_free()


static func _pace(fx: BrokenGroundFx) -> void:
	fx.set_time(&"up_time", RISE)
	fx.set_time(&"own_hold", HOLD)
	fx.set_time(&"down_time", DROP)
	fx.set_time(&"glint", GLINT)
	fx.set_time(&"fresh_soil", 1.0)
	fx.life = 0.0
	for p in fx.plates:
		fx.life = maxf(fx.life, p.when + HOLD + DROP + 0.3)
