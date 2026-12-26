class_name BrokenGround
extends RefCounted
## 짝패 '무너지는 땅' (32)의 판 나누기: 갈라 놓은 땅(원)을 큰 판 다섯으로 나눠 세 박자로 솟긴다 (하나 → 둘 → 가장 큰 둘), 친 데서 먼 쪽으로.
## 그림(BrokenGroundFx)·판정(SynergyBrokenGround)·판에 실린 졸병의 그림(AirLook.ride)이 같은 것을 읽는다: 난수 없음. 순수 (시험).

const BEAT := 0.17   ## 박자 사이 (초)
const WAVE := BEAT * 2.0  ## 첫 박에서 마지막 박까지
const RISE := 0.09   ## 솟는 동안, 꼭대기에 머무는 동안, 꽂히는 동안 (초)
const STAND := 0.19
const DROP := 0.09
const UP := RISE + STAND  ## 판 위의 적이 맞는 동안
const DOWN_AT := WAVE + UP + DROP  ## 마지막 판이 땅에 꽂히는 때
const HIGH: Array[float] = [95.0, 135.0, 195.0]  ## 박자마다 솟는 높이 (px)
const LAST := 0.12   ## 마지막 두 판을 더 크게 (판 가르기의 덤, 반지름² 배)
const REACH := 335.0 ## 판은 친 자리에서 여기까지 (기술을 낸 자리에서 340 안)
const LEAST := 60.0  ## 닿은 땅의 길이가 이보다 짧으면 안 솟는다 (px)
const GAP := 5.0     ## 판 사이 틈의 절반 (px)
const SIDES := 28
## 판 다섯의 자리 (나아가는 쪽 몫, 옆 몫)와 박자
const SPOTS: Array[Vector2] = [Vector2(-0.74, 0.0), Vector2(-0.22, -0.58), Vector2(-0.16, 0.58), Vector2(0.46, -0.42), Vector2(0.5, 0.42)]
const BEATS: Array[int] = [0, 1, 1, 2, 2]


## 판 하나.
class Plate extends RefCounted:
	var at: Vector2        ## 가운데 (땅 가운데에서의 px)
	var shape: PackedVector2Array
	var beat: int
	var when: float        ## 솟는 때 (초)
	var high: float        ## 솟는 높이 (px)
	var last := false
	var way: Vector2       ## 나아가는 쪽
	var size := 1.0
	var bonus := 0.0

	## 이 자리가 들리는 몫 (밀고 온 쪽이 더 높다).
	func tilt(v: Vector2) -> float:
		return clampf(0.76 - 0.24 * (v - at).dot(way) / size, 0.45, 1.0)

	## t초에 이 자리가 떠 있는 높이 (px).
	func lift(v: Vector2, t: float) -> float:
		return high * tilt(v) * BrokenGround.risen(t - when)


## 솟은 몫 (솟은 뒤 a초): 벌컥 솟아 머물다가 점점 빨리 꽂힌다. 셰이더의 risen과 같은 셈.
static func risen(a: float) -> float:
	if a <= 0.0:
		return 0.0
	var k := 1.0 - minf(a / RISE, 1.0)
	var d := clampf((a - UP) / DROP, 0.0, 1.0)
	return (1.0 - k * k * k) * (1.0 - d * d)


## reach = 갈라진 땅의 반지름, hero = 친 자리 (땅 가운데에서의 px, 땅 밖일 수 있다). 반환: 솟는 차례대로 (닿은 땅이 없으면 빈 것).
static func plan(reach: float, hero: Vector2) -> Array[Plate]:
	var out: Array[Plate] = []
	var way := -hero.normalized() if hero.length() > 30.0 else Vector2.UP  # 가운데서 치면 화면 위로: 솟은 판이 뇌진격의 금에서 벗어난다
	var end := minf(reach, REACH - hero.length())
	if end + reach < LEAST:
		return out
	var half := (end + reach) * 0.5
	var mid := way * (end - reach) * 0.5
	for i in SPOTS.size():
		var p := Plate.new()
		p.at = mid + way * SPOTS[i].x * half + way.orthogonal() * SPOTS[i].y * minf(reach, half * 1.3)
		p.beat = BEATS[i]
		p.when = BEAT * p.beat
		p.high = HIGH[p.beat]
		p.last = p.beat == 2
		p.way = way
		p.bonus = LAST * half * half if p.last else 0.0
		out.append(p)
	for p in out:
		p.shape = _shape(p, out, reach, hero)
		for v in p.shape:
			p.size = maxf(p.size, absf((v - p.at).dot(way)))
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


## 들쭉날쭉한 원을 340 줄로, 그리고 이웃 판과의 가운데 줄로 차례로 자른다.
static func _shape(p: Plate, all: Array[Plate], reach: float, hero: Vector2) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in SIDES:
		poly.append(Vector2.from_angle(TAU * i / SIDES) * reach * (0.93 + 0.05 * sin(i * 2.7) + 0.02 * sin(i * 5.1)))
	if hero.length() + reach > REACH:
		for i in SIDES:
			var n := Vector2.from_angle(TAU * i / SIDES)
			poly = _cut(poly, hero + n * REACH, n)
	for o in all:
		if o == p:
			continue
		var to := o.at - p.at
		var len := to.length()
		var n := to / len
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
