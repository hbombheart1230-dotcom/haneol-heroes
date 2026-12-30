class_name BandFront
extends RefCounted
## 띠(BossMark BAND)에서 움직이는 그림의 앞머리가 어느 자리에 언제 닿나 (38, 순수 셈). 그림의 셈을 그대로 옮긴 것이라 그림이 바뀌면 여기도 바꾼다:
## 물마루 TideBandFx(tide_band.gdshader) · 갈라지는 언 땅 RoadFx(road_crack.gdshader) · 차례로 디디는 말발굽 BossHitSteps.
## 띠 전체에 한꺼번에 나는 그림(붓 획·조각)은 앞머리가 없다 (of = null).

enum Way { ACROSS, ALONG, OUTWARD }

## 이보다 늦게 닿는 자리만 그림을 기다려 맞는다 (초).
const LATE := 0.08
## 물마루: 띠를 다 건너는 초, 처음·끝 자리 (폭의 몫), 느려지는 정도.
const TIDE_RUN := 0.34
const TIDE_AT := Vector2(0.12, 0.96)
const TIDE_EASE := 1.7

var way := Way.ALONG
var at := Vector2.ZERO  # 띠 가운데
var axis := Vector2.RIGHT  # 앞머리가 가는 쪽
var span := 1.0  # 그쪽으로 띠의 길이
var breadth := 1.0  # 그 옆으로
var run := 0.2
var head := 0.0  # 맞는 순간 이미 지난 초


## 이 표시가 터질 때 그려지는 그림의 앞머리. 움직이는 그림이 아니면 null (EnemyAttackFx.mark → BossHitFx.marked → BandMarkFx.fill과 같은 차례).
static func of(m: BossMark) -> BandFront:
	var d := m.data
	if d == null or d.shape != BossMarkData.Shape.BAND or not is_instance_valid(m.source) or m.band_len() <= 1.0 or d.fold_paper or d.fall or d.jaws:
		return null
	if d.hit:
		return tide(d.hit, m.global_position, m.dir, d.band_width, m.source.global_position) if d.hit.surge else null
	var fx := EnemyAttackFx._fx_of(m.source)
	if LaneBrush.takes(EliteBrush.of(m.source), d) or d.scatter_tex or d.band_fx or BandMarkFx.has_own(d, fx):
		return null
	var p := BandMarkFx.piece_of(fx)
	if p and p.hit:
		return steps(p.hit, m.global_position, m.dir, m.band_len(), d.band_width)
	if p and p.road and p.road.kind == RoadFxData.Kind.CRACK:
		return crack(p.road, m.global_position, m.dir, m.band_len(), d.band_width)
	return null


static func tide(h: BossHitData, pos: Vector2, dir: Vector2, width: float, from: Vector2) -> BandFront:
	var f := BandFront.new()
	f.way = Way.ACROSS
	f.at = pos
	var x := dir.normalized()
	f.axis = -x.orthogonal() if (from - pos).dot(x.orthogonal()) > 0.0 else x.orthogonal()
	f.span = width
	f.run = TIDE_RUN
	f.head = h.surge_from
	return f


static func steps(h: BossHitData, pos: Vector2, dir: Vector2, length: float, width: float) -> BandFront:
	var f := BandFront.new()
	f.at = pos
	f.axis = dir.normalized()
	f.span = length
	f.breadth = width
	f.run = h.run_time
	f.head = BossHitFx.EARLY
	return f


static func crack(r: RoadFxData, pos: Vector2, dir: Vector2, length: float, width: float) -> BandFront:
	var l := BandMarkFx.road_line(pos, dir, length, width)
	var f := BandFront.new()
	f.at = pos
	f.axis = l["aim"]
	f.span = l["len"]
	f.breadth = l["w"]
	f.run = r.run
	f.head = RoadFx.START
	if f.breadth > 150.0 and f.breadth > f.span * 0.5:  # 넓은 띠: 가운데에서 깨져 퍼진다
		f.way = Way.OUTWARD
		f.run *= 0.9
	return f


## 터진 뒤 몇 초에 반지름 r의 몸이 p에서 앞머리에 닿나 (0 = 터지는 순간).
func lag(p: Vector2, r: float = 0.0) -> float:
	var off := p - at
	var u := (off.dot(axis) - r) / span + 0.5
	if way == Way.OUTWARD:
		u = maxf(absf(off.dot(axis)) - r, 0.0) / (span * 0.5)
		u = maxf(u, maxf(absf(off.dot(axis.orthogonal())) - r, 0.0) / (breadth * 0.5))
	u = clampf(u, 0.0, 1.0)
	if way == Way.ACROSS:
		u = 1.0 - pow(1.0 - clampf(inverse_lerp(TIDE_AT.x, TIDE_AT.y, u), 0.0, 1.0), 1.0 / TIDE_EASE)
	return maxf(run * u - head, 0.0)


## 터진 뒤 t초에 앞머리가 지난 몫 (0~1, 남은 붉은 띠). 가운데에서 퍼지는 것은 띠를 통째로 남긴다 (0).
func gone(t: float) -> float:
	var k := clampf((t + head) / maxf(run, 0.001), 0.0, 1.0)
	match way:
		Way.ACROSS:
			return lerpf(TIDE_AT.x, TIDE_AT.y, 1.0 - pow(1.0 - k, TIDE_EASE))
		Way.ALONG:
			return k
	return 0.0


## 그림이 다 지나가는 초.
func total() -> float:
	return maxf(run - head, 0.0)
