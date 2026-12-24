class_name BossFuseView
extends Node2D
## 몸에 붙는 심지 그림 (소다 29, BossFuse): 예고 동안 대장 손에서 불똥이 튀는 심지 → 던져 영웅 몸에 두 겹 감김 → 늘어진 꼬리가 타들어 온다
## (남은 길이 = 남은 시간). 내닫을 때마다 한 겹이 벌어지며 풀리고, 두 번이면 통째로 떨어진다. 다 타면 소다의 화약 터짐 (FlowBurstFx).
## 줄은 갈로한 올가미와 같은 줄 물리(DragRope)·셰이더(RopeStrand). 새 그림 없음. 그리기 ≈ 줄 1 + 불똥 4.

const WIDE := 15.0
const JOINTS := 11
const STEP := 1.0 / 60.0
const FLY := 0.14
const FADE := 0.4
const TAIL := 190.0  ## 다 안 탔을 때 늘어진 길이
const TAIL_END := 14.0
const LOOP := Vector2(28, 10)
const LOOP_UP := 17.0  ## 겹 사이 높이
const SLIP := 0.26  ## 한 겹이 풀리는 시간
const CORD := Color(0.86, 0.72, 0.62, 1.0)
const SMOKE := Color(0.42, 0.40, 0.40, 0.34)
const BLAST := preload("res://data/vfx/flow/soda_jar.tres")
const PAL := preload("res://data/vfx/flow/soda_palette.tres")
const BLAST_PX := 130.0

enum Phase { HAND, FLYING, ON, GONE }

var boss: WeakRef
var hero: WeakRef
var run: BossFuse
var phase := Phase.HAND
var legs: LassoLegs
var rope: DragRope
var _strand := RopeStrand.new()
var _fire: Node2D
var _t := 0.0
var _clock := 0.0
var _debt := 0.0
var _serial := 0
var _hand := Vector2.ZERO
var _body := Vector2.ZERO  # 심지가 붙은 자리 (허리)
var _land := Vector2.ZERO
var _ground := Vector2.ZERO
var _slips: Array[Dictionary] = []  # 풀리는 겹 {t, up}
var _lit := true


static func make(e: Enemy) -> BossFuseView:
	if e.get_parent() == null:
		return null
	var v := BossFuseView.new()
	v.boss = weakref(e)
	v.legs = LassoLegs.new(e)
	v._serial = e.attack.windup_serial
	v.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	v.material = RopeStrand.material()
	v._fire = Node2D.new()
	v._fire.draw.connect(v._draw_fire)
	v.add_child(v._fire)
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	v._hand = v.legs.hand()
	v._ground = e.global_position
	v._body = v._hand
	return v


func stick(r: BossFuse, p: Player) -> void:
	run = r
	hero = weakref(p)
	_fly(p.global_position)


## 안 맞았다: at에 떨어져 꺼진다.
func miss(at: Vector2) -> void:
	if phase == Phase.HAND:
		_fly(at)


func _fly(at: Vector2) -> void:
	phase = Phase.FLYING
	_t = 0.0
	_land = at
	if Feedback.instance:
		Feedback.instance.play(&"mat_blade", 0.0, 0.85)


## 한 겹 풀렸다.
func shake_off(left: int) -> void:
	_slips.append({"t": 0.0, "up": LOOP_UP * left})
	if rope:
		for i in range(2, rope.points.size()):
			rope.push(i, Vector2(VfxRng.range_f(-7, 7), VfxRng.range_f(-9, -2)))
	if Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.0, 1.35)


func let_go(broken: bool, blew: bool) -> void:
	if phase == Phase.GONE:
		return
	phase = Phase.GONE
	_t = 0.0
	if rope:
		rope.pin_head = false
		rope.gravity.y = 2200.0
	if blew:
		_lit = false
		rope = null
		_slips.clear()
		FlowBurstFx.play(get_parent(), BLAST, _ground + Vector2(0, -20), Vector2.DOWN, BLAST_PX)
		if Feedback.instance:
			Feedback.instance.play(&"e_gun", 0.0, 0.6)  # 터짐 = 낮은 쿵 + 화약 (e_explode는 소리 묶음에 없다)
			Feedback.instance.add_trauma(0.45, Vector2.DOWN)
	elif broken and Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.0, 1.0)
		Feedback.instance.add_trauma(0.25, Vector2.DOWN)


func _hero() -> Player:
	return hero.get_ref() as Player if hero else null


func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	var e := boss.get_ref() as Enemy
	if e:
		_hand = legs.hand()
	var p := _hero()
	match phase:
		Phase.HAND:
			_body = _hand
			_ground = e.global_position if e else _ground
			if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial:
				let_go(false, false)
		Phase.FLYING:
			var k := clampf(_t / FLY, 0.0, 1.0)
			var to := legs.waist(p) if p else _land
			_body = _hand.lerp(to, k) - Vector2(0, sin(k * PI) * 70.0)
			_ground = p.global_position if p else _land
			if k >= 1.0:
				phase = Phase.ON
				_t = 0.0
				if p == null:
					let_go(false, false)
		Phase.ON:
			if p == null or e == null:
				let_go(false, false)
			else:
				_body = legs.waist(p)
				_ground = p.global_position
		Phase.GONE:
			if _t >= FADE:
				queue_free()
				return
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP:
		_debt -= STEP
		_advance()
	for s in _slips.duplicate():
		s["t"] += delta
		if float(s["t"]) >= SLIP:
			_slips.erase(s)
	queue_redraw()
	_fire.queue_redraw()


func _advance() -> void:
	if phase == Phase.GONE and rope == null:
		return
	if rope == null:
		rope = DragRope.make(_body, _body + Vector2(12, 80), JOINTS)
		rope.pin_tail = false
	var left := 1.0 - run.burnt() if run else 1.0
	rope.set_length(lerpf(TAIL_END, TAIL, left))
	var under := _ground + Vector2(0, 3)
	rope.drag(STEP, _body, _body, under, under, 0.3)


func _draw() -> void:
	_strand.clear()
	var a := 1.0 - pow(clampf(_t / FADE, 0.0, 1.0), 2.0) if phase == Phase.GONE else 1.0
	var tint := Color(CORD, a)
	if rope:
		_strand.cast(rope.points, rope.floors, WIDE, 0.6 * a)  # 땅에 끌리는 꼬리의 그림자 (같은 묶음, 줄보다 먼저)
		_strand.line(rope.points, WIDE, tint)
	if phase == Phase.ON and run:
		for i in run.loops:
			_strand.line(PilsalLassoView._ring(_body - Vector2(0, LOOP_UP * i), LOOP, 0.0, 0.0, TAU), WIDE, tint)
	for s in _slips:  # 풀리는 겹: 벌어지며 흘러내린다
		var k := float(s["t"]) / SLIP
		var at := _body - Vector2(0, float(s["up"]) - 60.0 * k * k)
		_strand.line(PilsalLassoView._ring(at, LOOP * (1.0 + 1.1 * k), 0.3 * k, 0.0, TAU), WIDE, Color(CORD, 1.0 - k * k))
	_strand.flush(self)


## 타는 끝: 연기 · 빛 번짐 · 심 · 불똥. 다 타 갈수록 크고 빠르다.
func _draw_fire() -> void:
	if not _lit or rope == null or (phase == Phase.GONE and _t > 0.2):
		return
	var tip := rope.points[rope.points.size() - 1]
	var hot := run.burnt() if run else 0.0
	var grow := lerpf(1.0, 1.7, hot * hot)
	var tick := floorf(_clock * lerpf(16.0, 34.0, hot))
	var ph := fposmod(_clock * 1.4, 1.0)
	InkPaint.wash(_fire, tip - Vector2(sin(ph * 4.0) * 7.0, ph * 46.0), 9.0 + 16.0 * ph, Color(SMOKE, SMOKE.a * (1.0 - ph)))
	InkPaint.wash(_fire, tip, 34.0 * grow * (0.85 + 0.15 * sin(_clock * 40.0)), Color(PAL.core, 0.75))
	for i in 5:
		var ang := TAU * (i + FuseArt._hash(tick, 3.0 + i)) / 5.0
		InkPaint.tail(_fire, tip, Vector2.from_angle(ang), 34.0 * grow * (0.5 + 0.5 * FuseArt._hash(tick, 7.0 + i)), 8.0, PAL.core if i % 2 == 0 else PAL.body)
	InkPaint.stamp(_fire, InkPaint.DOT, tip, _clock * 3.0, Vector2.ONE * 19.0 * grow, PAL.body)
	InkPaint.stamp(_fire, InkPaint.DOT, tip, -_clock * 5.0, Vector2.ONE * 11.0 * grow, PAL.hot)
