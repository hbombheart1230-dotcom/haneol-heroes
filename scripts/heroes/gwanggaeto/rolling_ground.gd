class_name RollingGround
extends RefCounted
## 정복자 쓸어버리기 '번지는 땅'의 그림 (33): 갈라진 땅이 안에서 밖으로 세 줄, 판째 일어섰다 넘어가며 밀려 나간다. 갈수록 크고 높다.
## 줄이 서는 때 = 물결의 피해가 그 줄을 지나는 때 (ConquerorSkill.HeaveRun과 같은 속도). 그물·셰이더는 짝패 무너지는 땅의 것 (BrokenGroundFx), 그리기 하나.
## 그림뿐, 난수 없는 셈 (시험).

const EDGES: Array[float] = [0.17, 0.42, 0.68, 0.97]  ## 줄의 안팎 (맞는 끝의 몫)
const COUNTS: Array[int] = [5, 7, 10]
const HIGH: Array[float] = [34.0, 58.0, 98.0]  ## 줄마다 서는 높이 (px): 마지막 줄이 주연
const RISE := 0.07
const HOLD := 0.17   ## 서기 시작해서 넘어가기까지 (초): 다음 줄이 설 때 앞 줄은 눕는다
const DROP := 0.11
const CLEAR := 6.0   ## 옥새 둘레의 빈틈 (px)
const GLINT := 0.6   ## 서는 순간 깨진 가장자리를 스치는 빛 (짝패가 1)


## reach = 맞는 끝 (px), time = 물결이 끝까지 가는 초, seal = 옥새가 누른 네모 (가운데에서의 px): 그 땅은 안 들린다.
static func plan(reach: float, time: float, seal: Rect2 = Rect2()) -> Array[BrokenGround.Plate]:
	var out: Array[BrokenGround.Plate] = []
	var hole := PackedVector2Array()
	if seal.has_area():
		var s := seal.grow(CLEAR)
		hole = PackedVector2Array([s.position, Vector2(s.end.x, s.position.y), s.end, Vector2(s.position.x, s.end.y)])
	for row in COUNTS.size():
		var n := COUNTS[row]
		for i in n:
			var p := _plate(row, i, n, reach, time)
			if hole.is_empty() or Geometry2D.intersect_polygons(p.shape, hole).is_empty():
				out.append(p)
	return out


## 판 하나: 줄이 바퀴로 보이지 않게 크기·틈·때가 저마다 어긋난다.
static func _plate(row: int, i: int, n: int, reach: float, time: float) -> BrokenGround.Plate:
	var step := TAU / n
	var a := step * (i + 0.37 * row + 0.16 * _odd(row, i))
	var b := step * (i + 1 + 0.37 * row + 0.16 * _odd(row, (i + 1) % n))
	var r0 := EDGES[row] * reach * (1.0 + 0.06 * _odd(row + 3, i))
	var r1 := EDGES[row + 1] * reach * (1.0 - 0.05 + 0.05 * _odd(row + 5, i))
	var gap := BrokenGround.GAP
	var p := BrokenGround.Plate.new()
	var mid := (a + b) * 0.5
	p.way = Vector2.from_angle(mid)
	p.shape = PackedVector2Array([Vector2.from_angle(a + gap / r0) * r0, Vector2.from_angle(a + gap / r1) * r1 * (0.97 + 0.03 * _odd(row, i + 7)),
		Vector2.from_angle(mid + 0.12 * step * _odd(row, i + 11)) * r1, Vector2.from_angle(b - gap / r1) * r1 * (0.97 + 0.03 * _odd(row, i + 13)), Vector2.from_angle(b - gap / r0) * r0])
	for v in p.shape:
		p.at += v / p.shape.size()
	for v in p.shape:
		p.size = maxf(p.size, absf((v - p.at).dot(p.way)))
	p.beat = row
	p.high = HIGH[row] * (0.86 + 0.2 * _odd(row + 2, i))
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
	return fx


static func _pace(fx: BrokenGroundFx) -> void:
	fx.set_time(&"up_time", RISE)
	fx.set_time(&"own_hold", HOLD)
	fx.set_time(&"down_time", DROP)
	fx.set_time(&"glint", GLINT)
	fx.life = 0.0
	for p in fx.plates:
		fx.life = maxf(fx.life, p.when + HOLD + DROP + 0.3)
