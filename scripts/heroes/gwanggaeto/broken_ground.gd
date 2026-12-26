class_name BrokenGround
extends RefCounted
## 짝패 '무너지는 땅' (32)의 판 나누기: 갈라 놓은 땅(원)을 큰 판 열 장 안쪽으로 나누고, 뇌진격이 닿은 데서 가까운 판부터 차례를 매긴다.
## 그림(BrokenGroundFx)과 판정(SynergyBrokenGround)이 같은 것을 읽는다: 난수 없음. 순수 (시험).

const PLATES := 9
const WAVE := 0.36   ## 첫 판에서 마지막 판까지 (초)
const LAST := 0.18  ## 마지막 판을 더 크게 (판 가르기의 덤, 땅 반지름² 배)
const FAR := 300.0   ## 가운데가 영웅에게서 이보다 먼 판은 안 솟는다 (판 끝까지 340 안쪽)
const GAP := 5.0     ## 판 사이 틈의 절반 (px)
const SIDES := 28


## 판 하나.
class Plate extends RefCounted:
	var at: Vector2        ## 가운데 (땅 가운데에서의 px)
	var shape: PackedVector2Array
	var when: float        ## 솟는 때 (초)
	var last := false
	var on := true         ## 솟는 판인가 (먼 판은 갈라진 채 그대로)
	var bonus := 0.0


## reach = 갈라진 땅의 반지름, from = 뇌진격이 친 자리 (땅 가운데에서의 px), hero = 영웅 자리 (땅 밖일 수 있다). 반환: 솟는 차례대로.
static func plan(reach: float, from: Vector2, hero: Vector2 = from) -> Array[Plate]:
	var out: Array[Plate] = []
	var turn := from.angle() if from.length() > 1.0 else 0.4
	for i in PLATES:
		var p := Plate.new()
		p.at = Vector2.from_angle(turn + i * 2.39996) * reach * 0.9 * sqrt((i + 0.5) / PLATES)
		out.append(p)
	out.sort_custom(func(x: Plate, y: Plate) -> bool: return x.at.distance_squared_to(from) < y.at.distance_squared_to(from))
	var near := out[0].at.distance_to(from)
	var end: Plate = null
	for p in out:
		p.on = p.at.distance_to(hero) <= FAR
		if p.on:
			end = p
	if end == null:
		return out
	end.last = true
	var share := out.filter(func(p: Plate) -> bool: return p.on).size() / float(PLATES)
	end.bonus = LAST * reach * reach * share * share  # 안 솟는 이웃의 자리까지 삼켜 너무 커지지 않게
	var far := maxf(end.at.distance_to(from) - near, 1.0)
	for p in out:
		p.when = WAVE * (p.at.distance_to(from) - near) / far
	for p in out:
		p.shape = _shape(p, out, reach)
	return out


## 이 자리(땅 가운데에서의 px)가 놓인 판.
static func owner(plates: Array[Plate], at: Vector2) -> Plate:
	var best: Plate = null
	var least := INF
	for p in plates:
		var d := at.distance_squared_to(p.at) - p.bonus
		if d < least:
			least = d
			best = p
	return best


## 들쭉날쭉한 원을 이웃 판과의 가운데 줄로 차례로 자른다.
static func _shape(p: Plate, all: Array[Plate], reach: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in SIDES:
		poly.append(Vector2.from_angle(TAU * i / SIDES) * reach * (0.93 + 0.05 * sin(i * 2.7) + 0.02 * sin(i * 5.1)))
	for o in all:
		if o == p:
			continue
		var way := o.at - p.at
		var len := way.length()
		var n := way / len
		var edge := (len * len + p.bonus - o.bonus) / (2.0 * len) - GAP  # p.at에서 가르는 줄까지
		poly = _cut(poly, p.at + n * edge, n)
	return poly


## 줄(at, 바깥 쪽 n)의 안쪽만 남긴다.
static func _cut(poly: PackedVector2Array, at: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a - at).dot(n)
		var db := (b - at).dot(n)
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out
