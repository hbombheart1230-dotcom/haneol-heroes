class_name PilsalBambooFall
extends Node2D
## 죽림공 기꺾의 까닭 (사용자 12-23): 비스듬한 획 하나가 대숲을 가로질러 그어지고 (주인공), 벤 자리 위의 길고 가는 대나무 줄기 셋이
## 벤 선을 따라 미끄러져 넘어간다 — 하나만 대장 위에 걸치고 둘은 옆 바닥에. 묵죽처럼 붓 획으로만 그린다 (그림 조각 없음).
## 넘어감은 진짜 넘어지는 막대처럼: 밑을 축으로 서 있던 줄기가 바닥 쪽으로 점점 빨리 눕는다 (화면 = 위로 선 길이 + 바닥으로 누운 길이).
## 줄기는 뻣뻣한 베를레 줄(VerletRope, 구루시마 사슬과 같은 것): 넘어가며 끝이 뒤처져 휘고, 닿으면 튕겨 떨다 멎는다.
## 적 그림보다 뒤에 붙고(생성기 끝 자식) 영웅보다는 먼저 그려져 영웅을 안 가린다.

const LENGTHS: Array[float] = [390.0, 430.0, 350.0]
const TURNS: Array[float] = [0.0, 1.15, -1.25]  # 대장 쪽에서 벌어진 각 (첫 줄기만 대장 쪽)
const GAP := 0.07  # 줄기마다 닿는 때가 조금씩 다름 (대장 것이 마지막)
const FLAT := 0.62  # 바닥으로 누운 길이의 세로 눌림
const STAY := 1.5
const JOINTS := 7  # 마디 여섯
const STIFF := Vector2(0.95, 0.12)  # 곧은 자리로 당기는 힘: 밑동 → 끝 (작을수록 휘고 떨림)
const CLEAR := 95.0  # 옆 줄기 둘은 그의 몸에서 이만큼은 비켜 눕는다 (px)
const BOUNCE := 9.0  # 닿을 때 끝이 튀는 px
const STEP := 1.0 / 60.0
const INK := Color(0.05, 0.07, 0.04)
const GREEN := Color(0.6, 0.7, 0.4)  # 어두운 대밭 바닥에서도 뜨게
const SIDE := 135.0  # 대장 위 줄기는 벤 선을 따라 옆으로 이만큼 미끄러진 뒤 비스듬히 가로질러 덮친다
const PAPER := Color(0.97, 0.94, 0.86)

var boss: WeakRef
var base := Vector2.ZERO  # 벤 자리
var art_px := 248.0
var time := 0.65
var aim := Vector2.RIGHT
var over := Vector2.ZERO  # 대장이 밀려나 멎을 자리의 가슴 (첫 줄기가 이 위를 지난다)
var _t := 0.0
var _ropes: Array[VerletRope] = []
var _hit := [false, false, false]
var _debt := 0.0
var _turns: Array[float] = []


static func play(e: Enemy, cut: Vector2, px: float, secs: float, push: float = 0.0) -> void:
	if GameTime.clock.is_valid() or e == null or e.get_parent() == null:
		return
	var n := PilsalBambooFall.new()
	n.boss = weakref(e)
	n.base = cut
	n.art_px = px
	n.time = secs
	var to := e.global_position - cut
	n.aim = sideways(to)
	n.over = e.global_position + to.normalized() * push + Vector2(0, -e.body_radius * EnemySprite.look(e) * 0.35)
	e.get_parent().add_child(n)
	n.global_position = Vector2.ZERO


## 순수: 대장 쪽 방향. 거의 곧은 위·아래면 넘어가는 것이 안 보이니 옆으로 35도쯤 비낀다.
static func sideways(to: Vector2) -> Vector2:
	var d := to.normalized() if to.length_squared() > 1.0 else Vector2.RIGHT
	if absf(d.x) < 0.5:
		d = Vector2(0.55 * (1.0 if d.x >= 0.0 else -1.0), d.y).normalized()
	return d


## 순수: 넘어간 몫 (0 서 있음 → 1 누움). 처음엔 거의 안 움직이다 끝에 확 (넘어지는 막대).
static func tilt(t: float, secs: float) -> float:
	var k := clampf(t / maxf(secs, 0.01), 0.0, 1.0)
	return k * k * k


## 순수: 줄기 끝 자리 (밑에서). 위로 선 길이가 줄며 바닥 쪽으로 눕는다.
static func tip(dir: Vector2, length: float, k: float) -> Vector2:
	var a := k * PI * 0.5
	return Vector2(0, -length * cos(a)) + Vector2(dir.x, dir.y * FLAT) * length * sin(a)


## 대장의 층을 따라간다: 영웅 앞에 선 대장은 층이 높아져(HeroOcclusion) 줄기가 그 뒤로 숨었다. 같은 층이면 나중에 붙은 줄기가 위.
func _follow_layer() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e and is_instance_valid(e):
		z_index = e.z_index + (e.sprite.z_index if is_instance_valid(e.sprite) else 0)


func _process(delta: float) -> void:
	_follow_layer()
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP:  # 늘 같은 걸음으로 (프레임이 느려도 같은 휨)
		_debt -= STEP
		advance()
	if _t >= time + STAY:
		queue_free()
		return
	queue_redraw()


## 한 걸음 (1/60초): 줄기마다 곧은 막대 자리로 당기며 따라가게 한다.
func advance() -> void:
	_t += STEP
	for i in LENGTHS.size():
		var ends := rod(i)
		if _ropes.size() <= i:
			var fresh := VerletRope.new()
			fresh.gravity = Vector2.ZERO  # 넘어지는 빠르기는 tilt가 맡는다
			fresh.damping = 0.93
			fresh.reset(ends[0], ends[1], JOINTS)
			_ropes.append(fresh)
		var rope := _ropes[i]
		rope.set_length(ends[0].distance_to(ends[1]))
		rope.step(STEP, ends[0], ends[1])
		for k in JOINTS:
			var u := float(k) / (JOINTS - 1)
			rope.points[k] = rope.points[k].lerp(ends[0].lerp(ends[1], u), lerpf(STIFF.x, STIFF.y, u))
		if not _hit[i] and _t >= lands_at(i):
			_hit[i] = true
			for k in range(2, JOINTS):
				rope.push(k, Vector2(0, -BOUNCE * float(k) / (JOINTS - 1)))
			if Feedback.instance and i > 0:
				Feedback.instance.play(&"e_heavy", 0.0, 1.5)


## i번째 줄기가 닿는 때 (대장 것이 마지막).
func lands_at(i: int) -> float:
	return time - (0.0 if i == 0 else GAP * i)


## 옆 줄기가 눕는 각: 대장 몸에서 CLEAR 넘게 비킬 때까지 벌린다.
func turn_of(i: int) -> float:
	if _turns.is_empty():
		_turns = TURNS.duplicate()
		for n in range(1, TURNS.size()):
			for tries in 12:
				var e := _rod_at(n, 1.0, 1.0)
				if Geometry2D.get_closest_point_to_segment(over, e[0], e[1]).distance_to(over) >= CLEAR:
					break
				_turns[n] += 0.2 * signf(TURNS[n])
	return _turns[i]


## 휘지 않은 막대의 밑·끝.
func rod(i: int) -> PackedVector2Array:
	return _rod_at(i, tilt(_t, lands_at(i)), minf(_t / 0.18, 1.0))


func _rod_at(i: int, k: float, slid: float) -> PackedVector2Array:
	if i == 0:  # 대장 것: 옆으로 미끄러지며 넘어가 그의 몸을 비스듬히 가로지른다
		var side := -1.0 if over.x >= base.x else 1.0
		var at := base + Vector2(side * SIDE * minf(_t / (time * 0.75), 1.0), art_px * 0.3 * k)
		var land := base + Vector2(side * SIDE, art_px * 0.3)
		var flat := (over - land).normalized() * LENGTHS[0]
		var up := Vector2(0, -LENGTHS[0])
		return PackedVector2Array([at, at + up.slerp(flat, k)])
	var dir := aim.rotated(turn_of(i))
	var way := 1.0 if dir.x >= 0.0 else -1.0
	var slide := (18.0 + 34.0 * slid) * (0.3 if i == 0 else 1.0)  # 벤 선(오른쪽 위로 비스듬)을 따라 미끄러짐
	var foot := base + Vector2((i - 1) * 30.0, 0.0) + Vector2(slide, -slide * 0.42) * way + Vector2(0, art_px * 0.3 * k)
	return PackedVector2Array([foot, foot + tip(dir, LENGTHS[i], k)])


func _draw() -> void:
	var fade := clampf((time + STAY - _t) / 0.4, 0.0, 1.0)
	for i in [1, 2, 0]:  # 대장 위 줄기를 맨 나중에
		if i < _ropes.size():
			_stem(_ropes[i].points, 20.0 if i == 0 else 16.0, i, fade)
	_slash()


## 비스듬한 한 획: 왼쪽 아래에서 오른쪽 위로 확 그어지고, 잠깐 머물다 가늘어지며 마른다.
func _slash() -> void:
	var on := clampf(_t / 0.07, 0.0, 1.0)
	var off := clampf((_t - 0.24) / 0.22, 0.0, 1.0)
	if off >= 1.0:
		return
	var half := Vector2(art_px * 0.98, -art_px * 0.42)
	var a := base - half
	var b := a.lerp(base + half, on)
	var w := 1.0 - off
	InkPaint.along(self, InkPaint.STROKE, a, b, 58.0 * w, Color(INK, 0.9 * w))
	InkPaint.along(self, InkPaint.STROKE, a, b, 26.0 * w, Color(PAPER, w))


## 대나무 한 줄기 (묵죽): 마디마다 끊어 그은 초록 획 + 먹 밑획 + 마디 먹 점, 끝 쪽에 잎 몇 획.
func _stem(pts: PackedVector2Array, w: float, seed_i: int, f: float) -> void:
	var n := pts.size() - 1
	for i in n:
		InkPaint.along(self, InkPaint.STREAK, pts[i] + Vector2(5, 9), pts[i + 1] + Vector2(5, 9), w * 1.4, Color(0, 0, 0, 0.26 * f), 0.05)
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		var thin := w * (1.0 - 0.5 * float(i) / n)
		draw_set_transform(a, (b - a).angle(), Vector2.ONE)
		draw_texture_rect(InkPaint.BAR_FILL, Rect2(0, -thin * 0.72, l * 0.985, thin * 1.44), false, Color(INK, f))
		draw_texture_rect(InkPaint.BAR_FILL, Rect2(1.5, -thin * 0.46, l * 0.985 - 3.0, thin * 0.86), false, Color(GREEN.lightened(0.06 * (i % 2)), f))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var out := (b - a).orthogonal().normalized() * thin * 0.95
		InkPaint.along(self, InkPaint.STROKE, b - out, b + out, 5.0, Color(INK, f))
	for i in 5:  # 잎: 끝 쪽 마디에서 뻗는 짧은 획
		var u := (0.62 + 0.09 * i) * n
		var k := mini(int(u), n - 1)
		var dir := (pts[k + 1] - pts[k]).normalized()
		var at := pts[k].lerp(pts[k + 1], u - k)
		var side := 1.0 if (i + seed_i) % 2 == 0 else -1.0
		var leaf := dir.rotated(side * (0.55 + 0.12 * i)) * (54.0 - 5.0 * i)
		InkPaint.along(self, InkPaint.STROKE, at, at + leaf, 15.0, Color(INK, 0.9 * f))
		InkPaint.along(self, InkPaint.STROKE, at + leaf * 0.08, at + leaf * 0.92, 8.0, Color(GREEN, f))
