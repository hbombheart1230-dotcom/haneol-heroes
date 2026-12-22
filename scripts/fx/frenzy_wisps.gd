class_name FrenzyWisps
extends Node2D
## 광폭 기운 (FrenzyWispData): 몸 뒤에서 피어오르는 붓획. 가만히 있으면 잔잔히 위로, 걸으면 뒤로 끌리고, 휘두르기 직전 모였다가 치는 순간 풀린다.
## 획마다 자리·굵기·휨이 달라 같은 획이 되풀이돼 보이지 않는다 (그림 난수 VfxRng만). 모든 획 = 띠 한 묶음 = 그리기 호출 1.
## 시뮬(GameTime.clock)에는 붙지 않는다.

const NAME := "FrenzyWisps"
const SHADER := preload("res://shaders/ink_stroke.gdshader")

var enemy: Enemy
var data: FrenzyWispData
## 획: {pts: [{p, t}], head, ang, speed, born, draw, w, seed, k}. p = 적 기준 자리.
var _list: Array[Dictionary] = []
var _clock := 0.0
var _next := 0.0
var _was := Vector2.ZERO
var _strikes := 0
var _spots: Array[Vector2] = []
var _strip := BrushStrip.new()


static func attach(e: Enemy, d: FrenzyWispData) -> FrenzyWisps:
	if e == null or d == null or d.count <= 0 or GameTime.clock.is_valid():
		return null
	var n := FrenzyWisps.new()
	n.name = NAME
	n.enemy = e
	n.data = d
	n._was = e.global_position
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("dissolve", 1.0)
	n.material = m
	e.add_child(n)
	e.move_child(n, 0)  # 몸 뒤
	return n


## 눈에 보이는 몸 (x 반 너비, y 키).
func _body() -> Vector2:
	return data.body_k * enemy.body_radius * EnemySprite.look(enemy)


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		_list.clear()
		VfxDecals.redraw_if(self, false)
		return
	_clock += delta
	var body := _body()
	var moved := enemy.global_position - _was
	_was = enemy.global_position
	if moved.length() > body.y:  # 순간 이동·판 되돌림: 획이 멀리 남지 않게
		moved = Vector2.ZERO
	var a := enemy.attack
	var pull := 0.0
	if a and a.state == EnemyAttack.State.WINDUP and a.windup_left() <= data.gather:
		pull = data.gather_pull * delta
	var hit := a != null and a.strikes > _strikes
	_strikes = a.strikes if a else 0
	step(delta, moved, pull, body)
	if hit:
		for i in data.release_count:
			_spawn(body, true)
	_next -= delta
	if _next <= 0.0 and pull <= 0.0 and _list.size() < data.count + data.release_count:
		_spawn(body, false)
		_next = (data.draw_time.y + data.dry_time) / maxf(data.count, 1.0) * VfxRng.range_f(0.7, 1.3)
	VfxDecals.redraw_if(self, not _list.is_empty())


## 한 걸음: 획 머리가 나아가고, 몸이 움직인 만큼 뒤로 끌리고, 모일 때는 가슴 쪽으로, 다 마른 획은 뺀다.
func step(delta: float, moved: Vector2, pull: float, body: Vector2) -> void:
	var chest := Vector2(0, -body.y * 0.5)
	var kept: Array[Dictionary] = []
	for w in _list:
		var age: float = _clock - float(w["born"])
		var pts: Array = w["pts"]
		for q: Dictionary in pts:
			q["p"] = (q["p"] as Vector2 - moved * data.drag).lerp(chest, minf(pull, 0.5))
		w["head"] = ((w["head"] as Vector2) - moved * data.drag).lerp(chest, minf(pull, 0.5))
		if age < float(w["draw"]):
			var lean := clampf(-moved.x / maxf(delta, 0.001) * 0.0012, -0.6, 0.6)
			var ang: float = float(w["ang"]) + lean + deg_to_rad(data.sway_deg) * sin(_clock * TAU * data.sway_hz * 0.6 + float(w["seed"]) * 0.12)  # 한 바람에 같이 휜다 (제각각 휘면 획끼리 엇갈려 나뭇가지처럼 보였다)
			w["head"] = (w["head"] as Vector2) + Vector2.from_angle(ang) * float(w["speed"]) * delta
			pts.append({"p": w["head"], "t": _clock})
		while not pts.is_empty() and _clock - float(pts[0]["t"]) > data.dry_time:
			pts.pop_front()
		if not pts.is_empty():
			kept.append(w)
	_list = kept


## 새 획: 발치나 어깨, 바로 앞 두 획과 먼 자리에서. loose = 치는 순간 풀리는 획 (바깥으로 빠르게).
func _spawn(body: Vector2, loose: bool) -> void:
	var at := Vector2.ZERO
	for i in 6:
		at = spot(body, VfxRng.f(), VfxRng.f(), VfxRng.f(), VfxRng.f(), data.foot_share)
		if _spots.all(func(s: Vector2) -> bool: return s.distance_to(at) > body.x * 0.45):
			break
	_spots.append(at)
	if _spots.size() > 2:
		_spots.pop_front()
	var draw_s := VfxRng.range_f(data.draw_time.x, data.draw_time.y) * (0.6 if loose else 1.0)
	var low := at.y > -body.y * 0.4
	var out := signf(at.x) * (0.55 if loose else (0.02 if low else 0.22))
	_list.append({"pts": [{"p": at, "t": _clock}], "head": at, "ang": -PI * 0.5 + out + VfxRng.range_f(-0.06, 0.06),
		"speed": body.y * VfxRng.range_f(data.length.x, data.length.y) * (1.0 if low else data.shoulder_length) / draw_s * (data.release_speed * 0.6 if loose else 1.0),
		"born": _clock, "draw": draw_s, "w": body.y * VfxRng.range_f(data.width.x, data.width.y), "seed": VfxRng.range_f(0.0, TAU),
		"k": VfxRng.range_f(0.7, 1.0)})


## 순수: 0~1 넷 → 획이 나는 자리 (몸 가장자리 둘레, 몸 기준).
static func spot(body: Vector2, which: float, side: float, x: float, y: float, foot_share: float) -> Vector2:
	var s := -1.0 if side < 0.5 else 1.0
	if which < foot_share:
		return Vector2(s * body.x * lerpf(0.5, 0.92, x), -body.y * lerpf(0.0, 0.22, y))
	return Vector2(s * body.x * lerpf(0.55, 0.9, x), -body.y * lerpf(0.5, 0.72, y))


func _draw() -> void:
	if data.tex == null:
		return
	_strip.clear()
	for w in _list:
		_stroke(w, float(w["w"]), data.ink, 0.0)
	if data.ember.a > 0.0 and data.ember_width > 0.0:
		for w in _list:
			_stroke(w, float(w["w"]) * data.ember_width, Color(data.ember, data.ember.a * float(w["k"])), 0.37)
	if not _strip.indices.is_empty():
		_strip.flush(self, data.tex)


## 획 하나: 꼬리(오래된 점)는 마르며 옅고 가늘게, 머리도 가늘게 풀린다. shift = 붓 결을 어긋나게 읽는 자리 (안쪽 결).
func _stroke(w: Dictionary, wide: float, c: Color, shift: float) -> void:
	var pts: Array = w["pts"]
	var n := pts.size()
	if n < 3:
		return
	_strip.cut()
	for i in n:
		var s := float(i) / (n - 1)  # 0 꼬리 → 1 머리
		var dir := ((pts[mini(i + 1, n - 1)]["p"] as Vector2) - (pts[maxi(i - 1, 0)]["p"] as Vector2)).normalized()
		var half := dir.orthogonal() * wide * 0.5 * taper(s)
		var wet := 1.0 - (_clock - float(pts[i]["t"])) / data.dry_time
		var cc := Color(c, c.a * clampf(wet * 1.3, 0.0, 1.0))
		var p: Vector2 = pts[i]["p"]
		_strip.pair(p - half, p + half, shift + (1.0 - s) * 0.6, cc, cc)


## 획 굵기 (0 꼬리 → 1 머리): 두 끝이 가늘고 머리 쪽 3분의 1에서 가장 굵다.
static func taper(s: float) -> float:
	return smoothstep(0.0, 0.6, s) * (1.0 - smoothstep(0.72, 1.0, s) * 0.92)


## 시험용: 떠 있는 획 수.
func alive() -> int:
	return _list.size()
