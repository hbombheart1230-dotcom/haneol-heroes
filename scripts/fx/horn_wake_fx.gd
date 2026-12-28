class_name HornWakeFx
extends Node2D
## 뿔나팔이 아군을 깨우는 그림 (HornWakeData, 요동 지옥): 부는 동안 소리 결이 자람 → 깨우는 순간 닿음 → 깨어난 적의 발밑 자국.
## 획은 거인 기운과 같은 것 (AuraStrokes), 재료마다 한 묶음이라 그리기 호출은 많아야 셋. 몸 아래 층.

const SHADER := preload("res://shaders/aura_ramp.gdshader")
const META := &"horn_wake_fx"  ## 부는 적이 지금 자라게 하는 소리 결 [HornWakeFx]
enum State { GROW, ARRIVE, LEAVE, CUT }

var strokes := AuraStrokes.new()
var _tex: Texture2D
var _batch := BrushStrip.new()
var _look: HornWakeData
## 가닥마다: 자라기 시작하는 때, 입에서 떨어진 거리, 갈 적, 그 적을 놓쳤나.
var _starts := PackedFloat32Array()
var _from := PackedFloat32Array()
var _to: Array[WeakRef] = []
var _lost := PackedByteArray()
var _mouth := Vector2.ZERO
var _state := State.LEAVE
var _alpha := 1.0
var _horn: WeakRef = null
var _k := 0.0  ## 부는 시간의 몫 (GROW), 닿는 몫 (ARRIVE)


## 부는 동안 매 틱: 처음이면 결을 놓고, 부는 만큼 자라게 한다. 갈 곳(기절한 적)이 없으면 없다.
static func blow(horn: Enemy, d: HornWakeData, k: float) -> void:
	if d == null:
		return
	var live := _growing(horn)
	if live.is_empty() and k <= d.start_by:
		live = _sound(horn, EnemyAura.sleepers(horn), d)
	for fx in live:
		fx._k = k
		fx._aim()


## 깨우는 순간: 자라던 결이 닿고 (불다 끊긴 뒤가 아니라면), 깨어난 적마다 발밑 자국.
static func wake(horn: Enemy, woken: Array[Enemy], d: HornWakeData) -> void:
	if d == null:
		return
	var live := _growing(horn)
	if horn.has_meta(META):
		horn.remove_meta(META)
	for fx in live:
		fx._state = State.CUT if woken.is_empty() else State.ARRIVE
		fx._k = 0.0
		for i in fx._to.size():  # 부는 사이 스스로 깨거나 쓰러지거나 둘레를 벗어난 적에게는 닿지 않는다
			fx._lost[i] = 0 if woken.has(fx._to[i].get_ref()) else 1
	if woken.is_empty() or horn.get_parent() == null:
		return
	var foot := _layer(horn, d.foot, d)
	for i in mini(woken.size(), d.foot_max):
		var e := woken[i]
		var to := Vector2(1.0 if i % 2 == 0 else -1.0, 0.0) * e.body_radius * d.foot_len  # 번갈아 긋는다
		foot.strokes.add(d.foot, e.global_position + Vector2(0, e.body_radius * d.foot_down) - to * d.foot_mid, to, 0.06,
			d.foot_widths[i % d.foot_widths.size()])
		foot.strokes.items[-1]["age"] = -d.arrive


static func _growing(horn: Enemy) -> Array[HornWakeFx]:
	var out: Array[HornWakeFx] = []
	for fx: Variant in horn.get_meta(META, []):
		if is_instance_valid(fx) and (fx as HornWakeFx)._state == State.GROW:
			out.append(fx)
	return out


static func _sound(horn: Enemy, asleep: Array[Enemy], d: HornWakeData) -> Array[HornWakeFx]:
	var out: Array[HornWakeFx] = []
	var mouth := horn.global_position + Vector2(0, -horn.body_radius * d.mouth_up)
	var to := spread(mouth, asleep, d.ways.size())
	for i in to.size():
		if i < 2:  # 첫 가닥은 말린 결, 둘째부터는 곧은 결 한 묶음
			out.append(_layer(horn, d.curl if i == 0 else d.plain, d))
		var fx := out[-1]
		var w := d.ways[i]
		fx.strokes.add(d.curl if i == 0 else d.plain, mouth, Vector2.DOWN, w.y, w.z)
		fx._to.append(weakref(to[i]))
		fx._from.append(w.x)
		fx._lost.append(0)
		fx._starts.append(w.w)
		fx._state = State.GROW
		fx._horn = weakref(horn)
		fx._mouth = mouth
	horn.set_meta(META, out)
	return out


static func _layer(horn: Enemy, s: AuraStrokeSet, d: HornWakeData) -> HornWakeFx:
	var fx := HornWakeFx.new()
	fx.top_level = true  # 획의 자리 = 세상 자리
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	fx._look = d
	fx._tex = s.painted
	fx.material = AuraStrokes.material_of(s)
	horn.get_parent().add_child(fx)
	return fx


## 소리 결이 갈 적: 둘레를 고르게 (방향 차례로 늘어놓고 n명).
static func spread(from: Vector2, foes: Array[Enemy], n: int) -> Array[Enemy]:
	var all := foes.duplicate()
	all.sort_custom(func(a: Enemy, b: Enemy) -> bool: return (a.global_position - from).angle() < (b.global_position - from).angle())
	var out: Array[Enemy] = []
	for i in mini(n, all.size()):
		out.append(all[i * all.size() / mini(n, all.size())])
	return out


## 결이 갈 적의 지금 자리로 (밀려나면 따라간다).
func _aim() -> void:
	for i in _to.size():
		var e := _to[i].get_ref() as Enemy
		if e == null or e.health.is_dead():
			continue
		var way := e.global_position + Vector2(0, e.body_radius) - _mouth
		var n := way.normalized()
		strokes.items[i]["o"] = _mouth + n * _from[i]
		strokes.items[i]["to"] = n * maxf(way.length() * _look.reach - _from[i], _from[i])


## 아직 불고 있나 (맞아 끊기거나 쓰러지면 아니다).
func _blowing() -> bool:
	var e := _horn.get_ref() as Enemy if _horn else null
	return e != null and not e.health.is_dead() and EnemyAura.blowing(e)


## 가닥 i가 그어진 몫 (0~1): 부는 동안 grown까지, 깨우면 끝까지.
func length_of(i: int) -> float:
	if _state == State.ARRIVE:
		return lerpf(_look.grown, 1.0, minf(_k, 1.0))
	return clampf((_k - _starts[i]) / maxf(1.0 - _starts[i], 0.01), 0.0, 1.0) * _look.grown


func _process(delta: float) -> void:
	if _state == State.GROW and not _blowing():
		_state = State.CUT
	match _state:
		State.LEAVE:
			strokes.step(delta)
		State.CUT:  # 불다 끊김: 자라던 데서 멎어 곧 옅어진다
			_alpha -= delta / maxf(_look.cut, 0.001)
		_:
			_k += delta / maxf(_look.arrive, 0.001) if _state == State.ARRIVE else 0.0
			for i in strokes.items.size():
				if _lost[i]:  # 놓친 가닥은 자라던 데서 옅어진다
					strokes.items[i]["a"] = maxf(float(strokes.items[i]["a"]) - delta / maxf(_look.arrive, 0.001), 0.0)
					continue
				# AuraStrokes.drawn(1-(1-k)²)의 거꾸로: 그어진 몫이 length_of가 되는 나이
				strokes.items[i]["age"] = float(strokes.items[i]["on"]) * (1.0 - sqrt(1.0 - length_of(i)))
			if _state == State.ARRIVE and _k >= 1.0:
				_state = State.LEAVE  # 닿았다: 이제부터 머물다 마른다
	if strokes.items.is_empty() or _alpha <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_batch.clear()
	strokes.paint(_batch, _alpha)
	_batch.flush(self, _tex)
