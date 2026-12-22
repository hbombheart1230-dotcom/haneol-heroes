class_name BandScatterFx
extends Node2D
## 맞는 띠를 따라 흩날리는 조각 (12-22 죽림공 덮치기 양옆 띠: 네모 띠가 맞는데 잎 고리로 터져 예고와 안 맞았다).
## 조각은 띠 시작 → 끝으로 차례로 일어 결 방향으로 날다 옅어진다. 날아간 끝까지 띠 안. 같은 그림이라 그리기 호출 하나.
## 겉모습만 (판정·예고 그대로). 난수는 VfxRng (시뮬 결정성).

const DRIFT := 130.0
const LIFE := Vector2(0.32, 0.5)
## 띠 끝까지 일어나는 데 걸리는 시간(초).
const WAVE := 0.1
## 맞는 순간 이미 일어난 몫(초): 피해와 그림이 같은 칸에 보이게 (0이면 첫 칸이 비었다).
const HEAD := 0.07

var tex: Texture2D
var _size := Vector2(60, 30)
var _t := 0.0
## 다 끝나는 때(초), 그림을 통째로 돌리는 각 (머리가 왼쪽인 조각).
var _over := WAVE + LIFE.y
var _turn := 0.0
## {at, from, to, size, rot, spin, life}
var _bits: Array[Dictionary] = []


## 조각 자리 (순수, 시험용): 띠 가운데 = 원점, 긴 쪽 = +x. 칸을 나눠 고르게 채우고 조금씩 흩뜨린다.
## edge = 띠 가장자리에서 띄울 px (0 = 조각 길이의 반), turn = 처음 도는 각 범위(rad, PI면 아무 쪽이나).
static func bits(length: float, width: float, n: int, size: Vector2, edge: float = 0.0, turn: float = 0.4) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if n <= 0 or length <= size.x or width <= size.x:
		return out
	var pad := edge if edge > 0.0 else size.x * 0.5  # 돌아가도 띠 밖으로 안 나가게 (조각은 길쭉해 대각선까지 안 봐도 됨 — 넓게 잡으면 가운데로 뭉쳤다)
	var room := Vector2(maxf(length - pad * 2.0, 1.0), maxf(width - pad * 2.0, 1.0))
	var rows := maxi(roundi(sqrt(n * room.y / room.x)), 1)
	var cols := ceili(float(n) / rows)
	var drift := minf(DRIFT, room.x * 0.25)  # 날아갈 자리를 남기고 시작한다 (다 띠 끝까지 가면 한 줄로 쌓여 용수철처럼 보였다)
	for i in n:
		var u := (float(i / rows) + VfxRng.f()) / cols
		var v := (float(i % rows) + VfxRng.range_f(0.15, 0.85)) / rows
		var from := Vector2(-room.x * 0.5 + u * (room.x - drift), (v - 0.5) * room.y)
		var to := Vector2(from.x + drift * VfxRng.range_f(0.6, 1.0),
			clampf(from.y + VfxRng.range_f(-18.0, 18.0), -room.y * 0.5, room.y * 0.5))
		out.append({"at": u * WAVE, "from": from, "to": to, "size": VfxRng.range_f(0.7, 1.0), "rot": VfxRng.range_f(-turn, turn),
			"spin": VfxRng.range_f(-0.8, 0.8), "life": VfxRng.range_f(LIFE.x, LIFE.y)})
	return out


## 한 줄 띠: 시작 끝(-x)에서 다른 끝(+x)으로 훑고 지나간다. 앞이 닿는 순간 일어 앞으로 조금 쏠려 가며 곧 옅어진다. size = 띠 폭에 맞춘 크기.
static func lane_bits(length: float, width: float, n: int, size: Vector2, r: BandFillRules) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if n <= 0 or length <= size.x:
		return out
	var half_y := maxf(width * 0.5 - size.y * 0.5, 0.0)
	var row := VfxRng.f()
	var room := length - size.x
	var drift := minf(r.lane_drift, room * 0.25)
	for i in n:
		var u := (i + VfxRng.f()) / n
		row = fposmod(row + 0.618, 1.0)  # 폭을 고루 쓴다 (막 뽑으면 가운데 한 줄 밧줄처럼 뭉쳤다)
		var y := half_y * (row * 2.0 - 1.0)
		var from := Vector2(-room * 0.5 + u * (room - drift), y)
		out.append({"at": u * r.lane_sweep, "from": from, "to": from + Vector2(drift * VfxRng.range_f(0.6, 1.0), 0.0), "size": VfxRng.range_f(0.75, 1.0),
			"rot": VfxRng.range_f(-0.06, 0.06), "spin": 0.0, "life": VfxRng.range_f(r.lane_life.x, r.lane_life.y)})
	return out


## 한 줄 띠에 맞춘 크기: 높이가 띠 폭의 0.6배를 안 넘게.
static func lane_size(size: Vector2, width: float) -> Vector2:
	return size * minf(1.0, width * 0.6 / maxf(size.y, 1.0))


## 살아 있는 조각 수 (한 화면 상한 BandFillRules.cap).
static var alive := 0


## 공용 조각으로 띠를 채운다: 네모 띠는 고르게, 한 줄 띠는 쏜 적이 있는 쪽 끝에서부터 훑고 지나간다.
static func fill(piece: BandPieceData, source: Enemy, pos: Vector2, dir: Vector2, length: float, width: float) -> BandScatterFx:
	var f := Feedback.instance
	if f == null or f.fx == null or piece == null or piece.tex == null or length <= 1.0:
		return null
	var r := BandFillRules.it()
	var tier := TierLookData.tier(source.data) if is_instance_valid(source) else 1
	var n := mini(r.count_for(piece, length, width, tier), maxi(r.cap - alive, r.least))
	var fx := BandScatterFx.new()
	fx.tex = piece.tex
	if r.is_lane(length, width):
		if is_instance_valid(source) and (source.global_position - pos).dot(dir) > 0.0:
			dir = -dir
		fx._size = lane_size(piece.size, width)
		fx._bits = lane_bits(length, width, n, fx._size, r)
		fx._t = r.lane_sweep * r.lane_head_start
		fx._over = r.lane_sweep + r.lane_life.y
		fx._turn = PI if piece.head_left else 0.0
	else:
		var k := minf(1.0, length / (piece.size.x * r.short_k))  # 짧은 띠는 조각을 줄이고 더 많이 (그대로면 가운데 한 줄만 참)
		fx._size = piece.size * k
		fx._bits = bits(length, width, roundi(n / k), fx._size, piece.edge * k, piece.turn)
	fx._put(f, pos, dir)
	return fx


static func play(m: BossMarkData, pos: Vector2, dir: Vector2, length: float) -> BandScatterFx:
	var f := Feedback.instance
	if f == null or f.fx == null or m == null or m.scatter_tex == null:
		return null
	var fx := BandScatterFx.new()
	fx.tex = m.scatter_tex
	fx._size = m.scatter_size
	fx._bits = bits(length, m.band_width, m.scatter_count, m.scatter_size, m.scatter_edge, m.scatter_turn)
	fx._put(f, pos, dir)
	return fx


func _put(f: Feedback, pos: Vector2, dir: Vector2) -> void:
	rotation = dir.angle()
	_t = maxf(_t, HEAD)
	z_as_relative = false
	z_index = f.feel.skill_art_z  # 영웅·적 아래
	f.fx.add_child(self)
	global_position = pos


func _enter_tree() -> void:
	alive += _bits.size()


func _exit_tree() -> void:
	alive -= _bits.size()


func _process(delta: float) -> void:
	_t += delta
	if _t >= _over:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var k := (_t - float(b["at"])) / float(b["life"])
		if k <= 0.0 or k >= 1.0:
			continue
		var go := 1.0 - pow(1.0 - k, 2.0)
		var s: Vector2 = _size * float(b["size"]) * lerpf(1.0, 0.75, k)
		draw_set_transform((b["from"] as Vector2).lerp(b["to"], go), _turn + float(b["rot"]) + float(b["spin"]) * go)
		draw_texture_rect(tex, Rect2(-s * 0.5, s), false, Color(1, 1, 1, minf(k * 8.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, k))))
	draw_set_transform(Vector2.ZERO)
