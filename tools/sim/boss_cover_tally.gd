class_name BossCoverTally
extends RefCounted
## 대장이 있는 동안 큰 몸이 25% 넘게 덮인 까닭 나누기 (메인 12-29: 대장전 덮임이 가장 많이 남음). 게임은 읽기만. 잣대는 BigCrowdTally의 pile과 같다.
## 한 판에 [boss-cover] 한 줄 (JSON, 초):
##   t 화면 안 큰 몸 둘 이상인 초 · pile 덮인 초 = scene + bm + mm (한 까닭으로만: 일부러인 때 → 대장과 → 큰 몸끼리)
##   scene 덮인 쌍이 모두 일부러인 때 (필살·광폭 외침·등장·뛰기·돌진 중) · bm 대장과 큰 몸 · mm 큰 몸끼리만
##   bm_front 대장이 앞 (아래쪽)에서 덮음 · bm_back 큰 몸이 대장을 덮음
##   bm 때 큰 몸이: b_tell 예고·침 · b_rec 회복 · b_wait 서거나 걷는 중
##   bm 때 자리: room 같은 쪽 반에 안 덮일 자리가 있음 · other 반대쪽 반에만 있음 (퇴로 규칙을 깨야 함) · none 어디에도 없음 (바닥값) — 지금 거리 그대로 영웅 둘레 24쪽
##   rule_ok bm 때 그려진 몸 간격 규칙 (타원)은 지키고 있음 · t1 대장이 화면에 있는 초 · grunt 졸병 하나가 큰 몸을 25% 넘게 덮은 초

const EVERY := 3
const OVER := 0.25

var _tree: SceneTree
var _p: Player
var _n := 0
var _s := {"t": 0.0, "t1": 0.0, "pile": 0.0, "scene": 0.0, "bm": 0.0, "mm": 0.0, "bm_front": 0.0, "bm_back": 0.0, "b_tell": 0.0, "b_rec": 0.0, "b_wait": 0.0,
	"room": 0.0, "other": 0.0, "none": 0.0, "rule_ok": 0.0, "grunt": 0.0}
var _who := {}


static func begin(tree: SceneTree, p: Player) -> BossCoverTally:
	var t := BossCoverTally.new()
	t._tree = tree
	t._p = p
	tree.physics_frame.connect(t._tick)
	return t


static func _on_purpose(e: Enemy) -> bool:
	return SpawnEntry.rising(e) or EnemyLeap.is_hidden(e) or e.is_charging() or BossFrenzyRoar.roaring(e) or BossBigBeat.active(e) or BossHush.big_tell(e)


static func _cover(a: Rect2, b: Rect2) -> float:
	return a.intersection(b).get_area() / maxf(minf(a.get_area(), b.get_area()), 1.0)


func _tick() -> void:
	if not is_instance_valid(_p) or _tree.paused:
		return
	_n += 1
	if _n % EVERY != 0:
		return
	var dt := EVERY / 60.0
	var cam := _p.get_viewport().get_camera_2d()
	var half: Vector2 = _p.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2(330, 587)
	var bigs: Array[Enemy] = []
	var small: Array[Enemy] = []
	var boss: Enemy = null
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if not is_instance_valid(e) or e.data == null or e.attack == null or e.health == null or e.health.is_dead() or EnemyLeap.is_hidden(e) or e.has_meta(SpawnEntry.RISE_META):
			continue
		var off := (e.global_position - _p.global_position).abs()
		if off.x > half.x or off.y > half.y:
			continue
		if BigCrowdTally.is_big(e):
			bigs.append(e)
			boss = e if e.data.is_boss else boss
		else:
			small.append(e)
	if boss == null:
		return
	_s["t1"] += dt
	var rects := {}
	for e in bigs:
		rects[e] = FoeSpaceTally._rect(e)
	if bigs.any(func(b: Enemy) -> bool: return small.any(func(g: Enemy) -> bool: return FoeSpaceTally._rect(g).intersection(rects[b]).get_area() > OVER * (rects[b] as Rect2).get_area())):
		_s["grunt"] += dt
	if bigs.size() < 2:
		return
	_s["t"] += dt
	var plain := false
	var any := false
	var with_boss: Enemy = null
	for i in bigs.size():
		for j in range(i + 1, bigs.size()):
			if _cover(rects[bigs[i]], rects[bigs[j]]) <= OVER:
				continue
			any = true
			if _on_purpose(bigs[i]) or _on_purpose(bigs[j]):
				continue
			plain = true
			if bigs[i] == boss or bigs[j] == boss:
				with_boss = bigs[j] if bigs[i] == boss else bigs[i]
	if not any:
		return
	_s["pile"] += dt
	if not plain:
		_s["scene"] += dt
	elif with_boss == null:
		_s["mm"] += dt
	else:
		_s["bm"] += dt
		_note(boss, with_boss, half, rects, dt)


func _note(boss: Enemy, m: Enemy, half: Vector2, rects: Dictionary, dt: float) -> void:
	_s["bm_front" if boss.global_position.y > m.global_position.y else "bm_back"] += dt
	var st := m.attack.state
	_s["b_tell" if st == EnemyAttack.State.WINDUP else ("b_rec" if st == EnemyAttack.State.RECOVER else "b_wait")] += dt
	if ((m.global_position - boss.global_position) / CommanderFormation.gap_of(m, boss)).length() >= 1.0:
		_s["rule_ok"] += dt
	var id := String(m.data.id)
	_who[id] = float(_who.get(id, 0.0)) + dt
	var hero := _p.global_position
	var r := m.global_position.distance_to(hero)
	var toward := (boss.global_position - hero).normalized()
	var mine: Rect2 = rects[m]
	var room := "none"
	for i in 24:
		var at := Vector2.from_angle(TAU * i / 24.0) * r
		if absf(at.x) > half.x or absf(at.y) > half.y:
			continue
		var there := Rect2(mine.position + hero + at - m.global_position, mine.size)
		if rects.keys().any(func(o: Enemy) -> bool: return o != m and _cover(there, rects[o]) > OVER):
			continue
		if at.dot(toward) >= 0.0:
			room = "room"
			break
		room = "other"
	_s[room] += dt


func finish(label: String, sd: int) -> void:
	if _tree.physics_frame.is_connected(_tick):
		_tree.physics_frame.disconnect(_tick)
	if _s["t1"] <= 0.0:
		return
	var out := {}
	for k: String in _s:
		out[k] = snappedf(_s[k], 0.01)
	for k: String in _who:
		out["who:" + k] = snappedf(_who[k], 0.01)
	print("[boss-cover] %s seed %d %s" % [label, sd, JSON.stringify(out)])
