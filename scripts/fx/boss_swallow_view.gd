class_name BossSwallowView
extends Node2D
## 디버프 SWALLOW 그림의 바탕 (BossSwallow): 혀(FrogTongue)가 치는 때에 맞춰 튀어나와 붙고, 감아 입으로 → 뱃속에 영웅의 검은 그림자가 비쳐
## 버둥대고, 두드릴 때마다 배가 불쑥 밀리며 먹 획이 튐 → 뱉는 획. 몸이 부풀고 들썩이는 것은 BossSwallow.body.

const INK := Color(0.07, 0.05, 0.05)
const SHOOT := 0.11  ## 치기 이만큼(초) 앞서 혀끝이 떠난다 — 맞는 때에 닿게 (판정·예고는 그대로)
const CHEST := Vector2(0, -42)  ## 혀끝이 붙는 자리 (영웅 발에서)
const MISS := Vector2(0.06, 0.34)  ## 빗나가면 여기까지 뻗고 · 이때 다 돌아온다 (초)
const LIPS := Vector2(0.85, 6.0)  ## 머리뼈에서 얼굴뼈 쪽으로 이만큼 · 그 아래로 px
const LICK := 0.34  ## 삼킨 뒤 혀끝이 되튀며 낼름거리는 때
const SPIT := Color(0.36, 0.44, 0.24)
const SHADE := Color(0.03, 0.07, 0.04, 0.72)  ## 배에 비치는 영웅 그림자
const BELLY := 0.42  ## 배 자리 = 입 높이의 이 몫
const BELLY_SCALE := 0.62
const FADE := 0.35

enum Phase { WAIT, GULP, IN, OUT }

var boss: WeakRef
var hero: WeakRef
var phase := Phase.WAIT
var _t := 0.0
var _gulp := 0.16
var _kick := 1.0
var _early := false  # 말려 드는 동안 두드렸다: 배에 들어간 순간 보인다
var _dir := Vector2.DOWN
var _far := Vector2.ZERO
var _serial := 0
var _mouth := Vector2.ZERO  # 자료의 입 자리 (머리뼈가 없을 때, 배 자리의 바탕)
var _head: Live3DBonePoints
var _brush := BrushRibbons.new()
var _tongue: FrogTongue
var _in := Vector2.ZERO  # 삼켜질 때의 입 자리
var _from_tip := Vector2.ZERO  # 빗나갔을 때 혀끝이 있던 자리
var _pose := []  # 영웅 그림의 원래 [자리, 크기, 색, 층, 기울기]


static func make(e: Enemy) -> BossSwallowView:
	if e.get_parent() == null:
		return null
	var v := BossSwallowView.new()
	v._fit(e, e.attack.data.debuff.mouth)
	return v


func _fit(e: Enemy, mouth: Vector2) -> void:
	boss = weakref(e)
	_serial = e.attack.windup_serial
	_mouth = mouth
	z_index = 7
	e.get_parent().add_child(self)
	global_position = Vector2.ZERO
	_tongue = FrogTongue.make(self)
	_tongue.fat_k = FxWeightData.data().debuff(e, FrogTongue.BASE)
	_head = Live3DBonePoints.new(EnemySprite3D.rig_of(e), PackedStringArray(["headfront", "Head"]))


func gulp(p: Player, secs: float) -> void:
	hero = weakref(p)
	_gulp = maxf(secs, 0.02)
	_launch(p.global_position + CHEST)
	_tongue.tip = p.global_position + CHEST
	_tongue.stick(p.global_position)
	_go(Phase.GULP)


func miss(at: Vector2) -> void:
	_far = at
	_launch(at)
	_from_tip = _tongue.tip
	_go(Phase.OUT)
	_dir = Vector2.ZERO


## 두드렸다.
func kick() -> void:
	_kick = 0.0
	_early = phase == Phase.GULP


func spit(to: Vector2) -> void:
	_dir = to
	_restore()
	_go(Phase.OUT)
	if Feedback.instance:
		Feedback.instance.play(&"mat_water", 0.0, 0.8)
		Feedback.instance.add_trauma(0.3, to)


func _go(p: Phase) -> void:
	phase = p
	_t = 0.0


func _exit_tree() -> void:
	_restore()  # 판이 바뀌어도 영웅이 그림자로 남지 않게


func _hero_view() -> Node2D:
	var p := hero.get_ref() as Player if hero else null
	return p.get_node_or_null("PlayerView") as Node2D if p else null


func _keep_pose(v: Node2D) -> void:
	if _pose.is_empty():
		_pose = [v.position, v.scale, v.modulate, v.z_index, v.rotation]


func _restore() -> void:
	var v := _hero_view()
	if v and not _pose.is_empty():
		v.position = _pose[0]
		v.scale = _pose[1]
		v.modulate = _pose[2]
		v.z_index = _pose[3]
		v.rotation = _pose[4]
	_pose.clear()


func _process(delta: float) -> void:
	_t += delta
	_kick += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or (phase == Phase.OUT and _t > maxf(FADE, MISS.y)) \
			or (phase == Phase.WAIT and (e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial) and _t > 0.05):
		queue_free()
		return
	if phase == Phase.GULP:
		_carry(clampf(_t / _gulp, 0.0, 1.0), mouth_now(e))
	if phase == Phase.GULP and _t >= _gulp:
		_go(Phase.IN)
		if _early:
			_kick = 0.0
	if phase == Phase.IN:
		_tumble()
	_lash(e, delta)
	queue_redraw()


## 지금 입 자리 (대장 발에서, px): 3D 몸은 얼굴뼈를 따라간다 — 옆을 보면 입도 옆에. 뼈가 없으면 자료의 자리.
func mouth_now(e: Enemy) -> Vector2:
	if not is_instance_valid(_head.rig) or not _head.ready() or _head.ids[0] < 0:
		return _mouth
	var front := _head.to_node(e, e, _head.px(0))
	var skull := _head.to_node(e, e, _head.px(1)) if _head.ids[1] >= 0 else front
	return (skull.lerp(front, LIPS.x) + Vector2(0, LIPS.y)) * e.global_scale.abs()


func _launch(toward: Vector2) -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e and not _tongue.visible:
		_tongue.shoot(e.global_position + mouth_now(e), toward)


## 혀의 자리 (그림만): 치기 SHOOT초 앞에 겨눈 줄을 따라 영웅 거리까지 → 붙어 당김 → 되튐 / 빗나가면 띠 끝까지 뻗었다 돌아옴.
func _lash(e: Enemy, delta: float) -> void:
	var m := mouth_now(e)
	var from := e.global_position + m
	match phase:
		Phase.WAIT:
			var left := EnemyAttackPhase.strike_left(e.attack)
			if left > SHOOT:
				return
			var goal := aim_point(e, MetaRef.valid(e.target) as Node2D) + CHEST
			_launch(goal)
			var k := clampf(1.0 - left / SHOOT, 0.0, 1.0)
			_tongue.open = smoothstep(0.0, 0.35, k)
			_tongue.step(delta, from, from.lerp(goal, 1.0 - (1.0 - k) * (1.0 - k)), k)
		Phase.GULP:
			var p := hero.get_ref() as Player if hero else null
			if p == null:
				return
			var k := clampf(_t / _gulp, 0.0, 1.0)
			_tongue.open = 1.0
			_tongue.step(delta, from, p.global_position + CHEST * (1.0 - 0.6 * k * k) + m * k * k, 1.0 - k)
		Phase.IN:
			if _t > LICK and _tongue.bare():
				_tongue.visible = false
				return
			var out := 78.0 * exp(-_t * 9.0) * absf(cos(_t * 19.0)) * (1.0 - smoothstep(LICK * 0.7, LICK, _t))
			_tongue.open = 1.0 - smoothstep(LICK * 0.5, LICK, _t)
			_tongue.step(delta, from, from + Vector2(16.0 * sin(_t * 31.0) * exp(-_t * 6.0), out), 0.0)
		Phase.OUT:
			if _dir != Vector2.ZERO:
				_tongue.visible = false
				return
			var back := smoothstep(MISS.x, MISS.y, _t)
			_tongue.open = 1.0 - smoothstep(0.7, 1.0, back)
			_tongue.step(delta, from, _from_tip.lerp(_far, clampf(_t / MISS.x, 0.0, 1.0)).lerp(from, back * back), 1.0 - back)


## 혀끝이 겨누는 바닥 자리: 겨눈 줄 위에서 영웅과 나란한 데 (영웅이 비켜도 줄을 벗어나 휘지 않게).
static func aim_point(e: Enemy, p: Node2D) -> Vector2:
	var a := e.attack
	var far := a.data.length
	if p:
		far = clampf((p.global_position - e.global_position).dot(a.aim_dir), minf(120.0, far), far)
	return e.global_position + a.aim_dir * far


## 혀끝에 말려 입까지: 판정 자리는 대장 발밑으로 미끄러지고, 그림만 입 높이로 떠오르며 작아진다.
func _carry(k: float, m: Vector2) -> void:
	var v := _hero_view()
	if v == null:
		return
	_keep_pose(v)
	v.z_index = z_index + 1
	v.position = (_pose[0] as Vector2) + m * k * k
	_in = m
	v.scale = (_pose[1] as Vector2) * lerpf(1.0, 0.4, k * k)


## 뱃속: 검은 그림자로 비쳐 버둥댄다. 두드리면 그 순간 크게 밀친다.
func _tumble() -> void:
	var v := _hero_view()
	if v == null:
		return
	_keep_pose(v)
	var down := smoothstep(0.0, 0.16, _t)
	var push := exp(-_kick * 10.0)
	v.z_index = z_index + 1
	v.modulate = (_pose[2] as Color).lerp(SHADE, down)
	v.position = (_pose[0] as Vector2) + _in.lerp(_mouth * BELLY, down) + Vector2(9.0 * sin(_t * 11.0) + 16.0 * push * sin(_kick * 40.0), 5.0 * cos(_t * 13.0))
	v.scale = (_pose[1] as Vector2) * (lerpf(0.4, BELLY_SCALE, down) + 0.14 * push)
	v.rotation = (_pose[4] as float) + 0.28 * sin(_t * 8.0) + 0.3 * push


func _draw() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or phase == Phase.WAIT:
		return
	var from := e.global_position + mouth_now(e)
	_brush.clear()
	if phase == Phase.OUT and _dir != Vector2.ZERO:  # 뱉는 침 획
		var k := clampf(_t / FADE, 0.0, 1.0)
		for i in 5:
			var d := _dir.rotated((i - 2) * 0.16)
			_streak(from + d * 220.0 * k * (1.0 - 0.12 * absf(i - 2)), d, 120.0 * (1.0 - k * 0.6), 26.0 * (1.0 - k), Color(SPIT, 1.0 - k))
	elif phase == Phase.IN and _kick < 0.24:  # 두드림: 배가 밀리며 사방으로 먹 획
		var k := _kick / 0.24
		for i in 9:
			var d := Vector2.from_angle(TAU * i / 9.0 + 0.2)
			_streak(e.global_position + _mouth * BELLY + d * lerpf(60.0, 150.0, sqrt(k)), d, 70.0 * (1.0 - k * 0.5), 20.0 * (1.0 - k), Color(INK, 0.9 * (1.0 - k * k)))
	_brush.flush(self)


func _streak(at: Vector2, d: Vector2, long: float, w: float, color: Color) -> void:
	_brush.ribbon(PackedVector2Array([at - d * long * 0.5, at, at + d * long * 0.5]), PackedFloat32Array([w * 0.3, w, 0.0]), PackedColorArray([color, color, color]))
