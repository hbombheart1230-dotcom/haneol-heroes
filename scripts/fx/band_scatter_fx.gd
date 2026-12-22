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
	_t = HEAD
	z_as_relative = false
	z_index = f.feel.skill_art_z  # 영웅·적 아래
	f.fx.add_child(self)
	global_position = pos


func _process(delta: float) -> void:
	_t += delta
	if _t >= WAVE + LIFE.y:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var k := (_t - float(b["at"])) / float(b["life"])
		if k <= 0.0 or k >= 1.0:
			continue
		var go := 1.0 - pow(1.0 - k, 2.0)
		var s: Vector2 = _size * float(b["size"]) * lerpf(1.0, 0.75, k)
		draw_set_transform((b["from"] as Vector2).lerp(b["to"], go), float(b["rot"]) + float(b["spin"]) * go)
		draw_texture_rect(tex, Rect2(-s * 0.5, s), false, Color(1, 1, 1, minf(k * 8.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, k))))
	draw_set_transform(Vector2.ZERO)
