class_name FrenzyRing
extends Node2D
## 광폭 외침 먹 고리 (FrenzyRingData, 사용자 12-17): 우두머리가 광폭 외침(BossFrenzyRoar.roaring) 중인 동안 판 시간 every초마다
## 고리를 퍼뜨리고 (그림은 FxLayer 고리 — 이 노드가 고리 자리·시각을 정해 그림과 피해가 늘 같다), 퍼지는 띠에 닿은 영웅을 작게 다치게 한다.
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
	e.set_meta(META, n)
	(host if host else e.get_parent()).add_child(n)


func _physics_process(delta: float) -> void:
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
	if not live and pulses.is_empty():
		if is_instance_valid(boss):
			boss.remove_meta(META)
		queue_free()


func _spawn() -> void:
	var r := boss.body_radius * EnemySprite.look(boss) * data.scale
	pulses.append({"c": boss.global_position, "r": r, "t": 0.0, "hit": false})
	var fb := Feedback.instance
	if fb and fb.fx and not GameTime.clock.is_valid():  # 그림: FxLayer 붓 고리 (예전 그대로) + 그 밑 옅은 한지빛 테 (어두운 바닥에서 띠가 보이게)
		var el := BossFrenzyAura.element_of(boss)
		if el and el.ring_tex:  # 원소 고리 (12-22): 한지빛 테를 먼저 깔고 그 위에 원소 그림 제 색으로 — 자리·퍼짐·시간은 같다
			if el.ring_paper.a > 0.0:
				fb.fx.add_ring(boss.global_position, r, data.art_time(), el.ring_paper, false, true, el.ring_tex, 2.0 * el.ring_fit * el.ring_paper_scale)
			fb.fx.add_ring(boss.global_position, r, data.art_time(), Color.WHITE, false, false, el.ring_tex, 2.0 * el.ring_fit)
			return
		fb.fx.add_ring(boss.global_position, r, data.art_time(), data.color)
		if el and el.ring_color.a > 0.0:  # 먹 바탕 위 원소색 획 (자리·퍼짐·시간 같음, 12-23)
			fb.fx.add_ring(boss.global_position, r, data.art_time(), el.ring_color)
			return
		if data.edge_color.a > 0.0:
			fb.fx.add_ring(boss.global_position, r * data.edge_scale, data.art_time(), data.edge_color, false, true)


## 고리의 지금 바깥 반지름 (FxLayer 'ring'과 같은 퍼짐, 순수 계산).
static func radius_at(r: float, t: float, d: FrenzyRingData) -> float:
	var g := 1.0 if d.grow <= 0.0 else 1.0 - pow(1.0 - clampf(t / d.grow, 0.0, 1.0), 2.0)
	return r * (d.grow_from + (1.0 - d.grow_from) * g)


## p(몸 반지름 rad)가 이 고리의 다치는 띠에 닿는가 (순수 계산).
static func touches(p: Dictionary, at: Vector2, rad: float, d: FrenzyRingData) -> bool:
	if float(p["t"]) > d.life * d.hit_until:
		return false
	var r := radius_at(float(p["r"]), float(p["t"]), d)
	var dist := at.distance_to(p["c"])
	return dist + rad >= r * d.band_in and dist - rad <= r * d.band_out


func _check_hero() -> void:
	if not data.enabled or _grace > 0.0 or player == null or not is_instance_valid(player):
		return
	for p in pulses:
		if bool(p["hit"]) or not touches(p, player.global_position, player.body_radius, data):
			continue
		p["hit"] = true
		if player.apply_hit(data.hero_damage, &"frenzy_ring"):
			hits += 1
			_grace = data.grace
			_splash(player.global_position)
		return


func _splash(at: Vector2) -> void:
	var fb := Feedback.instance
	if fb and fb.fx and not GameTime.clock.is_valid():
		fb.fx.add_fall(WASH, at, at, data.splash_time, data.splash_size, 0.0, data.splash_color)


## 봇: 퍼지는 고리 띠 안이거나 외침 중 고리가 닿을 자리(바깥 반지름 안)면 우두머리에서 바깥으로.
func flee_dir(p: Vector2, rad: float) -> Vector2:
	if not data.enabled or not is_instance_valid(boss):
		return Vector2.ZERO
	var r := boss.body_radius * EnemySprite.look(boss) * data.scale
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


## 연타 전진: 고리 띠에 들어서는 자리면 위험.
func step_danger_at(p: Vector2, rad: float) -> bool:
	if not data.enabled:
		return false
	for q in pulses:
		if touches(q, p, rad, data):
			return true
	return false
