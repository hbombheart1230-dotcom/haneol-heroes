class_name FrenzyRing
extends Node2D
## 광폭 외침 먹 고리 (FrenzyRingData, 사용자 12-17): 우두머리가 광폭 외침(BossFrenzyRoar.roaring) 중인 동안 판 시간 every초마다
## 고리를 퍼뜨리고 (그림은 FxLayer 고리 — 이 노드가 고리 자리·시각을 정해 그림과 피해가 늘 같다), 고리 안의 영웅을 작게 다치게 한다 (12-23 안쪽 전부).
## 무대 장치 무리(StageHazards)의 자식이라 봇이 flee_dir로 비키고, 연타 전진(StepGuard)이 step_danger_at으로 피한다.
## 시뮬에도 같은 판정 (그림만 게임에서). 외침이 끝나고 고리가 다 사라지면 스스로 빠진다.

const DATA_PATH := "res://data/combat/frenzy_ring.tres"
const WASH := preload("res://assets/vfx/ink_wash_rect.png")
const META := &"frenzy_ring_node"

static var data_override: FrenzyRingData = null
static var _data: FrenzyRingData

var boss: Enemy
var player: Player
var data: FrenzyRingData
## 고리들: {c: 가운데, r: 바깥 반지름, t: 나이, hit: 이미 다치게 함}
var pulses: Array[Dictionary] = []
var hits := 0
var _next := 0.0
var _grace := 0.0
## 외침이 시작된 뒤 지난 시간 (first_hit 전엔 그림만).
var _age := 0.0
var _r := 0.0
var _tone := Color(0, 0, 0, 0)


static func ring_data() -> FrenzyRingData:
	if data_override:
		return data_override
	if _data == null:
		_data = load(DATA_PATH) as FrenzyRingData
	return _data


## 매 틱 (BossFrenzyRoar.tick): 외침 중이면 이 우두머리의 고리 노드를 붙인다 (한 번).
static func ensure(e: Enemy) -> void:
	if not is_instance_valid(e) or not BossFrenzyRoar.roaring(e) or e.has_meta(META) or not e.is_inside_tree():
		return
	var d := ring_data()
	if d == null:
		return
	var n := FrenzyRing.new()
	n.name = "FrenzyRing"
	n.boss = e
	n.data = d
	var host := e.get_tree().get_first_node_in_group(StageHazards.GROUP) as StageHazards
	n.player = host.player if host and host.player else MetaRef.valid(e.target) as Player
	n._tone = tone_of(e)
	n._r = reach(e, d)
	e.set_meta(META, n)
	(host if host else e.get_parent()).add_child(n)


## 고리 바깥 반지름 (순수 계산): 몸 × 크기 × scale, min_radius ~ max_radius.
static func reach(e: Enemy, d: FrenzyRingData) -> float:
	var r := maxf(e.body_radius * EnemySprite.look(e) * d.scale, d.min_radius)
	return minf(r, d.max_radius) if d.max_radius > 0.0 else r


## 대장 원소색 (없으면 투명 = 예전 먹 고리).
static func tone_of(e: Enemy) -> Color:
	var fx := e.data.attack_fx if e and e.data else null
	return fx.element_set().frenzy_ring if BossElementFx.on(fx) else Color(0, 0, 0, 0)


func _physics_process(delta: float) -> void:
	_age += delta
	var live := is_instance_valid(boss) and BossFrenzyRoar.roaring(boss)
	if live:
		_next -= delta
		if _next <= 0.0:
			_next += data.every
			_spawn()
	_grace = maxf(_grace - delta, 0.0)
	for p in pulses:
		p["t"] = float(p["t"]) + delta
	pulses = pulses.filter(func(p: Dictionary) -> bool: return float(p["t"]) < data.life)
	_check_hero()
	if _tone.a > 0.0 and not GameTime.clock.is_valid():
		queue_redraw()
	if not live and pulses.is_empty():
		if is_instance_valid(boss):
			boss.remove_meta(META)
		queue_free()


func _spawn() -> void:
	var r := reach(boss, data)
	pulses.append({"c": boss.global_position, "r": r, "t": 0.0, "hit": false})
	var fb := Feedback.instance
	if fb == null or fb.fx == null or GameTime.clock.is_valid():
		return
	if _tone.a > 0.0:  # 원소색이 몸, 먹은 가는 테만 (12-23 사용자 "다 너무 시커멓지 않니")
		fb.fx.add_ring(boss.global_position, r * data.rim_scale, data.art_time(), data.color)
		for k in 2:  # 같은 붓 고리를 다른 각도로 겹쳐 가는 쪽을 메운다
			fb.fx.add_ring(boss.global_position, r, data.art_time(), _tone)
		return
	fb.fx.add_ring(boss.global_position, r, data.art_time(), data.color)
	if data.edge_color.a > 0.0:
		fb.fx.add_ring(boss.global_position, r * data.edge_scale, data.art_time(), data.edge_color, false, true)


## 고리 안쪽 옅은 원소색 번짐 (바닥 위, 몸 아래).
func _draw() -> void:
	if data == null or _tone.a <= 0.0 or data.inner_alpha <= 0.0 or GameTime.clock.is_valid():
		return
	for p in pulses:
		var k := float(p["t"]) / maxf(data.art_time(), 0.01)
		if k < 1.0:
			InkPaint.wash(self, to_local(p["c"]), radius_at(float(p["r"]), float(p["t"]), data), Color(_tone, data.inner_alpha * (1.0 - k)))


## 고리의 지금 바깥 반지름 (FxLayer 'ring'과 같은 퍼짐, 순수 계산).
static func radius_at(r: float, t: float, d: FrenzyRingData) -> float:
	var g := 1.0 if d.grow <= 0.0 else 1.0 - pow(1.0 - clampf(t / d.grow, 0.0, 1.0), 2.0)
	return r * (d.grow_from + (1.0 - d.grow_from) * g)


## p(몸 반지름 rad)가 이 고리의 다치는 자리에 있는가 (순수 계산).
static func touches(p: Dictionary, at: Vector2, rad: float, d: FrenzyRingData) -> bool:
	if float(p["t"]) > d.life * d.hit_until:
		return false
	var r := radius_at(float(p["r"]), float(p["t"]), d)
	var dist := at.distance_to(p["c"])
	return dist + rad >= r * d.band_in and dist - rad <= r * d.band_out


func _check_hero() -> void:
	if not data.enabled or _age < data.first_hit_for(_r) or _grace > 0.0 or player == null or not is_instance_valid(player):
		return
	for p in pulses:
		if bool(p["hit"]) or not touches(p, player.global_position, player.body_radius, data):
			continue
		p["hit"] = true
		HitLog.cur = boss if is_instance_valid(boss) else null  # 맞은 기록과 밀리는 쪽: 대장에게서 바깥으로
		var hurt := player.apply_hit(data.hero_damage, &"frenzy_ring")
		HitLog.cur = null
		if hurt:
			hits += 1
			_grace = data.grace
			_splash(player.global_position)
		return


func _splash(at: Vector2) -> void:
	var fb := Feedback.instance
	if fb and fb.fx and not GameTime.clock.is_valid():
		fb.fx.add_fall(WASH, at, at, data.splash_time, data.splash_size, 0.0, _tone if _tone.a > 0.0 else data.splash_color)


## 봇: 퍼지는 고리 띠 안이거나 외침 중 고리가 닿을 자리(바깥 반지름 안)면 우두머리에서 바깥으로.
func flee_dir(p: Vector2, rad: float) -> Vector2:
	if not data.enabled or not is_instance_valid(boss):
		return Vector2.ZERO
	var r := reach(boss, data)
	var c := boss.global_position
	var live := BossFrenzyRoar.roaring(boss)
	for q in pulses:
		if touches(q, p, rad + 20.0, data):
			c = q["c"]
			live = true
	if not live or p.distance_to(c) > r * data.band_out + rad + 30.0:
		return Vector2.ZERO
	var d := p - c
	return d.normalized() if d.length() > 1.0 else Vector2.DOWN


## 연타 전진: 고리 안에 들어서는 자리면 위험.
func step_danger_at(p: Vector2, rad: float) -> bool:
	if not data.enabled:
		return false
	for q in pulses:
		if touches(q, p, rad, data):
			return true
	return false
