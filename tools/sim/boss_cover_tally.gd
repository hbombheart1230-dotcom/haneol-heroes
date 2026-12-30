class_name BossCoverTally
extends RefCounted
## 대장이 있는 동안 큰 몸이 25% 넘게 덮인 까닭 나누기 (메인 12-29: 대장전 덮임이 가장 많이 남음). 게임은 읽기만. 잣대는 BigCrowdTally의 pile과 같다.
## 한 판에 [boss-cover] 한 줄 (JSON, 초):
##   t 화면 안 큰 몸 둘 이상인 초 · pile 덮인 초 = scene + bm + mm (한 까닭으로만: 일부러인 때 → 대장과 → 큰 몸끼리)
##   scene 덮인 쌍이 모두 일부러인 때 (필살·광폭 외침·등장·뛰기·돌진 중) · bm 대장과 큰 몸 · mm 큰 몸끼리만
##   bm_front 대장이 앞 (아래쪽)에서 덮음 · bm_back 큰 몸이 대장을 덮음
##   bm 때 큰 몸이: b_tell 예고·침 · b_rec 회복 · b_wait 서거나 걷는 중
##   bm 때 자리: room 같은 쪽 반에 안 덮일 자리가 있음 · other 반대쪽 반에만 있음 (퇴로 규칙을 깨야 함) · none 어디에도 없음 (바닥값) — 지금 거리 그대로 영웅 둘레 24쪽
##   bm 때 큰 몸의 처지 (하나만): m_hit 맞아 멎음 · m_beside 호위가 곁으로 (BossEscortWalk) · m_ticket 붙기 표를 쥐고 들어가는 중 · m_slot 제자리로 걷는 중 · m_free 자리가 없는 몸 (무사·중장·방패)
##   slot_bad m_slot 때 그 제자리 자체가 대장 그림에 덮이는 자리 · b_into 대장이 큰 몸 쪽으로 걸어 들어오는 중 (60px/초 넘게)
##   scene 가르기: s_charge 돌진 · s_enter 등장·뛰기 · s_beat 필살 · s_tell 큰 공격 예고 · s_roar 외침
##   옆 적장이 하는 일 (정예·중장만, 마리초): d_all 모두 · d_off 화면 밖 · d_tell 예고 · d_rec 회복 · d_hit 맞아 멎음 · d_walk 걷기 (30px/초 넘게) · d_stand 섬. d_brk 대장이 무너진 때 모두, d_brk_walk 그중 걷기
##   rule_ok bm 때 그려진 몸 간격 규칙 (타원)은 지키고 있음 · t1 대장이 화면에 있는 초 · grunt 졸병 하나가 큰 몸을 25% 넘게 덮은 초

const EVERY := 3
const OVER := 0.25

var _tree: SceneTree
var _p: Player
var _n := 0
var _s := {"t": 0.0, "t1": 0.0, "pile": 0.0, "scene": 0.0, "bm": 0.0, "mm": 0.0, "bm_front": 0.0, "bm_back": 0.0, "b_tell": 0.0, "b_rec": 0.0, "b_wait": 0.0,
	"tell": 0.0, "tell_e": 0.0, "swing": 0.0, "side_t": 0.0, "room": 0.0, "other": 0.0, "none": 0.0, "rule_ok": 0.0, "grunt": 0.0,
	"d_all": 0.0, "d_off": 0.0, "d_tell": 0.0, "d_rec": 0.0, "d_hit": 0.0, "d_walk": 0.0, "d_stand": 0.0, "d_brk": 0.0, "d_brk_walk": 0.0,
	"m_hit": 0.0, "m_beside": 0.0, "m_ticket": 0.0, "m_slot": 0.0, "m_free": 0.0, "slot_bad": 0.0, "b_into": 0.0,
	"s_charge": 0.0, "s_enter": 0.0, "s_beat": 0.0, "s_tell": 0.0, "s_roar": 0.0}
var _who := {}
var _was := {}  # 큰 몸 번호 → [예고 번호, 공격 상태] (tell = 대장 아닌 큰 몸이 예고를 시작한 수, tell_e = 그 가운데 정예, swing = 휘두른 수, side_t = 화면에 있던 마리초)
var _pairs := {}  # 겹친 짝: "대장 하던 일 + 큰 몸 하던 일" → 초 (bm·mm 한 틱에 하나씩이라 더하면 bm·mm)


static func begin(tree: SceneTree, p: Player) -> BossCoverTally:
	var t := BossCoverTally.new()
	t._tree = tree
	t._p = p
	tree.physics_frame.connect(t._tick)
	return t


## 일부러인 때의 이름, 아니면 "".
static func _on_purpose(e: Enemy) -> String:
	if e.is_charging():
		return "s_charge"
	if SpawnEntry.rising(e) or EnemyLeap.is_hidden(e):
		return "s_enter"
	if BossBigBeat.active(e):
		return "s_beat"
	if BossFrenzyRoar.roaring(e):
		return "s_roar"
	return "s_tell" if e.data.is_boss and BossHush.big_tell(e) else ""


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
	var away: Array[Enemy] = []
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if not is_instance_valid(e) or e.data == null or e.attack == null or e.health == null or e.health.is_dead() or EnemyLeap.is_hidden(e) or e.has_meta(SpawnEntry.RISE_META):
			continue
		var off := (e.global_position - _p.global_position).abs()
		if off.x > half.x or off.y > half.y:
			if CommanderSpacing.yields(e):
				away.append(e)
			continue
		if BigCrowdTally.is_big(e):
			bigs.append(e)
			boss = e if e.data.is_boss else boss
		else:
			small.append(e)
	if boss == null:
		return
	_s["t1"] += dt
	_s["d_all"] += away.size() * dt
	_s["d_off"] += away.size() * dt
	for e in bigs:
		if e != boss:
			var was: Array = _was.get(e.get_instance_id(), [e.attack.windup_serial, e.attack.state])
			_was[e.get_instance_id()] = [e.attack.windup_serial, e.attack.state]
			var n := float(e.attack.windup_serial - int(was[0]))
			_s["tell"] += n
			_s["tell_e"] += n if e.data.is_elite else 0.0
			_s["swing"] += float(e.attack.state == EnemyAttack.State.RECOVER and int(was[1]) == EnemyAttack.State.WINDUP)
			_s["side_t"] += dt
		if CommanderSpacing.yields(e):
			_does(e, boss, dt)
	var rects := {}
	for e in bigs:
		rects[e] = FoeSpaceTally._rect(e)
	if bigs.any(func(b: Enemy) -> bool: return small.any(func(g: Enemy) -> bool: return FoeSpaceTally._rect(g).intersection(rects[b]).get_area() > OVER * (rects[b] as Rect2).get_area())):
		_s["grunt"] += dt
	if bigs.size() < 2:
		return
	_s["t"] += dt
	var plain := false
	var why := ""
	var scene := ""
	var any := false
	var with_boss: Enemy = null
	var two: Array[Enemy] = []
	for i in bigs.size():
		for j in range(i + 1, bigs.size()):
			if _cover(rects[bigs[i]], rects[bigs[j]]) <= OVER:
				continue
			why = _on_purpose(bigs[i])
			why = _on_purpose(bigs[j]) if why == "" else why
			any = true
			if why != "":
				scene = why
				continue
			plain = true
			if bigs[i] == boss or bigs[j] == boss:
				with_boss = bigs[j] if bigs[i] == boss else bigs[i]
			else:
				two = [bigs[i], bigs[j]]
	if not any:
		return
	_s["pile"] += dt
	if not plain:
		_s["scene"] += dt
		_s[scene] += dt
	elif with_boss == null:
		_s["mm"] += dt
		var names := [_act(two[0]), _act(two[1])]
		names.sort()
		_add_pair("mm|" + "|".join(names), dt)
	else:
		_s["bm"] += dt
		_add_pair("bm|%s|%s" % [_act(boss), _act(with_boss)], dt)
		_note(boss, with_boss, half, rects, dt)


func _add_pair(k: String, dt: float) -> void:
	_pairs[k] = float(_pairs.get(k, 0.0)) + dt


## 이름:지금 하는 일 (멎음·뜸·예고/침/회복과 기술 이름·내닫기·비켜서기·걷기·섬).
static func _act(e: Enemy) -> String:
	var st := e.attack.state
	var does := "walk" if e.velocity.length() > 30.0 else "stand"
	if e.is_stunned() or e.is_frozen():
		does = "frozen"
	elif e.launch.active() or (e.reaction and e.reaction.is_down()):
		does = "down"
	elif st != EnemyAttack.State.READY and e.attack.data:
		does = "%s=%s" % ["tell" if st == EnemyAttack.State.WINDUP else ("rec" if st == EnemyAttack.State.RECOVER else "hit"), e.attack.data.resource_path.get_file().get_basename() if e.attack.data.resource_path != "" else e.attack.data.resource_name]
	elif e.has_meta(BossFrameStep.STEP):
		does = "step"
	elif BossChaseDash.velocity_of(e) != Vector2.INF:
		does = "dash"
	return String(e.data.id) + ":" + does


func _does(e: Enemy, boss: Enemy, dt: float) -> void:
	var st := e.attack.state
	var k := "d_walk" if e.velocity.length() > 30.0 else "d_stand"
	if e.is_stunned() or e.is_frozen():
		k = "d_hit"
	elif st != EnemyAttack.State.READY:
		k = "d_tell" if st == EnemyAttack.State.WINDUP else "d_rec"
	_s["d_all"] += dt
	_s[k] += dt
	if BossBreak.broken(boss):
		_s["d_brk"] += dt
		_s["d_brk_walk"] += dt * float(k == "d_walk")


func _note(boss: Enemy, m: Enemy, half: Vector2, rects: Dictionary, dt: float) -> void:
	_s["bm_front" if boss.global_position.y > m.global_position.y else "bm_back"] += dt
	var st := m.attack.state
	_s["b_tell" if st == EnemyAttack.State.WINDUP else ("b_rec" if st == EnemyAttack.State.RECOVER else "b_wait")] += dt
	if ((m.global_position - boss.global_position) / CommanderFormation.gap_of(m, boss)).length() >= 1.0:
		_s["rule_ok"] += dt
	if boss.velocity.length() > 60.0 and boss.velocity.dot(m.global_position - boss.global_position) > 0.0:
		_s["b_into"] += dt
	var me := m.get_instance_id()
	var how := "m_free"
	if m.is_stunned() or m.is_frozen():
		how = "m_hit"
	elif m.has_meta(BossEscortWalk.BESIDE) and EnemyAttack.now_sec() < float((m.get_meta(BossEscortWalk.BESIDE) as Array)[2]):
		how = "m_beside"
	elif CommanderEngage.has_ticket(m):
		how = "m_ticket"
	elif CommanderFormation._slots.has(me):
		how = "m_slot"
		var s: Array = CommanderFormation._slots[me]
		var at := CommanderFormation.fit(CommanderFormation._front.rotated(float(s[0])) * float(s[1]), half, 60.0)
		at = CommanderFormation.beside(at, boss.global_position - _p.global_position, CommanderFormation.gap_of(m, boss), half, 60.0)
		if _cover(Rect2((rects[m] as Rect2).position + _p.global_position + at - m.global_position, (rects[m] as Rect2).size), rects[boss]) > OVER:
			_s["slot_bad"] += dt
	_s[how] += dt
	if OS.get_environment("HH_COVER_TRACE") == "1":
		var pl := BossRanks.place_of(m, _p)
		print("[trace] ", JSON.stringify({"t": snappedf(EnemyAttack.now_sec(), 0.01), "m": String(m.data.id) + str(me % 1000), "how": how, "st": st, "off": _v(m.global_position - boss.global_position),
			"gap": _v(CommanderFormation.gap_of(m, boss)), "hero": _v(_p.global_position - boss.global_position), "v": _v(m.velocity), "bv": _v(boss.velocity), "place": _v(pl - m.global_position + _p.global_position) if pl != Vector2.INF else "x",
			"kb": _v(m.knockback), "stag": m.reaction != null and m.reaction.is_staggered(), "down": m.reaction != null and m.reaction.is_down(), "air": m.launch.active(), "bst": boss.attack.state, "sp": roundi(CommanderMovesActs.own_speed(m)),
			"hush": BossHush.why(m), "hold": m.has_meta(BossRanks.HOLD), "press": RanksStrike.going(m), "n": rects.keys().filter(func(o: Enemy) -> bool: return o != boss and _cover(rects[o], rects[boss]) > OVER).size(), "land": BossRanks.landing(boss) != Vector2.INF, "cd": snappedf(m.attack.cooldown_left(), 0.1), "sum": m.has_meta(BossFrenzyRoar.SUMMONED)}))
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
	for k: String in _pairs:
		out["pair:" + k] = snappedf(_pairs[k], 0.01)
	print("[boss-cover] %s seed %d %s" % [label, sd, JSON.stringify(out)])


static func _v(v: Vector2) -> String:
	return "%d,%d" % [v.x, v.y]
