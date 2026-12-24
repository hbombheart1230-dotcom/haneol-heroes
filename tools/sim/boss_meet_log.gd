class_name BossMeetLog
extends RefCounted
## 12-22 대장 바로가 빼먹는 것 찾기 (도구만, HH_AP_STATE=1일 때 RushAp가 부름):
##  [boss-meet] 우두머리가 나온 순간 — 영웅 경지·체력·내닫기 수, 우두머리 최대 체력·받는 배율·속도·군기 수, 살아 있는 적 종류별 수, 구역.
##  [boss-tl] 우두머리 싸움 5초마다 — 체력 비율·그 5초 깎은 양·막는 중인 시간·꽂힌 군기 수·다른 적 수·영웅 체력.

const STEP := 5.0

static var _boss: Enemy
static var _p: Player
static var _tag := ""
static var _t := 0.0
static var _next := 0.0
static var _hp0 := 0
static var _guard := 0.0
static var _rows: Array = []


static func start(tree: SceneTree, m: Node, e: Enemy, tag: String, seed: int) -> void:
	_boss = e
	_p = m.player
	_tag = "%s seed %d" % [tag, seed]
	_t = 0.0
	_next = STEP
	_hp0 = e.health.current
	_guard = 0.0
	_rows = []
	var d := {"t_run": snappedf(Time.get_ticks_msec() / 1000.0, 0.1), "level": m.progress.level if m.get(&"progress") else -1,
		"hp": [_p.health.current, _p.health.max] if _p and _p.health else [], "dash": _p.dash.charges if _p and _p.dash else -1,
		"boss_hp": [e.health.current, e.health.max], "boss_mult": snappedf(e.damage_mult(), 0.01), "boss_speed": e.get(&"move_speed"),
		"flags": (e.get_meta(BossFrame.PLANTS, []) as Array).size(), "alive": _alive(tree, e), "zone": _zone(m)}
	print("[boss-meet] %s: %s" % [_tag, JSON.stringify(d)])
	if not tree.physics_frame.is_connected(_tick):
		tree.physics_frame.connect(_tick)


static func _alive(tree: SceneTree, boss: Enemy) -> Dictionary:
	var out := {}
	for n in tree.get_nodes_in_group(Enemy.GROUP):
		var x := n as Enemy
		if x == null or x == boss or x.data == null or x.health == null or x.health.is_dead():
			continue
		var k := String(x.data.resource_path.get_file().get_basename())
		out[k] = int(out.get(k, 0)) + 1
	return out


static func _zone(m: Node) -> String:
	for c in m.get_children():
		if c is ZoneHop:
			return str(c.get(&"index"))
	return "-"


static func _tick() -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.health == null:
		_flush()
		return
	var dt := _boss.get_physics_process_delta_time()
	_t += dt
	if GuardIcon.guarding(_boss):
		_guard += dt
	if _boss.health.is_dead() or _t >= _next:
		var tree := _boss.get_tree()
		_rows.append([snappedf(_t, 0.1), snappedf(float(_boss.health.current) / maxf(_boss.health.max, 1), 0.01), _hp0 - _boss.health.current,
			snappedf(_guard, 0.1), (_boss.get_meta(BossFrame.PLANTS, []) as Array).size(), _alive(tree, _boss).values().reduce(func(a: int, b: int) -> int: return a + b, 0) if tree else -1,
			_p.health.current if _p and is_instance_valid(_p) and _p.health else -1])
		_hp0 = _boss.health.current
		_guard = 0.0
		_next += STEP
		if _boss.health.is_dead():
			_flush()


## 판 끝 (RushAp.flush): 우두머리가 살아 있어도 쌓인 줄을 낸다.
static func end() -> void:
	_flush()


static func _flush() -> void:
	if _rows.is_empty():
		_boss = null
		return
	print("[boss-tl] %s: [t, hp_frac, dealt, guard_s, flags, others, hero_hp] %s" % [_tag, JSON.stringify(_rows)])
	_rows = []
	_boss = null
