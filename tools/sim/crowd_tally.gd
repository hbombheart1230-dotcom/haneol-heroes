class_name CrowdTally
extends RefCounted
## 적이 얼마나 한꺼번에 몰리나 재기 (사용자 12-25 "규칙없이 다 달려들어서 그러네 교통정리해"). 게임은 읽기만.
## EVERY 틱(0.25초)마다 센다. 한 판에 [crowd] 줄(JSON, 물결 wave · 대장이 있는 동안 boss · 그중 330px 안 졸병이 PACKED 이상인 붐빈 때 wave_packed·boss_packed, 틀 평균과 몫), [crowd-hit] 한 줄.
##   w150 = 150 안 근접 졸병을 까닭으로 나눔: act 예고·회복 중 · tok 공격권 쥐고 다가옴 · want 칠 준비가 됐는데 공격권 없음 · rest 쉬는 중 · free 공격권을 안 쓰는 적 · form 대형 · hurt 맞아서 굳거나 밀림 · far 거리 유지형
##   seen = 화면 안 졸병 수, ring = 고리에서 기다리는 졸병 수, still = 그 가운데 멈춰 선 몫 (초당 20px 아래)
##   nn = 400 안 졸병이 가장 가까운 이웃 졸병과 떨어진 거리 평균 · pairs = 몸이 겹친 쌍 수
##   [crowd-hit] multi = 영웅이 한 순간(물리 틱)에 맞힌 적 수 평균, kps = 초당 처치, taken = 영웅이 맞은 수 (분당), starts 졸병 예고 수, ov1 = 앞 1초 안에 시작한 다른 졸병 예고 수 평균, ov3 셋 이상 겹친 몫, ovq 0.25초 안에 이어진 몫
##   nears = 330 안에 큰 대형 밖 근접 졸병이 셋 이상 있던 초, gap2 = 그동안 졸병 예고가 2초 넘게 없던 초의 합 (넘은 몫만), gapmax = 가장 긴 빈 시간
##   [crowd-foe] 졸병 종류마다: n 330 안에 온 수, hit 한 번이라도 예고한 수, st 예고 수, first 온 뒤 첫 예고까지 초 평균, sec 330 안에 있던 초
##   n150/n250 = 영웅 둘레 그 거리 안의 수 (tr 졸병 · el 정예 · mi 중장 · bo 대장), n250max 졸병 가장 많을 때
##   act = 화면 안 예고 중이거나 돌진 중인 적 수 평균, act3 = 셋 이상인 몫 · body = 250 안 졸병 가운데 몸이 다른 적과 겹친 몫
##   dirs = 250 안 적이 선 방향 수 (45도 여덟 칸) · free = 가장 넓은 빈 각(도)
##   lane = 대장과 영웅 사이 길(너비 LANE)에 다른 적이 선 몫 · big = 대장 큰 한 방 시간 몫, bign = 그때 150 안 졸병, bigact = 그때 다른 적 예고 수
##   bigcall = 큰 한 방 동안 새로 선 적 수, evbig = 그때 전장 사건 예고가 겹친 몫 · acts = 시작한 예고 (분당) · hits = 영웅이 맞은 수 (분당)

const EVERY := 15
const LANE := 70.0
const PACKED := 6
const TIERS := ["tr", "el", "mi", "bo"]

var _tree: SceneTree
var _p: Player
var _step: Callable
var _t := 0
var _seen := {}
var _serial := {}
var _serial_pk := {}
var _call := {"n": 0, "t": 0.0, "big": false, "ev": false, "angs": []}
var _hits := 0
var n := 0
var sits := {}
var s: Dictionary
var near: Dictionary
var _strike_frame := -1
var _began := {}
var _start_at: Array[float] = []
var _strikes := 0
var _idle := {"nears": 0.0, "gap2": 0.0, "gapmax": 0.0, "run": 0.0}
var _foe := {}
var _came := {}
var _struck := 0


static func _blank() -> Dictionary:
	return {"n": 0, "act": 0.0, "act3": 0.0, "body": 0.0, "bodyn": 0.0, "dirs": 0.0, "dirsn": 0.0, "free": 0.0, "lane": 0.0, "lanen": 0.0, "out": 0.0, "outn": 0.0,
		"big": 0.0, "bign": 0.0, "bigact": 0.0, "bigcall": 0, "evbig": 0.0, "ev": 0.0, "acts": 0, "alive": 0.0, "n250max": 0,
		"w400": 0.0, "nn": 0.0, "nnn": 0.0, "pairs": 0.0, "seen": 0.0, "ring": 0.0, "still": 0.0, "in": {"act": 0.0, "tok": 0.0, "want": 0.0, "rest": 0.0, "free": 0.0, "form": 0.0, "hurt": 0.0, "far": 0.0},
		"w150": {"act": 0.0, "tok": 0.0, "want": 0.0, "rest": 0.0, "free": 0.0, "form": 0.0, "hurt": 0.0, "far": 0.0},
		"near": {150: {"tr": 0.0, "el": 0.0, "mi": 0.0, "bo": 0.0}, 250: {"tr": 0.0, "el": 0.0, "mi": 0.0, "bo": 0.0}}}


static func begin(tree: SceneTree, p: Player) -> CrowdTally:
	var t := CrowdTally.new()
	t._tree = tree
	t._p = p
	t._step = t._tick
	p.health.damaged.connect(t._on_damaged)
	tree.physics_frame.connect(t._step)
	tree.node_added.connect(t._on_added)
	return t


func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	_hits += int(applied > 0)


## 영웅이 한 순간에 맞힌 적 수: 같은 물리 틱에 맞은 적을 한 번으로 묶는다.
func _on_added(x: Node) -> void:
	if x is Enemy:
		_watch.call_deferred(x)


func _watch(e: Variant) -> void:
	if is_instance_valid(e) and (e as Enemy).health:
		(e as Enemy).health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _m: float, applied: int) -> void:
			if applied <= 0:
				return
			_struck += 1
			var f := Engine.get_physics_frames()
			_strikes += int(f != _strike_frame)
			_strike_frame = f)


## 졸병 예고가 시작된 순간들 (틱마다): 1초 안에 겹쳐 시작한 수를 끝에서 센다.
func _starts() -> void:
	if not is_instance_valid(_p) or _tree.paused:
		return
	var close := 0
	var began := false
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if not is_instance_valid(e) or e.attack == null or e.brain == null or not e.brain.melee or tier(e) != "tr" or e.formation:
			continue
		var id := e.get_instance_id()
		var on := e.attack.windup_serial > int(_began.get(id, 0))
		if on:
			_start_at.append(_t / 60.0)
		_began[id] = e.attack.windup_serial
		began = began or on
		var here := e.global_position.distance_to(_p.global_position) <= 330.0
		close += int(here)
		_note(e, id, on, here)
	_quiet(close, began)


## 졸병 종류마다 온 수, 예고, 첫 예고까지 걸린 초.
func _note(e: Enemy, id: int, on: bool, here: bool) -> void:
	var k := String(e.data.id)
	if here and not _came.has(id):
		_came[id] = _t
		if not _foe.has(k):
			_foe[k] = {"n": 0, "hit": 0, "st": 0, "first": 0.0, "sec": 0.0}
		_foe[k]["n"] += 1
	if not _came.has(id) or not _foe.has(k):
		return
	_foe[k]["sec"] += float(here) / 60.0
	_foe[k]["st"] += int(on)
	if on and int(_came[id]) >= 0:
		_foe[k]["hit"] += 1
		_foe[k]["first"] += (_t - int(_came[id])) / 60.0
		_came[id] = -1


## 곁에 졸병이 셋 이상인데 아무도 치지 않는 시간.
func _quiet(close: int, began: bool) -> void:
	if began:
		_idle["run"] = 0.0
	if close < 3:
		return
	_idle["nears"] += 1.0 / 60.0
	_idle["run"] += 1.0 / 60.0
	_idle["gap2"] += 1.0 / 60.0 if _idle["run"] > 2.0 else 0.0
	_idle["gapmax"] = maxf(_idle["gapmax"], _idle["run"])


## [1초 안에 (앞뒤) 함께 시작한 다른 졸병 수 평균, 셋 이상 겹친 시작의 몫, 0.25초 안에 이어진 몫]
static func overlap(at: Array[float]) -> Array:
	var more := 0
	var three := 0
	var quick := 0
	for i in at.size():
		var k := 0
		for j in range(i - 1, -1, -1):
			if at[i] - at[j] > 1.0:
				break
			k += 1
		more += k
		three += int(k >= 2)
		quick += int(i > 0 and at[i] - at[i - 1] < 0.25)
	var n := maxf(at.size(), 1.0)
	return [more / n, three / n, quick / n]


## 근접 졸병이 영웅 곁에 있는 까닭.
static func why(e: Enemy) -> String:
	if e.formation:
		return "form"
	if e.brain == null or not e.brain.melee:
		return "far" if e.data.preferred_range > 0.0 else "free"
	if e.attack and (e.attack.is_busy() or e.is_charging()):
		return "act"
	if e.is_stunned() or e.is_frozen() or (e.reaction and e.reaction.is_staggered()) or e.launch.active() or e.knockback.length() > 60.0:
		return "hurt"  # 맞아서 굳었거나 밀리는 중
	if AttackTokens.has(e._seed_id()):
		return "tok"
	return "want" if e.attack and e.attack.cooldown_left() <= Enemy.AI.token_lead else "rest"


static func tier(e: Enemy) -> String:
	return TIERS[1 + int(CommanderMoves.tier_of(e))]


static func acting(e: Enemy) -> bool:
	return e.attack != null and (e.attack.state == EnemyAttack.State.WINDUP or e.is_charging())


func _tick() -> void:
	_t += 1
	_starts()
	if _t % EVERY != 0 or not is_instance_valid(_p) or _tree.paused:
		return
	var list: Array[Enemy] = []
	var boss: Enemy = null
	for x in _tree.get_nodes_in_group(Enemy.GROUP):
		var e := x as Enemy
		if e == null or e.data == null or e.health == null or e.health.is_dead() or e.is_in_group(BossPilsalAnswer.GROUP):
			continue
		list.append(e)
		boss = e if e.data.is_boss else boss
	n += 1
	var key := "boss" if boss else "wave"
	_count(key, list, boss)
	var here := _p.global_position
	if list.filter(func(e: Enemy) -> bool: return tier(e) == "tr" and e.global_position.distance_to(here) <= 330.0).size() >= PACKED:
		_count(key + "_packed", list, boss)


func _count(key: String, list: Array[Enemy], boss: Enemy) -> void:
	if not sits.has(key):
		sits[key] = _blank()
	s = sits[key]
	near = s["near"]
	s["n"] += 1
	var hero := _p.global_position
	var big := boss != null and BossHush.big_tell(boss)
	var ev := _event_warning()
	s["alive"] += list.size()
	s["ev"] += int(ev)
	if not key.ends_with("_packed"):
		_calls(list, big, ev, hero)
	var half := _half()
	var act := 0
	var foe_act := 0
	var tr150 := 0
	var tr250 := 0
	var close: Array[Enemy] = []
	var lane := false
	var way := boss.global_position - hero if boss else Vector2.ZERO
	for e in list:
		var k := tier(e)
		var d := e.global_position.distance_to(hero)
		for r: int in near:
			near[r][k] += float(d <= r)
		if d <= 250.0:
			close.append(e)
			tr250 += int(k == "tr")
		tr150 += int(k == "tr" and d <= 150.0)
		if k == "tr" and d <= 150.0:
			s["w150"][why(e)] += 1.0
		if k == "tr" and d <= 400.0:  # 영웅 쪽으로 곧장 달려드는 졸병 (까닭별)
			var v := e.velocity
			if v.length() > e.move_speed * 0.5 and v.normalized().dot((hero - e.global_position).normalized()) > 0.8:
				s["in"][why(e)] += 1.0
			s["w400"] += 1.0
		var off := (e.global_position - hero).abs()
		s["seen"] += int(k == "tr" and off.x <= half.x and off.y <= half.y)
		if k == "tr" and e.brain and e.brain.on_ring and why(e) in ["want", "rest"]:
			s["ring"] += 1.0
			s["still"] += int(e.velocity.length() < 20.0)
		if k == "tr" and d <= 330.0:  # 고리에 선 적이 화면 밖으로 나가나
			s["outn"] += 1
			s["out"] += int(off.x > half.x or off.y > half.y)
		if acting(e) and off.x <= half.x and off.y <= half.y:
			act += 1
			foe_act += int(e != boss)
		if e.attack:
			var id := e.get_instance_id()
			var seen := _serial_pk if key.ends_with("_packed") else _serial
			s["acts"] += maxi(e.attack.windup_serial - int(seen.get(id, e.attack.windup_serial)), 0)
			seen[id] = e.attack.windup_serial
		if e != boss and way.length() > 90.0:
			var rel := e.global_position - hero
			var along := rel.dot(way.normalized())
			lane = lane or (along > 30.0 and along < way.length() - 40.0 and absf(rel.cross(way.normalized())) < LANE * 0.5)
	var gap := spacing(list.filter(func(e: Enemy) -> bool: return tier(e) == "tr" and e.global_position.distance_to(hero) <= 400.0))
	s["nn"] += gap[0]
	s["nnn"] += gap[1]
	s["pairs"] += gap[2]
	s["n250max"] = maxi(s["n250max"], tr250)
	s["act"] += act
	s["act3"] += int(act >= 3)
	if way.length() > 90.0:
		s["lanen"] += 1
		s["lane"] += int(lane)
	if big:
		s["big"] += 1
		s["bign"] += tr150
		s["bigact"] += foe_act
		s["evbig"] += int(ev)
	for e in close:
		if tier(e) != "tr":
			continue
		s["bodyn"] += 1
		s["body"] += int(close.any(func(o: Enemy) -> bool: return o != e and o.global_position.distance_to(e.global_position) < (o.body_radius * o.size_mult + e.body_radius * e.size_mult)))
	if close.size() >= 2:
		var sect := {}
		var angs := []
		for e in close:
			var a := (e.global_position - hero).angle()
			angs.append(fposmod(a, TAU))
			sect[int(fposmod(a, TAU) / (PI / 4.0))] = true
		s["dirsn"] += 1
		s["dirs"] += sect.size()
		s["free"] += free_arc(angs)


## 새로 선 적: 0.5초 안에 이어 선 것을 한 부르기로 묶는다.
func _calls(list: Array[Enemy], big: bool, ev: bool, hero: Vector2) -> void:
	var fresh := 0
	for e in list:
		var id := e.get_instance_id()
		if not _seen.has(id):
			_seen[id] = true
			fresh += 1
			_call["angs"].append(rad_to_deg((e.global_position - hero).angle()))
			s["bigcall"] += int(big)
	if fresh > 0:
		if int(_call["n"]) == 0:
			_call["t"] = n * EVERY / 60.0
		_call["n"] += fresh
		_call["big"] = bool(_call["big"]) or big
		_call["ev"] = bool(_call["ev"]) or ev
	elif int(_call["n"]) > 0:
		if int(_call["n"]) >= 3:
			var sect := {}
			for a: float in _call["angs"]:
				sect[int(fposmod(a, 360.0) / 45.0)] = true
			print("[crowd-call] t %.1f n %d dirs %d big %d event %d" % [_call["t"], _call["n"], sect.size(), int(_call["big"]), int(_call["ev"])])
		_call = {"n": 0, "t": 0.0, "big": false, "ev": false, "angs": []}


func _event_warning() -> bool:
	for h in _tree.get_nodes_in_group(StageHazards.GROUP):
		for c in h.get_children():
			var k: Variant = c.get(&"clock")
			if k is HazardClock and (k as HazardClock).warning():
				return true
	return false


## [가장 가까운 이웃까지 거리의 합, 센 적 수, 몸이 겹친 쌍 수]
static func spacing(list: Array) -> Array:
	var total := 0.0
	var pairs := 0
	for i in list.size():
		var a := list[i] as Enemy
		var low := INF
		for j in list.size():
			var b := list[j] as Enemy
			if i == j:
				continue
			var d := a.global_position.distance_to(b.global_position)
			low = minf(low, d)
			pairs += int(j > i and d < a.body_radius * a.size_mult + b.body_radius * b.size_mult)
		total += low if list.size() > 1 else 0.0
	return [total, list.size() if list.size() > 1 else 0, pairs]


static func free_arc(a: Array) -> float:
	if a.size() < 2:
		return 360.0
	a.sort()
	var best := float(a[0]) + TAU - float(a[-1])
	for i in range(1, a.size()):
		best = maxf(best, float(a[i]) - float(a[i - 1]))
	return rad_to_deg(best)


func _half() -> Vector2:
	var cam := _p.get_viewport().get_camera_2d()
	return _p.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2(330, 587)


func finish(label: String, sd: int, secs: float, kills: int) -> void:
	if _tree.physics_frame.is_connected(_step):
		_tree.physics_frame.disconnect(_step)
		_tree.node_added.disconnect(_on_added)
	for key: String in sits:
		s = sits[key]
		var f := maxf(s["n"], 1.0)
		var o := {"sec": f * EVERY / 60.0, "alive": s["alive"] / f, "act": s["act"] / f, "act3": s["act3"] / f, "body": s["body"] / maxf(s["bodyn"], 1.0),
			"dirs": s["dirs"] / maxf(s["dirsn"], 1.0), "free": s["free"] / maxf(s["dirsn"], 1.0), "lane": s["lane"] / maxf(s["lanen"], 1.0), "big": s["big"] / f,
			"bign": s["bign"] / maxf(s["big"], 1.0), "bigact": s["bigact"] / maxf(s["big"], 1.0), "evbig": s["evbig"] / maxf(s["big"], 1.0), "ev": s["ev"] / f,
			"bigcall": s["bigcall"], "acts": s["acts"] / (f * EVERY / 3600.0), "n250max": s["n250max"], "out": s["out"] / maxf(s["outn"], 1.0)}
		for r: int in s["near"]:
			for k: String in s["near"][r]:
				o["n%d%s" % [r, k]] = s["near"][r][k] / f
		for k: String in s["w150"]:
			o["w_" + k] = s["w150"][k] / f
			o["in_" + k] = s["in"][k] / f
		o["nn"] = s["nn"] / maxf(s["nnn"], 1.0)
		o["pairs"] = s["pairs"] / f
		o["n400"] = s["w400"] / f
		o["seen"] = s["seen"] / f
		o["ring"] = s["ring"] / f
		o["still"] = s["still"] / maxf(s["ring"], 1.0)
		for k: String in o:
			o[k] = snappedf(float(o[k]), 0.001)
		print("[crowd] %s %s seed %d %s" % [label, key, sd, JSON.stringify(o)])
	var ov := overlap(_start_at)
	for k: String in _foe:
		var w: Dictionary = _foe[k]
		w["first"] = snappedf(float(w["first"]) / maxf(w["hit"], 1.0), 0.01)
		w["sec"] = snappedf(w["sec"], 0.1)
		print("[crowd-foe] %s %s seed %d %s" % [label, k, sd, JSON.stringify(w)])
	print("[crowd-hit] %s seed %d %s" % [label, sd, JSON.stringify({"secs": snappedf(secs, 0.1), "kills": kills, "kps": snappedf(kills / maxf(secs, 1.0), 0.001),
		"multi": snappedf(float(_struck) / maxf(_strikes, 1.0), 0.001), "strikes": _strikes, "starts": _start_at.size(), "ov1": snappedf(ov[0], 0.001), "ov3": snappedf(ov[1], 0.001), "ovq": snappedf(ov[2], 0.001), "nears": snappedf(_idle["nears"], 0.1), "gap2": snappedf(_idle["gap2"], 0.1), "gapmax": snappedf(_idle["gapmax"], 0.1), "taken": snappedf(_hits / maxf(secs / 60.0, 0.01), 0.01)})])
