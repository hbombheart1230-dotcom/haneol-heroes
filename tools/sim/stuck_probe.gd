class_name StuckProbe
extends RefCounted
## 탐침 (probe/pockets-ap만, 합치지 말 것 — 2026-12-04 막는 원 주머니 찾기): 영웅 갇힘·적 낌 자리를 찍는다.
## - [vs-stuck-hero]: 영웅이 4초 동안 10px도 못 움직였는데 가장 가까운 적이 220px 밖 (봇은 다가가려 한다).
## - [vs-stuck-e]: 적이 5초 동안 6px도 못 움직였고 영웅에서 600px 밖 (쏘는 거리보다 멀다), 죽는 중 아님. 적마다 한 번.
## 같은 판·같은 50px 칸은 한 번만. 각 줄에 300px 안 막는 원 (중심·반지름·테두리까지 거리).

const STEP := 1.0
const HERO_WIN := 4.0
const HERO_MOVE := 10.0
const HERO_NEAR := 220.0
const E_WIN := 5.0
const E_MOVE := 6.0
const E_FAR := 600.0

var _tag := ""
var _next := 0.0
var _hero: Array = []  # [시각, 자리]
var _enemies := {}  # id → [시각, 자리, 찍음]
var _seen := {}


func _init(tag: String) -> void:
	_tag = tag


func check(m: Node) -> void:
	var now: float = m.state.elapsed
	if now < _next or m.is_choosing():
		return
	_next = now + STEP
	var p: Player = m.player
	var hp := p.global_position
	var circ := _circles(m)
	var near_d := INF
	var alive := {}
	for c in m.spawner.get_children():
		if not (c is Enemy):
			continue
		var e := c as Enemy
		if EnemyDeathPose.of(e) != null or e.is_queued_for_deletion():
			continue
		var id := e.get_instance_id()
		alive[id] = true
		var d := e.global_position.distance_to(hp)
		near_d = minf(near_d, d)
		var rec: Array = _enemies.get(id, [now, e.global_position, false])
		if e.global_position.distance_to(rec[1]) > E_MOVE:
			rec = [now, e.global_position, rec[2]]
		elif not rec[2] and now - float(rec[0]) >= E_WIN and d > E_FAR:
			rec[2] = true
			_print("e", e.global_position, circ, "%s formation %d dist %d" % [e.data.id if e.data else e.name, e.formation_slot, roundi(d)], now)
		_enemies[id] = rec
	for id in _enemies.keys():
		if not alive.has(id):
			_enemies.erase(id)
	if _hero.is_empty() or hp.distance_to(_hero[1]) > HERO_MOVE:
		_hero = [now, hp]
	elif now - float(_hero[0]) >= HERO_WIN and near_d > HERO_NEAR and near_d < INF and not p.is_dashing():
		_print("hero", hp, circ, "near enemy %d hp %d" % [roundi(near_d), p.health.current], now)
		_hero = [now, hp]


func _print(kind: String, at: Vector2, circ: PackedVector3Array, extra: String, now: float) -> void:
	var key := "%s %d %d" % [kind, roundi(at.x / 50.0), roundi(at.y / 50.0)]
	if _seen.has(key):
		return
	_seen[key] = true
	var near: Array = []
	for c in circ:
		var d := at.distance_to(Vector2(c.x, c.y))
		if d < 300.0:
			near.append("(%d,%d r%d edge %d)" % [roundi(c.x), roundi(c.y), roundi(c.z), roundi(d - c.z)])
	print("[vs-stuck-%s] %s: t %.1f pos %s %s | %s" % [kind, _tag, now, str(at.round()), extra, " ".join(near)])


static func _circles(m: Node) -> PackedVector3Array:
	var arena := m.get_node_or_null("Arena") as Arena
	return arena.obstacles.circles if arena and arena.obstacles else PackedVector3Array()
