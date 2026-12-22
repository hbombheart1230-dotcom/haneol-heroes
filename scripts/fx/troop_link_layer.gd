class_name TroopLinkLayer
extends Node2D
## '먹 깃' 한 층 (TroopLink): 신호·전해짐·받음·끊김·빨라진 발뒤꿈치 획을 붓 획 그림 한 장으로 모아 그리기 호출 하나 (없으면 0).
## 자리: 몸 바로 위 (layer_z), 영웅 효과·예고 테·영웅 곁 예고 채움 아래. 몸 밑에 두면 큰 몸 그림에 다 가렸다 (12-22 첫 판). 받은 적 표시는 영웅 가까운 순 상한까지.

enum Kind { SIGNAL, FLY, GET, BREAK }

const NODE := "TroopLinkLayer"
const TEX := InkPaint.STROKE

## [종류, 보낸 적, 받는 적, 지난 초, 마지막 자리 (적이 사라져도 끝까지)]
var _marks: Array = []
var _heels: Array = []  # 고르는 사이 풀린 적이 있을 수 있다 (is_instance_valid로 본다)
var _wait := 0.0
var _hushed := false
var _batch := InkBatch.new()
var _clock := 0.0


static func of(host: Node) -> TroopLinkLayer:
	if host == null:
		return null
	var l := host.get_node_or_null(NODE) as TroopLinkLayer
	if l == null and TroopLink.signs():
		l = TroopLinkLayer.new()
		l.name = NODE
		l.z_index = TroopLink.data().layer_z
		host.add_child(l)
	return l


## 상한을 넘으면 그리지 않는다 (날아가는 깃 max_fly, 받음·끊김 max_marked).
func add(kind: Kind, from: Enemy, to: Enemy) -> void:
	var d := TroopLink.data()
	var cap := d.max_fly if kind == Kind.FLY else d.max_marked
	if count(kind) >= cap:
		return
	_marks.append([kind, weakref(from), weakref(to), 0.0, to.global_position, from.global_position, to.body_radius, _dir_of(to)])


func count(kind: Kind) -> int:
	return _marks.filter(func(m: Array) -> bool: return m[0] == kind).size()


func heel_count() -> int:
	return _heels.size()


## 이 버퍼의 힘을 받아 빨라진 적 (영웅 가까운 순, 날아가는 깃 상한까지).
func boosted_by(o: Enemy) -> Array[Enemy]:
	var a := o.data.aura if o.data else null
	var out: Array[Enemy] = []
	if a == null or a.ally_speed_mult <= 1.0:
		return out
	for e in _boosted(o.target):
		if e != o and e.global_position.distance_to(o.global_position) <= a.radius:
			out.append(e)
	return out.slice(0, TroopLink.data().max_fly)


func _boosted(hero: Variant) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e and e._boost_left > 0.0 and not e.health.is_dead():
			out.append(e)
	var p := MetaRef.valid(hero) as Node2D
	if p:
		var at := p.global_position
		out.sort_custom(func(x: Enemy, y: Enemy) -> bool:
			return x.global_position.distance_squared_to(at) < y.global_position.distance_squared_to(at))
	return out


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	var had := not _marks.is_empty() or not _heels.is_empty()
	for i in range(_marks.size() - 1, -1, -1):
		var m: Array = _marks[i]
		m[3] += delta
		var to := (m[2] as WeakRef).get_ref() as Enemy
		if to:
			m[4] = to.global_position
		if m[3] >= _time_of(m[0]):
			_marks.remove_at(i)
	_wait -= delta
	if _wait <= 0.0:  # 받은 적은 매 프레임이 아니라 refresh초마다 고른다 (스크립트 시간)
		_wait = TroopLink.data().refresh
		var sp := get_parent() as EnemySpawner
		_heels = _boosted(sp.target if sp else null).slice(0, TroopLink.data().max_marked)
		_hushed = not _heels.is_empty() and BossHush.holds(_heels[0])
	if had or not _marks.is_empty() or not _heels.is_empty():
		queue_redraw()


static func _time_of(kind: Kind) -> float:
	var d := TroopLink.data()
	return [d.signal_time, d.fly_time, d.get_time, d.break_time][kind]


static func _dir_of(e: Enemy) -> Vector2:
	if e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.aim_dir.length_squared() > 0.1:
		return e.attack.aim_dir.normalized()
	return Vector2.DOWN


func _draw() -> void:
	var d := TroopLink.data()
	for n in _heels:
		if not is_instance_valid(n):
			continue
		var e := n as Enemy
		if not e.health.is_dead() and e.velocity.length_squared() > 900.0:
			_heel(e, d)
	for m in _marks:
		var k := clampf(float(m[3]) / _time_of(m[0]), 0.0, 1.0)
		var at := to_local(m[4])
		var r := float(m[6])
		var ln := r * d.length_k
		match m[0]:
			Kind.SIGNAL:  # 북채 끝에서 위로 튀는 세 가닥
				var top := at + Vector2(0, -r * (3.0 + 0.8 * k))
				for i in 3:
					var u := Vector2.UP.rotated((i - 1) * 0.55)
					_stroke(top + u * r * 0.4, u, ln * (0.8 + 0.3 * k), 1.0 - k * k, d)
			Kind.FLY:  # 버퍼 → 받는 적, 살짝 휘어 날아가는 한 가닥
				var a := to_local(m[5]) + Vector2(0, -r * 2.6)
				var b := at + Vector2(0, -r * 2.2)
				var bow := (b - a).orthogonal() * 0.12
				var p0 := _curve(a, b, bow, maxf(k - 0.12, 0.0))
				var p1 := _curve(a, b, bow, k)
				var u := (p1 - p0).normalized() if p1.distance_squared_to(p0) > 0.01 else (b - a).normalized()
				_stroke(p1 - u * d.fly_px, u, d.fly_px, 1.0, d, 0.2)
			Kind.GET:  # 무기 쪽으로 튀는 두 가닥
				var u: Vector2 = m[7]
				for i in 2:
					var v := u.rotated(-0.3 + 0.6 * i)
					_stroke(at + Vector2(0, -r * 1.3) + v * r * (1.5 + 0.7 * k), v, ln, 1.0 - k * k, d)
			Kind.BREAK:  # 깃이 옆으로 흩어지며 떨어짐
				for i in 3:
					var side := float(i - 1)
					var u := Vector2(side * 0.9, 0.7).normalized()
					var p := at + Vector2(side * r * (1.0 + 1.4 * k), -r * 3.2 + r * 3.0 * k * k)
					_stroke(p, u.rotated(side * k * 1.2), ln * 0.8, 1.0 - k * k, d)
	_batch.flush(self, TEX)


## 빨라진 발뒤꿈치: 가는 쪽 반대로 짧은 두 가닥 (적마다 다른 박자로 길어졌다 짧아짐).
func _heel(e: Enemy, d: TroopLinkData) -> void:
	var r := e.body_radius
	var back := -e.velocity.normalized()
	var beat := 0.75 + 0.25 * sin(_clock * 14.0 + float(e.get_instance_id() % 7))
	var foot := to_local(e.global_position) + Vector2(0, r * 0.5) + back * r * 0.9
	var side := back.orthogonal() * r * 0.5
	var al := d.heel_alpha * (0.5 if _hushed else 1.0)
	for i in 2:
		_stroke(foot + side * (1.0 if i == 0 else -1.0), back, r * d.length_k * 0.85 * beat * (1.0 if i == 0 else 0.75), al, d)


static func _curve(a: Vector2, b: Vector2, bow: Vector2, k: float) -> Vector2:
	return a.lerp(b, k) + bow * 4.0 * k * (1.0 - k)


## 한 가닥: 한지빛 가장자리 위에 먹 획 (그림 한 장, 같은 묶음).
func _stroke(from: Vector2, dir: Vector2, length: float, k: float, d: TroopLinkData, width_k := -1.0) -> void:
	if k <= 0.01 or length < 2.0:
		return
	var w := length * (width_k if width_k > 0.0 else d.width_k)
	var xf := Transform2D(dir.angle(), from)
	var c := w * d.core_k
	_batch.stamp(xf, Rect2(0.0, -w * 0.5, length, w), Color(Ink.PAPER, d.alpha * k))
	_batch.stamp(xf, Rect2(length * 0.05, -c * 0.5, length * 0.8, c), Color(Ink.INK, d.alpha * k))
