class_name PilsalIceSink
extends Node2D
## 모용희 기꺾의 까닭 (사용자 12-23 '당위성'): 도장이 그의 발밑 얼음을 받치고 있었다. 하나 깰 때마다 발밑에 금이 뻗고, 다 깨면 얼음이 꺼져
## 허리띠 아래까지만 빠진 채 (상반신은 다 물 밖, 덜 숙인 자세 pose — 사용자 12-24) 기꺾 동안 출렁이다, 끝나면 솟구쳐 나온다. 판정·시간은 그대로 (그림만). 모두 붓 획 — 새 그림 없음.
## 빠짐 = 몸 그림을 내리고(depth, EnemySprite) 물 높이 아래를 안 그린다(enemy_live 셰이더 water_uv). 물은 몸 뒤 칸, 깨진 얼음 가장자리는 몸 앞.

const META := &"pilsal_ice_sink"
const INK := Color(0.05, 0.08, 0.12)
const WATER := Color(0.06, 0.13, 0.19)
const ICE := Color(0.9, 0.97, 1.0)

var boss: WeakRef
var data: PilsalIceSinkData  # 맞춤 값 (data/fx/murongxi_ice_sink.tres)
var stages: Array[float] = []  # 금 벌마다 시작한 때
var fell_at := -1.0
var rose_at := -1.0
var _t := 0.0
var _back: Node2D
var _front_ink := StrokeBatch.new()  # 앞·뒤 칸마다 그리기 한 번
var _back_ink := StrokeBatch.new()
var last_calls := 0
var _given := 0.0  # 몸 그림에 마지막으로 준 깊이


static func of(e: Enemy) -> PilsalIceSink:
	return MetaRef.live(e, META) as PilsalIceSink if e else null


## 지금 몸 그림을 내릴 px (EnemySprite).
static func depth(e: Enemy) -> float:
	if not e.has_meta(META):
		return 0.0
	var n := of(e)
	if n == null or EnemySprite3D.rig_of(e) == null:  # 3D 그림이 아니면 물 아래를 가릴 수 없다: 내리지 않음
		return 0.0
	n._given = n.sunk()
	return n._given


## 빠진 동안 기꺾 자세를 숙이는 정도 (BreakSlump, 1 = 그대로).
static func pose(e: Enemy) -> float:
	if not e.has_meta(META):
		return 1.0
	var n := of(e)
	return n.data.pose if n and n.fell_at >= 0.0 else 1.0


## 도장 하나가 깨졌다.
static func crack(e: Enemy, how: PilsalIceSinkData) -> void:
	if GameTime.clock.is_valid() or how == null or e == null or e.get_parent() == null:
		return
	var n := of(e)
	if n == null:
		n = PilsalIceSink.new()
		n.boss = weakref(e)
		n.data = how
		e.get_parent().add_child(n)
		n.global_position = Vector2.ZERO
		e.set_meta(META, n)
	n.stages.append(n._t)
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 1.5)
		Feedback.instance.add_trauma(0.2)


## 기꺾이 열렸다: 금이 가 있던 얼음이 꺼진다.
static func on_break(e: Enemy) -> void:
	var n := of(e)
	if n == null or n.fell_at >= 0.0 or not BossBreak.broken(e):
		return
	n.fell_at = n._t
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 0.6)
		Feedback.instance.add_trauma(0.7, Vector2(0, 1))


func _ready() -> void:
	_back = Node2D.new()  # 물과 금: 몸 뒤 (무리의 첫 자식)
	_back.draw.connect(_draw_back)
	get_parent().add_child.call_deferred(_back)
	get_parent().move_child.call_deferred(_back, 0)


func _exit_tree() -> void:
	if is_instance_valid(_back):
		_back.queue_free()
	var e := _boss()
	if e:
		e.remove_meta(META)
		_water_line(e, 2.0)


func _boss() -> Enemy:
	var e := boss.get_ref() as Enemy if boss else null
	return e if e and is_instance_valid(e) else null


## 순수: 빠진 몫 — 확 꺼졌다가 조금 떠오르며 출렁이고(0~1.08), 끝나면 솟는다.
static func sink_k(d: PilsalIceSinkData, since_fall: float, since_rise: float) -> float:
	if since_fall < 0.0:
		return 0.0
	if since_rise >= 0.0:
		return 1.0 - ease(clampf(since_rise / d.rise_time, 0.0, 1.0), 0.35)
	var k := clampf(since_fall / d.drop_time, 0.0, 1.0)
	if k < 1.0:
		return k * k * (1.0 + d.bob)
	var after := since_fall - d.drop_time
	return 1.0 + d.bob * cos(after * TAU * d.bob_rate) * exp(-after * d.bob_calm) + 0.02 * sin(after * TAU * 0.7)


func k_now() -> float:
	return sink_k(data, _t - fell_at if fell_at >= 0.0 else -1.0, _t - rose_at if rose_at >= 0.0 else -1.0)


func sunk() -> float:
	var e := _boss()
	return _tall(e) * data.depth * k_now() if e else 0.0


## 몸 그림이 보이는 키 (px). 거대해진 몸(GiantForm)도 허리까지.
static func _tall(e: Enemy) -> float:
	var big := EnemySprite.look(e) / maxf(CommanderSize.look(e.data), 0.01)
	return (e.data.look_size * 2.0 if e.data and e.data.look_size > 0.0 else e.body_radius * 4.0) * big


func _process(delta: float) -> void:
	_t += delta
	var e := _boss()
	if e == null or e.health == null or e.health.is_dead():
		if e and is_instance_valid(e.sprite):  # 쓰러진 대장은 자세를 더 안 고친다 (EnemyRetreat): 내린 만큼 되돌려 땅 위에서 물러나게
			e.sprite.position.y -= _given
		_given = 0.0
		queue_free()
		return
	z_index = PilsalPayoff.layer_of(e)
	if fell_at < 0.0:
		if not BossPilsalAnswer.answering(e) and not BossBreak.broken(e) and _t - stages[stages.size() - 1] > data.crack_linger:
			queue_free()  # 못 푼 필살: 금만 남기고 사라짐
			return
	elif rose_at < 0.0 and not BossBreak.broken(e):
		rose_at = _t
	elif rose_at >= 0.0 and _t - rose_at > data.rise_time + data.fade_time:
		queue_free()
		return
	_water_line(e, line_uv(e) if fell_at >= 0.0 and k_now() > 0.01 else 2.0)
	queue_redraw()
	if is_instance_valid(_back):
		_back.queue_redraw()


## 물 높이가 몸 그림의 어디쯤인가 (UV.y).
static func line_uv(e: Enemy) -> float:
	var s := e.sprite
	if not is_instance_valid(s) or s.sprite_frames == null:
		return 2.0
	var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame)
	if tex == null:
		return 2.0
	var h := tex.get_height() * absf(s.global_scale.y)
	var top := s.global_position.y + s.offset.y * s.global_scale.y - (h * 0.5 if s.centered else 0.0)
	return (e.global_position.y + 4.0 - top) / maxf(h, 1.0)


static func _water_line(e: Enemy, uv: float) -> void:
	var m := e.sprite.material as ShaderMaterial if is_instance_valid(e.sprite) else null
	if m:
		m.set_shader_parameter(&"water_uv", uv)


## 순수: s번째 벌 i번째 금의 꺾인 길 (난수 없음). 벌이 늘수록 길고 사이를 메운다.
static func ray(s: int, i: int, r: float, rays: int) -> PackedVector2Array:
	var a := TAU * (float(i) + 0.5 * (s % 2)) / rays + 0.35
	var long := r * (1.5 + 0.75 * s) * (0.8 + 0.2 * float((i * 3 + s) % 4) / 3.0)
	var out := PackedVector2Array([Vector2.from_angle(a) * r * 0.35 * Vector2(1.0, 0.5)])
	for k in range(1, 5):
		var bend := 0.26 * (1.0 if (k + i) % 2 == 0 else -1.0)
		out.append(Vector2.from_angle(a + bend) * long * (float(k) / 4.0) * Vector2(1.0, 0.5))
	return out


## 몸 뒤: 금 (뻗어 나감) · 꺼진 자리의 물.
func _draw_back() -> void:
	var e := _boss()
	if e == null:
		return
	var c := e.global_position
	var r := e.body_radius * e.size_mult
	var f := 1.0 - clampf((_t - rose_at - data.rise_time) / data.fade_time, 0.0, 1.0) if rose_at >= 0.0 else 1.0
	for s in stages.size():
		var on := clampf((_t - stages[s]) / data.crack_time, 0.0, 1.0) * 4.0
		for i in data.crack_rays:
			var p := ray(s, i, r, data.crack_rays)
			for k in 4:
				if on <= k:
					break
				var to := p[k].lerp(p[k + 1], minf(on - k, 1.0))
				var w := (13.0 - 2.4 * k) * (1.0 + 0.2 * s)
				_back_ink.along(InkPaint.STROKE, c + p[k], c + to, w, Color(INK, 0.85 * f), 0.08)
				_back_ink.along(InkPaint.STROKE, c + p[k] + Vector2(1.5, 2.5), c + to + Vector2(1.5, 2.5), w * 0.4, Color(ICE, 0.9 * f), 0.08)
	var k := clampf(k_now() * 1.6, 0.0, 1.0)
	if fell_at < 0.0 or k <= 0.0:
		last_calls = _back_ink.flush(_back)
		return
	var wide := r * data.water_wide * k
	for i in 7:  # 물: 가로로 쓸어 놓은 짙은 획 (위아래는 짧고 가운데가 길다)
		var v := lerpf(-1.0, 1.0, float(i) / 6.0)
		var half := wide * sqrt(maxf(1.0 - v * v * 0.8, 0.0))
		var y := v * wide * 0.42
		var sway := 7.0 * sin(_t * 3.1 + i * 1.3)
		_back_ink.along(InkPaint.STROKE, c + Vector2(-half + sway, y), c + Vector2(half + sway, y), wide * 0.3, Color(WATER, 0.94 * f), 0.05)
	last_calls = _back_ink.flush(_back)


## 몸 앞: 허리를 두른 물결 획과 솟은 얼음 조각 획, 꺼질 때 튀는 물방울 획.
func _draw() -> void:
	var e := _boss()
	if e == null or fell_at < 0.0:
		return
	var k := clampf(k_now() * 1.4, 0.0, 1.0)
	if k <= 0.02:
		return
	var c := e.global_position + Vector2(0, 4.0)
	var r := e.body_radius * e.size_mult
	for i in 2:  # 몸을 감싸고 퍼지는 물결: 앞쪽 반 바퀴를 끊긴 붓 획으로
		var grow := fposmod(_t * data.ripple_rate + 0.5 * i, 1.0)
		var rx := r * lerpf(data.ripple_from, data.ripple_to, grow) * k
		for h in 5:
			if (h + i) % 3 == 2:
				continue  # 끊긴 데
			var a0 := lerpf(0.12, PI - 0.12, h / 5.0)
			var from := c + Vector2(cos(a0) * rx, sin(a0) * rx * 0.36)
			var to := c + Vector2(cos(a0 + 0.62) * rx, sin(a0 + 0.62) * rx * 0.36)
			_front_ink.along(InkPaint.STROKE, from, to, 6.0, Color(ICE, data.ripple_alpha * k * (1.0 - grow)), 0.1)
	for s: Vector3 in data.shards:  # 들린 얼음 조각: 고르지 않게
		var at := c + Vector2(cos(s.x), sin(s.x) * 0.42) * r * data.shard_ring
		var up := Vector2(s.z, -1.0).normalized() * s.y * k
		_front_ink.along(InkPaint.BAR_FILL, at + Vector2(0, 5.0), at + up, 21.0, Color(INK, 0.85 * k))
		_front_ink.along(InkPaint.BAR_FILL, at + Vector2(0, 3.0), at + up * 0.9, 14.0, Color(ICE.darkened(0.12), k))
	_splash(c, r, _t - fell_at - data.drop_time * 0.6)
	if rose_at >= 0.0:
		_splash(c, r * 0.8, _t - rose_at)
	last_calls += _front_ink.flush(self)


func _splash(c: Vector2, r: float, t: float) -> void:
	if t < 0.0 or t > data.splash_time:
		return
	for i in data.splash_drops:
		var a := -PI * 0.5 + lerpf(-1.15, 1.15, float(i) / maxi(data.splash_drops - 1, 1))
		var v := Vector2.from_angle(a) * (data.splash_speed + 90.0 * float((i * 7) % 4))
		var at := c + Vector2(cos(a) * r, 0.0) + v * t + Vector2(0, data.splash_fall * t * t * 0.5)
		var way := (v + Vector2(0, data.splash_fall * t)).normalized()
		_front_ink.along(InkPaint.STROKE, at - way * 22.0, at + way * 8.0, 9.0 * (1.0 - t), Color(ICE, 0.95 * (1.0 - t / data.splash_time)))
