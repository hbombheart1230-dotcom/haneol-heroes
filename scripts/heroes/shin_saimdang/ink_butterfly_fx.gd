class_name InkButterflyFx
extends Node2D
## 짝패 '먹에서 난 나비' (32, 메인 12-26): 땅에 번진 먹이 지나간 길을 접는 금으로 삼아 반으로 접혀 일어서고 (데칼코마니), 다시 펴질 때는 날개다. 큰 나비 한 마리가 떼 위를 한 번 쓸고 결을 따라 갈라져 먹으로 흩어진다.
## 날개 넷은 한 그물 (피어난 그림의 몰골 셰이더 sa_bloom에 먹빛): 그물의 점마다 '번진 먹의 자리'와 '날개의 자리'를 두고, 접혀 있는 동안 옮긴다. 새 그림 없음.
## 접히는 동안은 몸 아래 층, 떠오르면 적 위. 영웅과 대장·중장의 몸은 덮지 않는다 (스친 획만 0.3초 대장 위에도. 그 뒤로 지나가는 것처럼 비운다).

const SHUT := 0.15     ## 먹이 다 접힌 초
const HOLD := 0.06     ## 날개를 맞대고 서 있는 초
const CLOSED := 0.14   ## 맞댄 날개가 벌어진 몫 (0이면 실처럼 가늘어진다)
const LIFT := 0.4      ## 날개가 되어 떠나는 초 (여기부터 길을 난다)
const FLY := 0.46
const FADE := 0.3
const HIGH := 62.0     ## 나는 높이 px
const SIZE := 158.0    ## 날개 하나의 길이 px
## 날개 [머리 쪽에서 벌어진 각, 길이, 휨, 너비]: 앞날개, 뒷날개. 반대쪽은 거울.
const WINGS: Array[Vector4] = [Vector4(1.0, 1.0, 0.1, 1.2), Vector4(2.2, 0.74, -0.05, 1.32)]
const ROWS := 9
const COLS := 6
const POOL := 135.0     ## 번진 먹의 옆 폭 px
const WET: Array[Color] = [Color(0.13, 0.06, 0.19), Color(0.17, 0.09, 0.25), Color(0.25, 0.16, 0.34), Color(0.1, 0.05, 0.15)]    ## 땅의 먹 [밑동, 가운데, 끝, 고인 가장자리]
const DRY: Array[Color] = [Color(0.2, 0.09, 0.32), Color(0.82, 0.66, 0.98), Color(0.15, 0.06, 0.24), Color(0.13, 0.05, 0.2)]  ## 날개: 짙은 밑동, 맑은 보라, 먹으로 두른 끝
const TRIM := Color(0.93, 0.88, 0.84, 0.95)  ## 날개 가장자리의 가는 한지빛 (노량 바닥에 묻히지 않게, 38)
const HERO := Rect2(0, -64, 46, 82)  ## 영웅 몸 [가운데, 반 크기]
const NAMES: Array[StringName] = [&"deep", &"mid", &"paper", &"pool"]
const MARK := 0.3
const TELL := 0.5       ## 대장이 치는 예고 동안 그 몸 위 획의 진하기 몫 (몸짓이 예고라서)
const CUT := 0.07       ## 스친 획이 다 그어지는 초
const TRAIL := 34.0     ## 날개 끝이 끄는 획의 굵기 px
const STROKES := 4     ## 획을 긋는 졸병 수 (맞는 차례)

var _t := 0.0
var _way: PackedVector2Array  ## 나는 길 (이 노드 기준)
var _axis := 0.0              ## 접는 금의 각
var _long := 200.0
var _marks: Array[Dictionary] = []
var _left := STROKES
var _spray: PackedVector2Array  ## 끝에서 앞으로 뿌려지는 먹 획 (나는 쪽이 +x)
var _hero: Player             ## 늘 나비 위에 보인다
var _big: Array[WeakRef] = []
var _mat: ShaderMaterial
var _shade: Node2D  ## 땅의 그림자 (몸 아래)
var _ink: Node2D    ## 접히는 먹 (몸 아래)
var _wing: Node2D   ## 나는 날개
var _body: Node2D
var _cut: Node2D     ## 날개 끝이 끄는 획과 스친 획: 날개 위에 (밑에 깔리면 스치는 순간이 안 보인다)


## line = 먹이 번진 길, way = 나는 길 (모두 세계 자리).
static func start(ctx: SkillContext, line: PackedVector2Array, way: PackedVector2Array) -> InkButterflyFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := InkButterflyFx.new()
	n.z_index = 6
	n._hero = ctx.player
	for p in way:
		n._way.append(p - way[0])
	var go := (way[1] - way[0]).angle()
	n._axis = (line[1] - line[0]).angle()
	if absf(angle_difference(n._axis, go)) > PI * 0.5:  # 머리는 날아갈 쪽
		n._axis += PI
	n._long = clampf(line[0].distance_to(line[1]) + POOL, 260.0, 420.0)
	for e in ctx.enemies_in_radius(way[0], 700.0):
		if StrongestFoe.rank(e) >= 2:
			n._big.append(weakref(e))
	ctx.add_to_world(n, way[0])
	for i in 7:
		n._spray.append(Vector2.from_angle((i - 3) * 0.3 + VfxRng.range_f(-0.12, 0.12)) * VfxRng.range_f(90.0, 175.0))
	n._mat = ShaderMaterial.new()
	n._mat.shader = ScrollBloomFx.BLOOM
	n._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	n._shade = n._layer(n, n._paint_shade)
	SaBrushBatch.under(n._shade)
	SaBrushBatch.above_pools(n)
	n._ink = n._layer(n._shade, func() -> void: n._paint_wings(n._ink, n._t < SHUT * 0.6))
	n._wing = n._layer(n, func() -> void: n._paint_wings(n._wing, n._t >= SHUT * 0.6))
	n._ink.material = n._mat
	n._wing.material = n._mat
	n._body = n._layer(n, n._paint_body)
	n._cut = n._layer(n, n._paint_cuts)
	return n


func _layer(to: Node, paint: Callable) -> Node2D:
	var c := Node2D.new()
	to.add_child(c)
	c.draw.connect(paint)
	return c


## 나비가 친 적: 나는 쪽으로 날개가 스치고 간 갈라진 붓 획 하나 (대장급과 처음 넷만).
func mark(en: Enemy) -> void:
	var big := StrongestFoe.rank(en) >= 2
	if not big:
		_left -= 1
	if big or _left >= 0:
		_marks.append({"at": en.global_position - global_position + Vector2(0, -26), "t": _t, "dir": Vector2.from_angle(_face() + VfxRng.range_f(-0.25, 0.25)), "size": 190.0 if big else VfxRng.range_f(115.0, 145.0), "bend": 0.2 if _marks.size() % 2 == 0 else -0.2,
			"boss": weakref(en) if big else null, "dim": TELL if big and _telling(en) else 1.0})


static func _telling(e: Enemy) -> bool:
	return e.attack != null and e.attack.state == EnemyAttack.State.WINDUP


## 획의 진하기 몫 한 걸음: 예고 동안 TELL로, 아니면 1로 (0.05초에 걸쳐). boss = 졸병이면 null.
static func dim_step(now: float, boss: WeakRef, delta: float) -> float:
	var e: Enemy = boss.get_ref() as Enemy if boss else null
	return move_toward(now, TELL if e and _telling(e) else 1.0, delta * 10.0)


func life() -> float:
	return LIFT + FLY + FADE


func _process(delta: float) -> void:
	_t += delta
	if _t >= life():
		queue_free()
	for m in _marks:
		m["dim"] = dim_step(m["dim"], m["boss"], delta)
	var k := smoothstep(SHUT * 0.7, LIFT, _t)  # 접힌 먹에 빛깔이 돈다
	for i in NAMES.size():
		_mat.set_shader_parameter(NAMES[i], WET[i].lerp(DRY[i], k))
	_mat.set_shader_parameter(&"trim", Color(TRIM, TRIM.a * smoothstep(SHUT * 0.2, SHUT * 0.8, _t)))  # 접혀 서는 어두운 먹일 때부터
	for c: Node2D in [self, _shade, _ink, _wing, _body, _cut]:
		c.queue_redraw()


## 길의 어디까지 날았나 0~1 (떠날 때 조금 머물고 끝에서 풀린다).
func _far() -> float:
	return clampf((_t - LIFT) / FLY, 0.0, 1.0)


func _spot() -> Vector2:
	return SaBrushBatch.along(_way, _far()) + _tangent() * 24.0 * maxf(_t - LIFT - FLY, 0.0) / FADE


func _tangent() -> Vector2:
	return (SaBrushBatch.along(_way, minf(_far() + 0.05, 1.0)) - SaBrushBatch.along(_way, maxf(_far() - 0.05, 0.0))).normalized()


func _face() -> float:
	return lerp_angle(_axis, _tangent().angle(), smoothstep(SHUT, LIFT + 0.08, _t))


func _high() -> float:
	return HIGH * smoothstep(SHUT * 0.6, LIFT, _t)


func gone() -> float:
	return clampf((_t - LIFT - FLY + 0.04) / FADE, 0.0, 1.0)


## 날개가 펴진 몫: 1 = 땅에 펴짐, 0 = 접힘. 접혔다가 활짝 펴지고, 나는 동안 두 번 친다. 순수 계산.
static func spread_at(t: float) -> float:
	if t < SHUT:
		return 1.0 - (1.0 - CLOSED) * pow(t / SHUT, 1.3)
	if t < SHUT + HOLD:
		return CLOSED
	if t < LIFT:
		var k := (t - SHUT - HOLD) / (LIFT - SHUT - HOLD) - 1.0
		return CLOSED + (1.0 - CLOSED) * (1.0 + 2.2 * k * k * k + 1.2 * k * k)  # 살짝 넘치게 펴진다
	return 0.72 + 0.28 * cos((t - LIFT) / FLY * TAU * 1.5)


## 그물 점의 자리 (금 = x축, 머리 = +x): m = 0 땅의 먹 → 1 날개. 순수 계산.
static func point_at(wing: int, s: float, w: float, m: float, long: float) -> Vector2:
	var out := ScrollBloomFx.petal_at(SIZE, WINGS[wing], s, w)
	if m >= 1.0:
		return out
	var x := ((0.25 if wing == 0 else -0.25) - w * 0.25) * long
	var edge := 0.78 + 0.16 * sin(x * 0.05 + 1.0) + 0.1 * sin(x * 0.11)
	return Vector2(x * (1.0 - 0.12 * s), s * POOL * edge * sqrt(maxf(1.0 - pow(x / long * 1.8, 2.0), 0.05))).lerp(out, m)


func _paint_wings(to: Node2D, mine: bool) -> void:
	if not mine or gone() >= 1.0:
		return
	var open := spread_at(_t)
	var up := sqrt(maxf(1.0 - minf(open, 1.0) * minf(open, 1.0), 0.0)) * 0.92  # 접힐수록 위로 선다
	var m := smoothstep(SHUT * 0.15, SHUT * 0.95, _t)  # 다 접혔을 때는 이미 맞댄 날개 꼴
	var turn := _face()
	var at := _spot() - Vector2(0, _high())
	var skip := _covers() if to == _wing else []
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var c := Color((i + 1) / 8.0, clampf(0.35 + _t / 0.09, 0.0, 1.0), gone())
		var base := pts.size()
		for y in ROWS + 1:
			for x in COLS + 1:
				var uv := Vector2(float(y) / ROWS, float(x) / COLS)
				var p := point_at(1 - i / 2, uv.x, uv.y * 2.0 - 1.0, m, _long)  # 뒷날개 먼저
				var q := at + Vector2(p.x, p.y * side * open).rotated(turn) - Vector2(0, absf(p.y) * up)
				c.a = _seen(q, skip)
				pts.append(q)
				uvs.append(uv)
				cols.append(c)
				if y < ROWS and x < COLS:
					var j := base + y * (COLS + 1) + x
					idx.append_array([j, j + 1, j + COLS + 1, j + 1, j + COLS + 2, j + COLS + 1])
	RenderingServer.canvas_item_add_triangle_array(to.get_canvas_item(), idx, pts, cols, uvs)


## 비울 자리 [가운데, 반 크기]: 영웅과 대장·중장의 몸.
func _covers() -> Array:
	var out := []
	if is_instance_valid(_hero):
		out.append([_hero.global_position - global_position + HERO.position, HERO.size])
	for w in _big:
		var e := w.get_ref() as Enemy
		if e and e.data:
			var tall := maxf(absf(e.data.sprite_offset.y) * EnemySprite.look(e), 40.0)
			out.append([e.global_position - global_position - Vector2(0, tall), Vector2(e.body_radius * e.size_mult * 1.25, tall * 1.1)])
	return out


static func _seen(at: Vector2, skip: Array) -> float:
	var a := 1.0
	for s: Array in skip:
		a = minf(a, smoothstep(0.85, 1.15, ((at - (s[0] as Vector2)) / (s[1] as Vector2)).length()))
	return a


## 붓 획 묶음에서 몸 자리의 점을 비운다 (from번째 점부터, all이 아니면 영웅 몸만).
func _spare(b: SaBrushBatch, from: int = 0, all: bool = true) -> void:
	if from >= b.pts.size():
		return
	var skip := _covers()
	if not all:
		skip = skip.slice(0, 1 if is_instance_valid(_hero) else 0)
	for i in range(from, b.pts.size()):
		b.cols[i].a *= _seen(b.pts[i], skip)


## 땅에 지는 그림자 (떠오른 뒤).
func _paint_shade() -> void:
	var a := 0.26 * smoothstep(SHUT, LIFT, _t) * (1.0 - gone())
	var b := SaBrushBatch.new()
	b.piece(_spot() + Vector2(0, 14), Vector2(SIZE * 1.9 * maxf(spread_at(_t), 0.4), SIZE * 0.72), 0.0, Color(SaBrushBatch.INK, a))
	b.flush(_shade, SaBrushBatch.SPLAT)


## 몸통과 더듬이: 접힌 금이 그대로 몸이 된다.
func _paint_body() -> void:
	var k := smoothstep(SHUT * 0.5, SHUT, _t)
	var a := k * (1.0 - gone())
	if a <= 0.01:
		return
	var turn := _face()
	var at := _spot() - Vector2(0, _high())
	var b := SaBrushBatch.new()
	var ink := Color(SaBrushBatch.INK, a)
	var spine := func(x: float, y: float) -> Vector2: return at + Vector2(x, y).rotated(turn) * SIZE
	ScrollBloomFx._slash(b, PackedVector2Array([spine.call(-0.42, 0.02), spine.call(-0.2, -0.01), spine.call(0.0, 0.0), spine.call(0.2, 0.0)]), SIZE * 0.13, ink, 0.0, 1.0)
	ScrollBloomFx._dab(b, spine.call(0.2, 0.0), turn, SIZE * 0.045, ink, 2)
	for side: float in [-1.0, 1.0]:
		b.ribbon(PackedVector2Array([spine.call(0.2, 0.02 * side), spine.call(0.36, 0.07 * side), spine.call(0.46, 0.19 * side)]), SIZE * 0.05, ink, 0.0, k)
	_spare(b)
	b.flush(_body, SaBrushBatch.STREAK)


## 날개 끝이 끌고 가는 붓 획 둘과, 스친 적 위의 획.
func _paint_cuts() -> void:
	var b := SaBrushBatch.new()
	var u := _far()
	if u > 0.0 and gone() < 1.0:
		var open := spread_at(_t)
		var up := sqrt(maxf(1.0 - minf(open, 1.0) * minf(open, 1.0), 0.0)) * 0.92
		var tip := point_at(0, 1.0, 0.0, 1.0, _long)  # 앞날개 끝: 날갯짓을 따라 (_paint_wings와 같은 셈)
		for side: float in [-1.0, 1.0]:
			var tail := PackedVector2Array()
			var off := Vector2(tip.x, tip.y * side * open).rotated(_face()) - Vector2(0, absf(tip.y) * up)
			for i in 7:
				tail.append(SaBrushBatch.along(_way, maxf(u - 0.42 * (1.0 - i / 6.0), 0.0)) + off * (0.7 + 0.3 * i / 6.0) - Vector2(0, HIGH))
			SaThreadFx.hairs(b, tail, TRAIL, func(x: float) -> float: return 0.25 + 0.75 * x, 0.0, 1.0, (1.0 - gone()) * smoothstep(0.0, 0.15, u))
	_spare(b)
	var first := b.pts.size()
	for m in _marks:
		var k := (_t - float(m["t"])) / MARK
		if k < 0.0 or k >= 1.0:
			continue
		var go: Vector2 = (m["dir"] as Vector2) * float(m["size"])
		var line := SaBrushBatch.arc((m["at"] as Vector2) - go * 0.55, (m["at"] as Vector2) + go * 0.6, float(m["bend"]), 10)
		SaThreadFx.hairs(b, line, float(m["size"]) * 0.3, func(x: float) -> float: return smoothstep(0.0, 0.2, x + 0.1) * (1.0 - 0.55 * x),
			clampf(k * 1.5 - 0.6, 0.0, 0.85), clampf((_t - float(m["t"])) / CUT, 0.15, 1.0), (1.0 - k * k * k) * float(m["dim"]))
	_spare(b, first, false)  # 스친 획은 대장 몸 위에도 (0.3초)
	b.flush(_cut, SaBrushBatch.LINE)


## 끝에서 나비가 날던 쪽으로 먹이 되어 뿌려진다.
func _draw() -> void:
	var end := gone()
	if end <= 0.0 or end >= 1.0:
		return
	var b := SaBrushBatch.new()
	var turn := _tangent().angle()
	var at := SaBrushBatch.along(_way, 1.0) - Vector2(0, HIGH)
	var u2 := 1.0 - pow(1.0 - end, 3.0)
	for i in _spray.size():
		var way := _spray[i].rotated(turn)
		var c := (SaBrushBatch.INK if i % 3 != 1 else SaBrushBatch.VIOLET)
		b.ribbon(SaBrushBatch.arc(at + way * 0.1, at + way, 0.16 if i % 2 == 0 else -0.16, 8), 20.0 + 9.0 * (i % 3), Color(c, 1.0 - end * end), clampf(end * 1.2 - 0.45, 0.0, 0.8), maxf(u2, 0.05))  # 마른 붓결
	_spare(b)
	b.flush(self, SaBrushBatch.STREAK)
