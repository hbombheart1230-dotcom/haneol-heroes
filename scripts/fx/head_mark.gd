class_name HeadMark
extends Node2D
## 머리 위 작은 표식 (HeadMarkData): 막힘 방패(GuardIcon)와 같은 크기·자리에 뜻마다 하나. 정예·중장·대장에게만, 한 번에 하나 (앞선 것이 이김).
## 막힘 방패가 떠 있으면 방패가 이긴다. 북·방울 표시(BufferMark)가 있으면 그 옆에. 그림만 — 판정은 건드리지 않는다. 그리기 한 번.
## 쓰는 법:  HeadMark.put(적, Kind.PAIR, 0.6)  정한 초 동안 · HeadMark.hold(적, Kind.BUGS, 참/거짓)  켜고 끔.
## 마디는 처음 쓸 때 하나 만들고, 보일 것이 없으면 스스로 사라진다.

## 앞선 것이 이긴다. WET·SLOW는 자리만 (HeadMarkData에 그림이 없으면 안 뜬다).
enum Kind { PICK, PAIR, HURT_MORE, BUGS, CUTS, WET, SLOW }

const NAME := &"HeadMark"
const PILE_KEEP := 0.35
## 방패 그림에 가는 금 (그림 몫, 위 → 아래).
const CRACK: Array[Vector2] = [Vector2(0.54, 0.0), Vector2(0.42, 0.24), Vector2(0.6, 0.42), Vector2(0.4, 0.62), Vector2(0.57, 0.8), Vector2(0.49, 1.0)]

var _e: Enemy
var _until := {}  # Kind → 끝나는 때 (now_sec, INF = 끌 때까지)
var _rule: BranchRuleCut  # CUTS: 지금 몇 개인지 읽는 규칙
var _kind := -1
var _n := 0  # 칼자국 수
var _full := false  # 칼자국이 한 번만 더 베면 터진다
var _a := 0.0
var _pop := 0.0
var _t := 0.0
var _ms := -1


static func eligible(e: Enemy) -> bool:
	return shown(e) and big(e.data)


static func shown(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.data != null and e.is_inside_tree() and e.health != null and not e.health.is_dead() \
			and not GameTime.clock.is_valid()


## 정예·중장·중간 우두머리·대장 (졸병 아님).
static func big(d: EnemyData) -> bool:
	return d.is_boss or d.boss_feel != null or d.super_armor or TierLookData.tier(d) >= 1


static func of(e: Enemy) -> HeadMark:
	return e.get_node_or_null(NodePath(NAME)) as HeadMark if e and is_instance_valid(e) else null


## secs초 동안 (이미 떠 있으면 더 긴 쪽). 달았으면 true.
static func put(e: Enemy, kind: Kind, secs: float) -> bool:
	return secs > 0.0 and _add_mark(e, kind, EnemyAttack.now_sec() + secs)


## 켜고 끔.
static func hold(e: Enemy, kind: Kind, on: bool) -> bool:
	if on:
		return _add_mark(e, kind, INF)
	var m := of(e)
	if m:
		m._until.erase(kind)
	return false


## 칼자국 (BranchCutLayer.note): 수는 규칙에서 읽는다. 맡았으면 true → 예전 줄은 그 적에게 안 그린다.
static func cuts(e: Enemy, rule: BranchRuleCut) -> bool:
	if not _add_mark(e, Kind.CUTS, INF):
		return false
	of(e)._rule = rule
	return true


## 사임당 벌레가 가장 많이 쌓인 적과 그 수 (CritterPile.on_stack, 0.1초마다): 문턱을 넘은 동안만. 소식이 끊기면 (벌레가 떠남·터짐·다른 적으로) 스스로 꺼진다.
static func on_pile(e: Enemy, n: int) -> void:
	var r := CritterPile.rule()
	if e and r and n >= r.pile_need:
		put(e, Kind.BUGS, PILE_KEEP)


static func _add_mark(e: Enemy, kind: Kind, till: float) -> bool:
	if not (eligible(e) or (kind == Kind.PICK and shown(e))) or art(kind) == null:  # 찍어 고름은 졸병에게도
		return false
	var m := of(e)
	if m == null:
		m = HeadMark.new()
		m.name = NAME
		m._e = e
		m.z_index = 6
		m.visible = false
		e.add_child(m)
	m._until[kind] = maxf(float(m._until.get(kind, -INF)), till)
	return true


static func art(kind: Kind) -> Texture2D:
	var d := HeadMarkData.get_default()
	match kind:
		Kind.HURT_MORE:
			return GuardIconData.get_default().texture
		Kind.BUGS:
			return d.bug_tex
		Kind.CUTS:
			return d.cut_tex
		Kind.PAIR, Kind.PICK:
			return d.pair_tex
		Kind.WET:
			return d.wet_tex
	return d.slow_tex


## 지금 보일 것 (순수): 살아 있는 것 가운데 가장 앞선 것, 없으면 -1.
static func pick(until: Dictionary, now: float) -> int:
	var best := -1
	for k: int in until:
		if float(until[k]) > now and (best < 0 or k < best):
			best = k
	return best


func _process(_delta: float) -> void:
	if not is_instance_valid(_e):
		return
	var g := GuardIconData.get_default()
	var ms := Time.get_ticks_msec()
	var dt := clampf((ms - _ms) / 1000.0, 0.0, 0.1) if _ms >= 0 else 0.0  # 실제 시간 (막힘 방패와 같게)
	_ms = ms
	_t += dt
	if _until.has(Kind.CUTS):
		_read_cuts()
	var k := pick(_until, EnemyAttack.now_sec())
	var gone := _e.health == null or _e.health.is_dead() or _e.has_meta(EnemyDeathPose.META)
	if gone or (k < 0 and _a <= 0.0):
		queue_free()
		return
	if k >= 0 and k != _kind:
		_kind = k
		_pop = HeadMarkData.get_default().pop_time
		queue_redraw()
	var shield := GuardIcon.of(_e)
	var hide_it := k < 0 or EnemyLeap.is_hidden(_e) or (shield != null and shield.visible and k != Kind.PICK)  # 찍어 고름은 방패 옆에
	_a = move_toward(_a, 0.0 if hide_it else 1.0, dt / maxf(g.fade_time, 0.01))
	if k < 0:
		_a = maxf(_a, 0.0)
	_pop = maxf(_pop - dt, 0.0)
	visible = _a > 0.01
	if visible:
		_place(g)


func _read_cuts() -> void:
	var n := _rule.count(_e) if _rule else 0
	if n <= 0:
		_until.erase(Kind.CUTS)
		return
	var full := n >= _rule.need_of(_e) - 1
	if n != _n or full != _full:
		if n > _n:
			_pop = maxf(_pop, HeadMarkData.get_default().pop_time * 0.7)
		_n = n
		_full = full
		queue_redraw()


## 막힘 방패와 같은 자리 (GuardIcon.spot). 북 표시가 있으면 오른쪽으로 한 칸.
func _place(g: GuardIconData) -> void:
	var d := HeadMarkData.get_default()
	var inv := Vector2.ONE / _e.global_scale.abs().max(Vector2(0.01, 0.01))
	var off := GuardIcon.spot(_e, g)
	if (BufferMark.of(_e) and BufferMark.of(_e).visible) or (GuardIcon.of(_e) and GuardIcon.of(_e).visible):
		off.x += g.size_px * 1.15
	var s := 1.0 + (d.pop_scale - 1.0) * _pop / maxf(d.pop_time, 0.01)
	var wave := sin(_t * TAU * d.beat_hz)
	if _kind == Kind.HURT_MORE or (_kind == Kind.CUTS and _full):
		s *= 1.0 + d.beat * wave
	scale = Vector2(s * (0.72 + 0.28 * absf(cos(_t * TAU * d.beat_hz * 0.75))) if _kind == Kind.BUGS else s, s) * inv  # 나비는 날갯짓
	position = off * inv
	modulate.a = g.alpha * _a


func _draw() -> void:
	if _kind < 0:
		return
	var tex := art(_kind as Kind)
	if tex == null:
		return
	var d := HeadMarkData.get_default()
	var px := GuardIconData.get_default().size_px
	var b := Quads.new()
	match _kind:
		Kind.HURT_MORE:
			_cracked(b, px, d)
		Kind.CUTS:
			for i in _n:
				var at := Vector2((i - (_n - 1) * 0.5) * d.cut_gap * px, 0)
				b.stroke(at, d.cut_size * px, -1.05, d.ink, 1.5)
				b.stroke(at, d.cut_size * px, -1.05, d.cut_ready if _full else d.cut_color)
		Kind.PAIR:  # 마주 기댄 두 획: 둘이 한패
			for side: float in [-1.0, 1.0]:
				var at := Vector2(side * px * 0.2, 0)
				b.stroke(at, Vector2(px * 0.95, px * 0.34), -PI * 0.5 + side * 0.42, d.ink, 1.75)
				b.stroke(at, Vector2(px * 0.95, px * 0.34), -PI * 0.5 + side * 0.42, d.pair_color)
		Kind.PICK:  # 아래로 모이는 두 획: 이 적
			for n in 4:
				var side := -1.0 if n % 2 == 0 else 1.0
				b.stroke(Vector2(side * px * 0.24, 0), Vector2(px * 0.95, px * 0.38), PI * 0.5 + side * 0.75, d.ink if n < 2 else d.pick_color, 1.75 if n < 2 else 1.0)
		_:
			b.stroke(Vector2.ZERO, Vector2(px, px) * (1.15 if _kind == Kind.BUGS else 1.0), 0.0, Color.WHITE)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(b.pts.size())), b.pts, b.cols, b.uvs,
		PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 막힘 방패를 금을 따라 두 쪽으로: 왼쪽은 그대로 기울고 오른쪽은 벌어지며 처진다.
func _cracked(b: Quads, px: float, d: HeadMarkData) -> void:
	for n in 4:  # 먹 테 두 쪽 → 금빛 두 쪽 (모래 바닥에 묻히지 않게)
		var side := -1.0 if n % 2 == 0 else 1.0
		var fat := 1.2 if n < 2 else 1.0
		var col := d.ink if n < 2 else d.hurt_color
		var rim := 0.0 if side < 0.0 else 1.0
		var move := Transform2D(side * 0.1, Vector2(side * d.hurt_gap, 0.04 if side > 0.0 else -0.01) * px)
		for i in CRACK.size() - 1:
			var q: Array[Vector2] = [Vector2(rim, CRACK[i].y), CRACK[i], CRACK[i + 1], Vector2(rim, CRACK[i + 1].y)]
			b.quad(q, q.map(func(u: Vector2) -> Vector2: return move * ((u - Vector2(0.5, 0.5)) * px * fat)), col)


## 네모 묶음 하나 = 그리기 하나.
class Quads:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()

	func quad(uv: Array, at: Array, c: Color) -> void:
		for i: int in [0, 1, 2, 0, 2, 3]:
			pts.append(at[i])
			uvs.append(uv[i])
			cols.append(c)

	## 가운데 at, 크기 (길이, 굵기), 돌린 각. fat = 굵기 배 (먹 테).
	func stroke(at: Vector2, size: Vector2, ang: float, c: Color, fat: float = 1.0) -> void:
		var h := Vector2(size.x * (1.0 + (fat - 1.0) * 0.25), size.y * fat) * 0.5
		var uv: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]
		quad(uv, uv.map(func(u: Vector2) -> Vector2: return at + ((u * 2.0 - Vector2.ONE) * h).rotated(ang)), c)
