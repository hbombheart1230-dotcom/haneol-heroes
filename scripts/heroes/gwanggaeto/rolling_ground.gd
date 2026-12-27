class_name RollingGround
extends RefCounted
## 정복자 쓸어버리기 '번지는 땅'의 그림 (33): 갈라진 땅의 큰 판이 안쪽 둘, 바깥 셋 차례로 크게 들렸다 떨어진다. 갈수록 크고 높다. 들린 면은 밝은 흙빛.
## 줄이 서는 때 = 물결의 피해가 그 줄을 지나는 때 (ConquerorSkill.HeaveRun과 같은 속도). 그물·셰이더는 짝패 무너지는 땅의 것 (BrokenGroundFx), 그리기 하나.
## 그림뿐, 난수 없는 셈 (시험).

const ROWS: Array[Vector2] = [Vector2(0.2, 0.5), Vector2(0.56, 0.97)]  ## 줄의 안팎 (맞는 끝의 몫)
## 줄마다 큰 판의 가운데 쪽(도, -90 = 화면 위)과 너비: 옥새가 누른 아래쪽은 비워 둔다.
const TURNS: Array[Array] = [[-148.0, -36.0], [-170.0, -106.0, -20.0]]
const WIDTHS: Array[float] = [76.0, 56.0]
const HIGH: Array[float] = [56.0, 98.0]  ## 줄마다 서는 높이 (px): 바깥 줄이 주연. 더 높으면 (150) 나무 그루터기로 보였다
const RISE := 0.07
const HOLD := 0.2    ## 서기 시작해서 넘어가기까지 (초): 바깥 줄이 설 때 안쪽 줄은 눕는다
const DROP := 0.1
const CLEAR := 6.0   ## 옥새 둘레의 빈틈 (px)
const GLINT := 0.6   ## 서는 순간 깨진 가장자리를 스치는 빛 (짝패가 1)
static var _last: WeakRef  # 마지막으로 세운 판들
const ARC := 4       ## 바깥 변을 나누는 수


## reach = 맞는 끝 (px), time = 물결이 끝까지 가는 초, seal = 옥새가 누른 네모 (가운데에서의 px): 그 땅은 안 들린다.
static func plan(reach: float, time: float, seal: Rect2 = Rect2()) -> Array[BrokenGround.Plate]:
	var out: Array[BrokenGround.Plate] = []
	var hole := PackedVector2Array()
	if seal.has_area():
		var s := seal.grow(CLEAR)
		hole = PackedVector2Array([s.position, Vector2(s.end.x, s.position.y), s.end, Vector2(s.position.x, s.end.y)])
	for row in ROWS.size():
		for i in TURNS[row].size():
			var p := _plate(row, i, reach, time)
			if hole.is_empty() or Geometry2D.intersect_polygons(p.shape, hole).is_empty():
				out.append(p)
	return out


## 판 하나: 줄이 바퀴로 보이지 않게 크기·때가 저마다 어긋난다.
static func _plate(row: int, i: int, reach: float, time: float) -> BrokenGround.Plate:
	var mid := deg_to_rad(float(TURNS[row][i]))  # PackedFloat32Array 상수로 묶으면 다른 값으로 읽혔다 (33)
	var half := deg_to_rad(WIDTHS[row]) * 0.5
	var r0 := ROWS[row].x * reach * (1.0 + 0.05 * _odd(row + 3, i))
	var r1 := ROWS[row].y * reach * (0.95 + 0.05 * _odd(row + 5, i))
	var p := BrokenGround.Plate.new()
	p.way = Vector2.from_angle(mid)
	p.shape = PackedVector2Array([p.way.rotated(-half) * r0])
	for k in ARC + 1:
		p.shape.append(p.way.rotated(half * (2.0 * k / ARC - 1.0)) * r1 * (0.9 + 0.1 * _odd(row + k, i + 7)))
	p.shape.append(p.way.rotated(half) * r0)
	p.shape.append(p.way.rotated(0.15 * half * _odd(row, i)) * r0 * 0.86)  # 안쪽 변도 꺾인다 (곧은 줄이면 문짝으로 보였다)
	for v in p.shape:
		p.at += v / p.shape.size()
	for v in p.shape:
		p.size = maxf(p.size, absf((v - p.at).dot(p.way)))
	p.beat = row
	p.high = HIGH[row] * (0.9 + 0.12 * _odd(row + 2, i))
	p.when = maxf(time * p.at.length() / reach - RISE * 0.6 + 0.02 * _odd(row + 1, i), 0.0)  # 피해가 그 판을 지나는 때에 거의 다 서 있다
	return p


## -1~1의 고른 어긋남 (난수 아님).
static func _odd(a: int, b: int) -> float:
	return sin(a * 12.9 + b * 4.7 + 1.3)


## 갈라진 땅(ground) 위에 물결을 얹는다. ground가 없으면 아무 일도 안 한다.
static func roll(ctx: SkillContext, ground: GwQuakeGround, time: float) -> BrokenGroundFx:
	if ground == null or ctx == null or not is_instance_valid(ctx.fx):
		return null
	var stamp := ConquerorSealFx.find(ctx, ground.center) if ctx.player else null
	var seal := Rect2()
	if stamp:
		seal = Rect2(stamp.global_position - ground.center - Vector2.ONE * stamp.size * 0.5, Vector2.ONE * stamp.size)
	var fx := BrokenGroundFx.spawn(ctx.fx, ground.center, plan(ground.reach, time, seal))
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
