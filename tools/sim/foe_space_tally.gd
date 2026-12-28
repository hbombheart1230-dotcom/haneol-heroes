class_name FoeSpaceTally
extends RefCounted
## 적장끼리 자리·차례 재기 (사용자 12-25 "너무 뭉쳐서 싸워 … 겹치지도 않게 … 공격 순서도"). 한 판에 [foe-space] 줄 하나, 게임은 읽기만.
## 때 (sit): mids 중장 둘 이상 (대장 없음) · elite 그 밖 적장 둘 이상 (대장 없음) · boss 대장 + 적장. 화면 안에 그려진 적장이 둘 이상일 때만 센다.
##   t 초 · over 그려진 몸 겹침 (한 쌍이라도 가운데 사이 < 너비 합의 절반 × NEAR) · cover 네모 겹침이 작은 몸의 COVER 넘음
##   pair 가장 가까운 쌍의 가운데 간격 합 · ratio 그 간격 ÷ 너비 합의 절반 합 · body 판정 몸이 닿은 초 (반지름 합 안)
##   by 겹친 쌍 가운데 누가 무엇을 하나 ("ready+ready" 등, 초) · free 영웅 둘레 가장 넓은 빈 각 합 (도)
##   win 새 예고 · tell1/tell2 적장 예고 1·2 이상인 초 · tovl 예고 도형이 서로 겹친 초 (작은 것의 TELL 몫) · gaps 다른 적장끼리 친 사이 (0.45초·0.8초 아래 / 모두)
##   still 쉬는 적장이 서 있는 초 / ready 쉬는 초 (적장마다)

const NEAR := 0.85
const COVER := 0.25
const TELL := 0.12
const EVERY := 2

var _tree: SceneTree
var _p: Player
var _step: Callable
var _how: GruntHow
var _pace: ChiefPace
var _n := 0
var sits := {}
var _serial := {}
var _strikes := {}
var _pos := {}
## 셋째 물결 (4군 돌진 12-25): t 초 · rush 돌진 예고·달리는 적장이 하나 이상인 초 · rush2 둘 이상 · hits 맞음 · big 한 번에 체력 40%+ · rhit/rbig 그중 돌진.
var w3 := {"t": 0.0, "rush": 0.0, "rush2": 0.0, "hits": 0, "big": 0, "rhit": 0, "rbig": 0}
var _last_strike := {"t": -INF, "id": 0, "kind": ""}


static func begin(tree: SceneTree, p: Player) -> FoeSpaceTally:
	var t := FoeSpaceTally.new()
	t._tree = tree
	t._p = p
	t._step = t._tick
	p.health.damaged.connect(t._on_damaged)
	t._how = GruntHow.begin(p)
	t._pace = ChiefPace.begin(p)
	tree.physics_frame.connect(t._step)
	return t


func _third() -> bool:
	var sp := _p.get_parent().get_node_or_null("EnemySpawner") as EnemySpawner
	return sp != null and sp.waves != null and sp.waves.is_elite_wave() and sp.waves.phase == WaveRunner.Phase.RUN


func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied <= 0 or not _third():
		return
	var big := int(applied >= _p.health.max * 0.4)
	var src := MetaRef.valid(HitLog.cur) as Enemy
	var rush := int(src != null and CommanderSpacing.spaces(src) and CommanderTurn.is_rush(src))
	w3["hits"] += 1
	w3["big"] += big
	w3["rhit"] += rush
	w3["rbig"] += rush * big


static func _blank() -> Dictionary:
	return {"t": 0.0, "over": 0.0, "cover": 0.0, "body": 0.0, "pair": 0.0, "ratio": 0.0, "free": 0.0, "num": 0.0, "win": 0, "tell1": 0.0, "tell2": 0.0, "tovl": 0.0,
		"g45": 0, "g80": 0, "gall": 0, "still": 0.0, "ready": 0.0, "by": {}, "fast": {}}


func _tick() -> void:
	_n += 1
	if _n % EVERY != 0 or not is_instance_valid(_p):
		return
	var dt := EVERY / 60.0
	var half := _half()
	var list: Array[Enemy] = []
	var bosses := 0
	var mids := 0
	var rushing := 0
	for n in _tree.get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or e.attack == null or e.health == null or e.health.is_dead() or CommanderMoves.tier_of(e) == CommanderMoves.Tier.NONE:
			continue
		if EnemyLeap.is_hidden(e) or e.has_meta(SpawnEntry.RISE_META):
			continue
		rushing += int((e.is_charging() and e.attack.last_struck != null and e.attack.last_struck.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST]) or (e.attack.state == EnemyAttack.State.WINDUP and CommanderTurn.is_rush(e)))
		var off := (e.global_position - _p.global_position).abs()
		if off.x > half.x or off.y > half.y:
			continue
		list.append(e)
		bosses += int(e.data.is_boss)
		mids += int(CommanderMoves.tier_of(e) == CommanderMoves.Tier.MID)
	if _third():
		w3["t"] += dt
		w3["rush"] += dt if rushing >= 1 else 0.0
		w3["rush2"] += dt if rushing >= 2 else 0.0
	if list.size() < 2:
		_note(list, {}, dt)
		return
	var key := "boss" if bosses > 0 else ("mids" if mids >= 2 else "elite")
	if not sits.has(key):
		sits[key] = _blank()
	var s: Dictionary = sits[key]
	s["t"] += dt
	s["num"] += dt * list.size()
	var best := INF
	var best_ratio := INF
	var over := false
	var cover := false
	var body := false
	for i in list.size():
		for j in range(i + 1, list.size()):
			var a := list[i]
			var b := list[j]
			var d := a.global_position.distance_to(b.global_position)
			var need := (CommanderSpacing.drawn(a).x + CommanderSpacing.drawn(b).x) * 0.5
			best = minf(best, d)
			best_ratio = minf(best_ratio, d / need)
			body = body or d < a.body_radius * a.size_mult + b.body_radius * b.size_mult
			cover = cover or _covered(a, b) > COVER
			if d < need * NEAR:
				over = true
				var w := [_what(a), _what(b)]
				w.sort()
				var k := "+".join(w)
				s["by"][k] = float(s["by"].get(k, 0.0)) + dt
	s["pair"] += best * dt
	s["ratio"] += best_ratio * dt
	s["over"] += dt if over else 0.0
	s["cover"] += dt if cover else 0.0
	s["body"] += dt if body else 0.0
	s["free"] += free_arc(list.map(func(e: Enemy) -> float: return (e.global_position - _p.global_position).angle())) * dt
	var tells := list.filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP)
	s["tell1"] += dt if tells.size() >= 1 else 0.0
	s["tell2"] += dt if tells.size() >= 2 else 0.0
	var hit := false
	for i in tells.size():
		for j in range(i + 1, tells.size()):
			hit = hit or shapes_overlap(tells[i].attack, tells[j].attack) > TELL
	s["tovl"] += dt if hit else 0.0
	_note(list, s, dt)


## 새 예고·친 사이·서 있음 (적장이 하나뿐이면 번호만 맞춘다).
func _note(list: Array[Enemy], s: Dictionary, dt: float) -> void:
	for e in list:
		var a := e.attack
		var id := e.get_instance_id()
		if not s.is_empty():
			s["win"] += int(a.windup_serial > int(_serial.get(id, a.windup_serial)))
			if a.strikes > int(_strikes.get(id, a.strikes)):
				var now := FightSense.now()
				if int(_last_strike["id"]) != id and int(_last_strike["id"]) != 0:
					var g := now - float(_last_strike["t"])
					s["g45"] += int(g < 0.45)
					if g < 0.45:
						var kind := _strike_kind(e)
						var pair := [kind, String(_last_strike["kind"])]
						pair.sort()
						var gk := "+".join(pair)
						s["fast"][gk] = int(s["fast"].get(gk, 0)) + 1
					s["g80"] += int(g < 0.8)
					s["gall"] += 1
				_last_strike = {"t": now, "id": id, "kind": _strike_kind(e)}
			if a.state == EnemyAttack.State.READY and CommanderMovesTally.state_of(e) == "" and _pos.has(id):
				s["ready"] += dt
				s["still"] += dt if e.global_position.distance_to(_pos[id]) < 15.0 * dt else 0.0
		_serial[id] = a.windup_serial
		_strikes[id] = a.strikes
		_pos[id] = e.global_position


## 친 것의 갈래: boss · chain (이어치기 다음 타) · shoot · melee.
static func _strike_kind(e: Enemy) -> String:
	if e.data.is_boss:
		return "boss"
	var a := e.attack
	return "chain" if a.is_chain_hit() else ("shoot" if a.last_struck and a.last_struck.kind == EnemyAttackData.Kind.SHOOT else "melee")


static func _what(e: Enemy) -> String:
	var k := CommanderMovesTally.state_of(e)
	return k if k != "" else ("holder" if CommanderEngage.holder() == e.get_instance_id() else "ready")


## 두 그림 네모 (너비 × 높이, 발 자리까지)가 겹친 넓이 ÷ 작은 쪽 넓이.
static func _covered(a: Enemy, b: Enemy) -> float:
	var ra := _rect(a)
	var rb := _rect(b)
	return ra.intersection(rb).get_area() / maxf(minf(ra.get_area(), rb.get_area()), 1.0)


static func _rect(e: Enemy) -> Rect2:
	var s := CommanderSpacing.drawn(e)
	return Rect2(e.global_position + Vector2(-s.x * 0.5, s.z - s.y), Vector2(s.x, s.y))


## 순수: 각(라디안) 묶음 사이 가장 넓은 빈 틈 (도).
static func free_arc(angles: Array) -> float:
	if angles.size() < 2:
		return 360.0
	var a := angles.map(func(x: float) -> float: return fposmod(x, TAU))
	a.sort()
	var best := float(a[0]) + TAU - float(a[-1])
	for i in range(1, a.size()):
		best = maxf(best, float(a[i]) - float(a[i - 1]))
	return rad_to_deg(best)


## 두 예고 도형이 겹친 몫 (작은 도형의 점 가운데 다른 도형에도 든 비율). 사격은 바닥 도형이 아니라 뺀다.
static func shapes_overlap(a: EnemyAttack, b: EnemyAttack) -> float:
	if a.is_shoot() or b.is_shoot():
		return 0.0
	var pa := _points(a)
	var pb := _points(b)
	if pa.is_empty() or pb.is_empty():
		return 0.0
	var sm := a if pa.size() <= pb.size() else b
	var big := b if sm == a else a
	var pts := pa if sm == a else pb
	var n := 0
	for q in pts:
		n += int(big.contains(q))
	return float(n) / pts.size()


## 도형 안 점 (16px 격자).
static func _points(a: EnemyAttack) -> PackedVector2Array:
	var out := PackedVector2Array()
	var d := a.data
	var c := a.target_point if d.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var r := maxf(d.radius, d.length) if d.kind != EnemyAttackData.Kind.SLAM else d.radius
	r = d.radius if d.kind in [EnemyAttackData.Kind.SHOCKWAVE, EnemyAttackData.Kind.CONE] else (r if d.kind == EnemyAttackData.Kind.SLAM else d.length + d.width)
	var n := ceili(r / 16.0)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var q := c + Vector2(i, j) * 16.0
			if a.contains(q):
				out.append(q)
	return out


func _half() -> Vector2:
	var cam := _p.get_viewport().get_camera_2d()
	return _p.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2(330, 587)


func finish(label: String, miss: float, sd: int) -> void:
	if _tree.physics_frame.is_connected(_step):
		_tree.physics_frame.disconnect(_step)
	_how.finish(label, miss, sd)
	_pace.finish(label, miss, sd)
	print("[foe-w3] %s seed %d %s" % [label, sd, JSON.stringify(w3)])
	for k: String in sits:
		var s: Dictionary = sits[k]
		for x: String in s:
			if s[x] is float:
				s[x] = snappedf(s[x], 0.01)
		for x: String in s["by"]:
			s["by"][x] = snappedf(s["by"][x], 0.01)
	print("[foe-space] %s miss %.2f seed %d %s" % [label, miss, sd, JSON.stringify(sits)])
