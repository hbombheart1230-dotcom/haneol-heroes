class_name BossLassoView
extends Node2D
## 갈로한 올가미로 끌고 달림 (29, BossDragRun): 예고 동안 머리 위에서 고리를 휘돌리다 (갈수록 빠르고 크게) → 던져 허리에 걸고 → 팽팽히 끈다.
## 줄은 필살 답 올가미와 같은 줄 물리(DragRope)·삼줄 셰이더(RopeStrand). 끊으면 줄이 튀며 떨어진다. 빗나가면 뻗었다 떨어짐.
## 벗어나는 법: 걸린 동안 영웅 곁에 대장 반대쪽을 가리키는 붓 화살촉. 그리기 셋 (바닥 층: 줄 그림자와 쓸린 자국 · 줄 · 화살촉).

const WIDE := 21.0
const JOINTS := 13
const STEP := 1.0 / 60.0
const THROW := 0.11
const FADE := 0.5
const LIFT := 1.9  ## 돌리는 높이 (몸 키의 배)
const SPIN := Vector2(2.6, 5.4)  ## 한 초에 도는 수 처음 → 끝
const LOOP := Vector2(58, 22)
const HELD := Vector2(27, 10)
const DUST := Color(0.97, 0.90, 0.74, 0.8)
const FURROW := Color(0.30, 0.18, 0.08, 0.5)  ## 발이 쓸린 자국
const FURROW_WIDE := 38.0
const FURROW_MAX := 15  ## 자국 점 수: 오래된 쪽부터 사라진다
const FURROW_GAP := 14.0  ## 자국 점 사이 (px)
const TAUT := 0.86  ## 팽팽히 끌 때 줄 굵기 (늘어나 가늘어진다)
const CINCH := 0.1  ## 걸리는 순간 고리가 조여드는 시간
const SHADOW := 0.62  ## 줄 그림자 진하기 (땅에 닿은 곳)
const ARROW := Color(0.98, 0.94, 0.82, 0.95)
const ARROW_INK := Color(0.07, 0.045, 0.035, 0.75)
const ARROW_PX := 84.0
const ARROW_OUT := Vector2(84.0, 112.0)  ## 화살촉이 오가는 거리 (허리에서)
const ARROW_HEAD_ROOM := 66.0  ## 위를 가리킬 땐 머리를 비켜 이만큼 더 멀리

enum Phase { SPIN, THROWN, HOLD, GONE }

var boss: WeakRef
var hero: WeakRef
var phase := Phase.SPIN
var legs: LassoLegs
var hint: HintRule
var rope: DragRope
var _strand := RopeStrand.new()
var _arrow: Node2D
var _ground: Node2D
var _under := RopeStrand.new()
var _trail := PackedVector2Array()
var _t := 0.0
var _debt := 0.0
var _ang := 0.0
var _serial := 0
var _from := Vector2.ZERO  # 손
var _tip := Vector2.ZERO  # 고리 가운데
var _aim := Vector2.ZERO  # 던지기 시작한 고리 자리
var _land := Vector2.ZERO  # 빗나가 떨어질 자리
var _foot := Vector2.ZERO  # 대장 발
var _broken := false
var _dust_at := 0.0
var _puffs: Array[Dictionary] = []


static func make(e: Enemy) -> BossLassoView:
	if e.get_parent() == null:
		return null
	var v := BossLassoView.new()
	v.boss = weakref(e)
	v.legs = LassoLegs.new(e)
	v._serial = e.attack.windup_serial
	v.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	v.material = RopeStrand.material()
	v._arrow = Node2D.new()
	v._arrow.draw.connect(v._draw_arrow)
	v._ground = Node2D.new()  # 몸 뒤 바닥 층: 줄 그림자 + 발이 쓸린 자국 (같은 셰이더, 그리기 한 번)
	v._ground.z_as_relative = false
	v._ground.material = RopeStrand.material()
	v._ground.draw.connect(v._draw_ground)
	v.add_child(v._ground)
	v.add_child(v._arrow)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 자국은 같은 층에서 몸보다 먼저 = 몸 뒤
	v.global_position = Vector2.ZERO
	v._ang = e.attack.aim_dir.angle() + PI
	v._see(e)
	v._tip = v._over(e, 0.0)
	return v


func catch_hero(p: Player) -> void:
	hero = weakref(p)
	hint = BossDebuff.hint(boss.get_ref() as Enemy)
	_throw(p.global_position)


## 안 맞았다: at까지 뻗었다 떨어진다.
func miss(at: Vector2) -> void:
	if phase == Phase.SPIN:
		hero = null
		_throw(at)


func _throw(at: Vector2) -> void:
	phase = Phase.THROWN
	_t = 0.0
	_aim = _tip
	_land = at
	if Feedback.instance:
		Feedback.instance.play(&"mat_blade", 0.0, 0.7)


## 끝: broken = 내닫기로 끊음.
func let_go(broken: bool) -> void:
	if phase == Phase.GONE:
		return
	phase = Phase.GONE
	_t = 0.0
	_broken = broken
	if rope:
		rope.pin_tail = false
		rope.gravity.y = 2600.0  # 툭 떨어진다
	if not broken:
		return
	var way := (_from - _tip).normalized()
	for i in 6:
		_puffs.append({"at": _tip + way * i * 9.0, "px": 34.0 + 5.0 * i, "life": 0.4, "t": 0.0})
	if rope:
		for i in range(4, rope.points.size()):  # 끊긴 끝이 대장 쪽으로 튀어 감긴다
			rope.push(i, way * 7.0 + Vector2(0, 5.0 * absf(sin(i * 1.4))))
	if Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.0, 1.2)
		Feedback.instance.add_trauma(0.35, -way)


func _hero() -> Player:
	return hero.get_ref() as Player if hero else null


func _see(e: Enemy) -> void:
	_from = legs.hand()
	_foot = e.global_position


## 머리 위에서 도는 고리 자리 (k = 예고 0~1).
func _over(e: Enemy, k: float) -> Vector2:
	var top := e.global_position - Vector2(0, absf(e.data.sprite_offset.y) * EnemySprite.look(e) * LIFT)
	return top + Vector2(cos(_ang) * 44.0, sin(_ang) * 15.0) * lerpf(0.7, 1.25, k)


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy
	if e:
		_see(e)
	var p := _hero()
	match phase:
		Phase.SPIN:
			if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial:
				let_go(false)  # 예고가 끊김
			else:
				var k := e.attack.windup_ratio()
				_ang += TAU * lerpf(SPIN.x, SPIN.y, k * k) * delta
				_tip = _over(e, k)
		Phase.THROWN:
			var k := clampf(_t / THROW, 0.0, 1.0)
			_tip = _aim.lerp(legs.waist(p) if p else _land, k)
			if k >= 1.0:
				phase = Phase.HOLD
				_t = 0.0
				if p == null:
					let_go(false)
		Phase.HOLD:
			if p == null or e == null:
				let_go(false)
			else:
				_tip = legs.waist(p)
				_dust(p)
		Phase.GONE:
			if _t >= FADE:
				queue_free()
				return
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP:
		_debt -= STEP
		_advance(p)
	for x in _puffs.duplicate():
		x["t"] += delta
		if x["t"] >= float(x["life"]):
			_puffs.erase(x)
	queue_redraw()
	_arrow.queue_redraw()
	_ground.queue_redraw()


func _advance(p: Player) -> void:
	if rope == null:
		rope = DragRope.make(_from, _tip, JOINTS)
	var far := _from.distance_to(_tip)
	if phase == Phase.HOLD:
		rope.set_length(far * 1.01)
		var across := (_tip - _from).orthogonal().normalized()  # 팽팽한 떨림
		for i in range(3, JOINTS - 3):
			rope.push(i, across * (1.3 if roundi(_t * 60.0) % 4 < 2 else -1.3))
	elif phase != Phase.GONE:
		rope.set_length(far * 1.08)
	var ground := p.global_position if p else (_land if phase != Phase.SPIN else _foot)
	rope.drag(STEP, _from, _tip, _foot, ground + Vector2(0, 2), 0.35)


## 끌리는 발밑 흙먼지.
func _dust(p: Player) -> void:
	if p.velocity.length() > 60.0 and (_trail.is_empty() or _trail[-1].distance_to(p.global_position) > FURROW_GAP):
		_trail.append(p.global_position)
		if _trail.size() > FURROW_MAX:
			_trail.remove_at(0)
	if _t - _dust_at > 0.045 and p.velocity.length() > 120.0:
		_dust_at = _t
		_puffs.append({"at": p.global_position + Vector2(VfxRng.range_f(-24, 24), 2), "px": VfxRng.range_f(52, 80), "life": 0.55, "t": 0.0})


func _draw() -> void:
	_strand.clear()
	for x in _puffs:
		var k := float(x["t"]) / float(x["life"])
		_strand.puff(x["at"] - Vector2(0, 14.0 * k), float(x["px"]) * (0.5 + 0.9 * ease(k, 0.5)), Color(DUST, DUST.a * (1.0 - k)))
	var a := 1.0 - pow(clampf(_t / FADE, 0.0, 1.0), 2.0) if phase == Phase.GONE else 1.0
	var tint := Color(1, 1, 1, a)
	if rope and (phase != Phase.SPIN or _t > 0.05):
		_strand.line(rope.points, WIDE * (TAUT if phase == Phase.HOLD else 1.0), tint, 0.0, Vector2.ZERO, true)  # 꼬임은 걸린 끝에 붙고 손에서 풀려 나간다
	if phase != Phase.GONE:
		var held := phase == Phase.HOLD
		_strand.line(PilsalLassoView._ring(_tip, _loop(), 0.0 if held else _ang * 0.2, 0.0, TAU), WIDE * 0.85, tint)
	_strand.flush(self)


## 고리 크기: 걸리는 순간 CINCH초에 걸쳐 조여든다 (살짝 더 조였다 풀림).
func _loop() -> Vector2:
	if phase != Phase.HOLD:
		return LOOP
	var k := clampf(_t / CINCH, 0.0, 1.0)
	return LOOP.lerp(HELD, ease(k, 0.35)) * (1.0 - 0.12 * sin(PI * clampf(_t / (CINCH * 2.5), 0.0, 1.0)))


## 바닥 층 (몸 뒤): 쓸린 자국 → 줄 그림자 (뜬 만큼 떨어져 옅게) → 고리 그림자.
func _draw_ground() -> void:
	_under.clear()
	var a := 1.0 - clampf(_t / FADE, 0.0, 1.0) if phase == Phase.GONE else 1.0
	if _trail.size() >= 2:
		_under.smear(_trail, FURROW_WIDE, Color(FURROW, FURROW.a * a))
	if rope and (phase != Phase.SPIN or _t > 0.05):
		_under.cast(rope.points, rope.floors, WIDE, SHADOW * a)
	if phase != Phase.GONE:
		var held := phase == Phase.HOLD
		var p := _hero()
		var floor_y := p.global_position.y if held and p else (_land.y if phase == Phase.THROWN and p == null else _foot.y)
		_under.cast_lifted(PilsalLassoView._ring(_tip, _loop(), 0.0 if held else _ang * 0.2, 0.0, TAU), maxf(floor_y - _tip.y, 0.0), WIDE * 0.85, SHADOW * a)
	_under.flush(_ground)


## 대장 반대쪽 화살촉: 영웅 곁에서 바깥으로 두 번씩 톡톡.
func _draw_arrow() -> void:
	var p := _hero()
	if phase != Phase.HOLD or p == null:
		return
	var way := (p.global_position - _foot).normalized()
	var k := fmod(_t * 2.6, 1.0)
	var at := _tip + way * (lerpf(ARROW_OUT.x, ARROW_OUT.y, ease(k, 0.4)) + ARROW_HEAD_ROOM * maxf(-way.y, 0.0))
	var sz := Vector2(ARROW_PX, ARROW_PX * 0.9)
	var a := hint.arrow(THROW + _t) * minf(_t / 0.1, 1.0) * lerpf(1.0, 0.75, k)
	InkPaint.stamp(_arrow, InkPaint.ARROW_HEAD, at, way.angle(), sz * 1.25, Color(ARROW_INK, ARROW_INK.a * a))
	InkPaint.stamp(_arrow, InkPaint.ARROW_HEAD, at, way.angle(), sz, Color(ARROW, ARROW.a * a))
