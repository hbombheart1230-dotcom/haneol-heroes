class_name SnowBalls
extends RefCounted
## 눈덩이·가루·땅 그늘을 한 그물로 모아 한 번에 그린다 (shaders/snow_ball.gdshader). 튀고 피어오르는 것은 Bit로 맡기면 제 손으로 움직이다 사라진다.

enum Kind { BALL, PUFF, SHADE }

const SHADER := preload("res://shaders/snow_ball.gdshader")
const MASS := preload("res://shaders/snow_mass.gdshader")
const BITS := 120  # 한꺼번에 살아 있는 수의 끝

var bits: Array[Bit] = []
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


class Bit:
	extends RefCounted
	var kind := Kind.BALL
	var at := Vector2.ZERO
	var vel := Vector2.ZERO
	var fall := 0.0  # 아래로 당기는 힘 px/s²
	var drag := 0.0
	var r := 20.0
	var grow := 0.0  # 사는 동안 커지는 몫
	var life := 0.6
	var t := 0.0
	var spin := 0.0  # 초당 바퀴
	var seed := 0.0


func toss(kind: Kind, at: Vector2, vel: Vector2, r: float, life: float, fall: float = 0.0, drag: float = 0.0, grow: float = 0.0) -> Bit:
	if bits.size() >= BITS:
		return null
	var b := Bit.new()
	b.kind = kind
	b.at = at
	b.vel = vel
	b.r = r
	b.life = life
	b.fall = fall
	b.drag = drag
	b.grow = grow
	b.spin = VfxRng.range_f(-1.4, 1.4) if kind == Kind.BALL else 0.0
	b.seed = VfxRng.f()
	bits.append(b)
	return b


func step(delta: float) -> void:
	for b in bits:
		b.t += delta
		b.vel = b.vel * maxf(1.0 - b.drag * delta, 0.0) + Vector2(0, b.fall * delta)
		b.at += b.vel * delta
	bits = bits.filter(func(b: Bit) -> bool: return b.t < b.life)


## dir 쪽으로 far px에 그은 줄을 아무것도 넘지 않게 (살 곳에 눈이 떨어지면 거짓말이 된다).
func fence(c: Vector2, dir: Vector2, far: float) -> void:
	for b in bits:
		var over := (b.at - c).dot(dir) + b.r * (1.0 + b.grow) - far
		if over > 0.0:
			b.at -= dir * over
			b.vel -= dir * maxf(b.vel.dot(dir), 0.0)


func add(kind: Kind, at: Vector2, r: float, turn: float, seed: float, bright: float = 0.0, left: float = 1.0, squash: float = 1.0) -> void:
	if left <= 0.0 or r < 1.0:
		return
	var n := _pts.size()
	var h := r * squash
	_pts.append_array([at + Vector2(-r, -h), at + Vector2(r, -h), at + Vector2(r, h), at + Vector2(-r, h)])
	var u := 2.0 * kind
	_uvs.append_array([Vector2(u, 0), Vector2(u + 1.0, 0), Vector2(u + 1.0, 1), Vector2(u, 1)])
	var c := Color(fposmod(turn, 1.0), seed, bright, left)
	_cols.append_array([c, c, c, c])
	_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func add_bits(kind: Kind, bright: float = 0.0) -> void:
	for b in bits:
		if b.kind != kind:
			continue
		var k := b.t / b.life
		var left := 1.0 - k if kind == Kind.PUFF else 1.0
		add(kind, b.at, b.r * (1.0 + b.grow * k) * (minf(b.t / 0.05, 1.0) if kind == Kind.PUFF else 1.0 - smoothstep(0.6, 1.0, k)), b.spin * b.t, b.seed, bright, left)


func flush(node: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(node.get_canvas_item(), _idx, _pts, _cols, _uvs)
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()
