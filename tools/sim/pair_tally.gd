class_name PairTally
extends RefCounted
## 협공 셈 (12-25). 게임은 읽기만.
## [vs-pair] 전장/영웅 seed 씨앗 done 끝난 수 broken 깨진 수 delayed 미룬 수 kinds {종류 번호: 끝난 수} calls {종류 번호: 외친 수} (마지막 번호 = 몰고 기다렸다 치기).
## [pair-why] 전장/영웅 seed 씨앗 {물결: 칸} — 물결마다 왜 안 외쳤나 (메인 12-25): why 까닭 (아래 why()) · calls 외친 수 · seen 나온 적장 수 · most 함께 산 적장 수
##   lives 외치지 못하고 끝난 짝이 산 초들 · firsts 짝이 선 뒤 첫 외침까지 초들 · gate 쉼이 끝났는데 못 외친 초 (문마다) · open 물결이 끝나기 전에 판이 끝남
## [pair-end] 전장/영웅 seed 씨앗 난이도 [외침 하나하나가 어떻게 끝났나] (메인 12-26):
##   k 종류 번호 (kinds와 같음) · beat 시작한 박자 수 · at 끝난 칸 · hits 그 협공에 맞은 수 · dmg 그 피해 · stum 첫 겨눔의 휘청임을 넘겼나 · 협공 동안 다른 적 [ent 들어온 졸병 무리 수, gin 외칠 때 NEAR 밖이다가 안으로 들어온 적 수 (지옥에서 협공이 부른 졸병 줄·대장은 뺌), gst 새로 시작한 예고 수 (대장은 뺌), gsf 그중 대형 (활 줄 등), ova·ovm 짝의 예고와 같은 때 떠 있던 대형의 예고 수 (쏘기·근접, 예고마다 하나), ovo 대형 밖, ovs 그중 협공의 길 위 (FoePairHush.in_way), sw 자리를 못 잡아 쓸기로 바꿈, gup 외칠 때 이미 떠 있던 예고 수] · end 까닭 (end_of) · slot 끝나기 1초 안에 낸 기술 (0 없음) · near 끝날 때 영웅에게 가장 가까운 적이 그 적장인가
##   near가 false인 stun·cut = 노리지 않고 광역 기술에 휩쓸려 깨진 것 (자동 봇에는 '노림'이 없어 가장 가까운 적으로 가른다)

static var _now: PairTally

const SHOT_FLY := 0.6  ## 끝난 뒤에도 날아오는 살은 그 협공의 것 (초)
const NEAR := 200.0
const CAST_KEEP := 1.0
var ends: Array = []
var _run: Dictionary = {}
var _in: Array = []
var _out := {}
var _ups := {}
var _over := {}
var _clock := 0.0
var _cast := 0
var _cast_at := -INF
var _hero: Node2D

var waves := {}
var _tree: SceneTree
var _m: Node
var _sp: EnemySpawner
var _duo: Array = []  # 지금 짝 (인스턴스 번호 둘)
var _life := 0.0
var _shouted := false
var _was := 0
var _at := ""


static func begin(tree: SceneTree, m: Node) -> void:
	FoePairs.sim_off = OS.get_environment("HH_AP_NO_PAIR") == "1"
	FoePairHush.open_sim = OS.get_environment("HH_AP_PAIR_OPEN") == "1"
	FoePairHerd.instead_sim = OS.get_environment("HH_AP_PAIR_INSTEAD") == "1"
	FoePairSync.sim_on = OS.get_environment("HH_AP_PAIR_SYNC") == "1"
	FoePairHerd.no_wait = OS.get_environment("HH_AP_PAIR_NOWAIT") == "1"
	stop()
	_now = PairTally.new()
	_now._tree = tree
	_now._m = m
	_now._sp = m.spawner
	tree.physics_frame.connect(_now._step)


static func stop() -> void:
	if _now and _now._tree and _now._tree.physics_frame.is_connected(_now._step):
		_now._tree.physics_frame.disconnect(_now._step)
	_now = null


static func write(sp: EnemySpawner, who: String, s: int) -> void:
	var p := FoePairs.of(sp)
	if p:
		print("[vs-pair] %s seed %d off %s done %d broken %d delayed %d kinds %s calls %s" % [who, s, FoePairs.sim_off, p.done, p.broken, p.delayed, str(p.kinds).replace(" ", ""), str(p.calls).replace(" ", "")])
	if FoePairSync.on() and FoePairSync.of(sp):
		print("[pair-sync] %s seed %d %s" % [who, s, JSON.stringify(FoePairSync.of(sp).counts)])
	if _now:
		print("[pair-why] %s seed %d %s" % [who, s, JSON.stringify(_now.report())])
		print("[pair-end] %s seed %d %s %s" % [who, s, GameSettings.difficulty_id, JSON.stringify(_now.ended())])
	stop()


func _step() -> void:
	if _tree.paused or not is_instance_valid(_m) or not _m.state.is_playing() or _m.is_choosing():
		return
	var w := _sp.waves
	var boss: bool = _sp.boss_spawned_once or (w != null and w.phase in [WaveRunner.Phase.BOSS_WAIT, WaveRunner.Phase.BOSS])
	tick(FoePairs.of(_sp), "boss" if boss else "w%d" % (maxi(w.index, 0) + 1 if w else 0), 1.0 / 60.0)


## 틱 하나 (시험도 부른다). 협공 노드가 이 틱을 돌기 바로 전.
func tick(p: FoePairs, wave: String, dt: float) -> void:
	if p == null:
		return
	_clock += dt
	_follow(p)
	if wave != _at:
		if waves.has(_at):
			waves[_at].open = false
		_at = wave
	if not waves.has(wave):
		waves[wave] = {"calls": 0, "seen": {}, "most": 0, "lives": [], "firsts": [], "gate": {}, "open": true}
	var r: Dictionary = waves[wave]
	var n := 0
	for c in p.sp.get_children():
		var e := c as Enemy
		if e and FoePairs._alive(e) and FoePairs.fits(e.data, p._bosses()) and not e.has_meta(EnemyDeathPose.META) and not SpawnEntry.rising(e):
			n += 1
			r.seen[e.get_instance_id()] = true
	r.most = maxi(r.most, n)
	var duo: Array = [p.herder.get_instance_id(), p.waiter.get_instance_id()] if p._both() else []
	duo.sort()  # 몰이와 짝을 바꾸는 것은 같은 짝
	if duo != _duo:
		if not _duo.is_empty() and not _shouted:
			r.lives.append(snappedf(_life, 0.1))
		_duo = duo
		_life = 0.0
		_shouted = false
	if duo.is_empty():
		_was = FoePairs.Step.REST
		return
	_life += dt
	if p.step == FoePairs.Step.CALL and _was != FoePairs.Step.CALL:
		r.calls += 1
		if not _shouted:
			r.firsts.append(snappedf(_life, 0.1))
		_shouted = true
	elif p.step == FoePairs.Step.REST and p.left <= 0.0:
		var g := gate(p)
		r.gate[g] = snappedf(float(r.gate.get(g, 0.0)) + dt, 0.001)
	_was = p.step


## 외침부터 끝까지 따라간다.
func _follow(p: FoePairs) -> void:
	_watch_hero(MetaRef.valid(p.sp.target) as Node2D)
	if p.step != FoePairs.Step.REST:
		if _run.is_empty() or p.step == FoePairs.Step.CALL and int(_run.at) != FoePairs.Step.CALL:
			_run = {"k": p.last, "beat": 0, "at": p.step, "hits": 0, "dmg": 0, "stum": false, "move": p.move, "done": p.done, "delayed": p.delayed, "ent": 0, "gin": 0, "gst": 0, "gsf": 0, "ova": 0, "ovm": 0, "ovo": 0, "ovs": 0, "sw": false, "gup": 0, "duo": [p.herder, p.waiter], "near": -1}
			ends.append(_run)
			_crowd(p, true)
		if p.step != _run.at and p.step in [FoePairs.Step.HERD, FoePairs.Step.AMBUSH, FoePairs.Step.THIRD]:
			_run.beat += 1
		_run.at = p.step
		_run.sw = _run.sw or p.move != _run.move
		_run.move = p.move
		_run.stum = _run.stum or p.move != null and p.stumble > 0
		_run.near = _nearest(p)
		_crowd(p, false)
	elif not _run.is_empty() and not _run.has("end"):
		_run.end = end_of(p, _run)
		_run.over = _clock
		_run.slot = _cast if _clock - _cast_at <= CAST_KEEP else 0
		_run.at = FoePairs.Step.keys()[_run.at]
		var who: Variant = _run.duo[0]
		_run.near = is_instance_valid(who) and int(_run.near) == (who as Object).get_instance_id()
	elif _run.has("over") and _clock - float(_run.over) > SHOT_FLY:
		_run = {}


## 끝난 까닭: done 끝까지 · dead 짝 하나가 쓰러짐 · late 못 나가고 미뤄짐 · stun 먼저 치는 쪽이 휘청 · cut 셋째를 때려서 끊음 · push 밀침 · around 방패를 돌아감.
static func end_of(p: FoePairs, r: Dictionary) -> String:
	if p.done > int(r.done):
		return "done"
	for one: Variant in r.duo:
		if not FoePairs._alive(one):
			return "dead"
	if p.delayed > int(r.delayed):
		return "late"
	var guard: Enemy = r.duo[0]
	if FoePairs._shaken(guard):
		return "stun"
	if int(r.at) == FoePairs.Step.THIRD:
		return "cut"
	if int(r.beat) >= 2:  # 다시 겨눌 때는 돌아가도 안 끊긴다
		return "push"
	var m: FoePairMoveData = r.move  # 끝나면 p.move는 비어 있다
	return "push" if m and guard.global_position.distance_to(p.spot) > m.push_px else "around"


## 협공 동안 짝이 아닌 적: 첫 부름은 지금 모습만 적고, 그 뒤 달라진 것을 센다.
func _crowd(p: FoePairs, first: bool) -> void:
	if first:
		_out.clear()
		_over.clear()
		_ups.clear()
		_in = GruntSquads._squads.filter(func(s: GruntSquads.Squad) -> bool: return s.inside)
	for s in GruntSquads._squads:
		if s.inside and not _in.has(s):
			_run.ent += 1
	_in = GruntSquads._squads.filter(func(s: GruntSquads.Squad) -> bool: return s.inside)
	var told: bool = _run.duo.any(func(x: Variant) -> bool: return FoePairs._alive(x) and (x as Enemy).attack.state == EnemyAttack.State.WINDUP) and p.step != FoePairs.Step.CALL
	for c in p.sp.get_children():
		var e := c as Enemy
		if e == null or e in _run.duo or not FoePairs._alive(e) or e.attack == null or _hero == null or (e.data and e.data.is_boss):
			continue
		var id := e.get_instance_id()
		var far := e.global_position.distance_to(_hero.global_position) > NEAR
		if first:
			_out[id] = far
			_run.gup += int(e.attack.state == EnemyAttack.State.WINDUP)
		elif _out.get(id, true) and not far:
			_run.gin += int(not e.has_meta(FoePairLadder.LANE))
			_out[id] = false
		if not first and e.attack.windup_serial > int(_ups.get(id, e.attack.windup_serial)):
			_run.gst += 1
			_run.gsf += int(e.formation != null)
		_ups[id] = e.attack.windup_serial
		if told and e.attack.state == EnemyAttack.State.WINDUP and int(_over.get(id, -1)) != e.attack.windup_serial:
			_over[id] = e.attack.windup_serial
			_run["ovo" if e.formation == null else "ova" if e.attack.is_shoot() else "ovm"] += 1
			_run.ovs += int(e.formation == null and FoePairHush.in_way(p, e, _hero.global_position))


func _nearest(p: FoePairs) -> int:
	var best := INF
	var id := -1
	if _hero == null:
		return id
	for c in p.sp.get_children():
		var e := c as Enemy
		if e and FoePairs._alive(e) and not SpawnEntry.rising(e) and e.global_position.distance_squared_to(_hero.global_position) < best:
			best = e.global_position.distance_squared_to(_hero.global_position)
			id = e.get_instance_id()
	return id


func _watch_hero(h: Node2D) -> void:
	if h == _hero or h == null:
		return
	_hero = h
	var body := h as Player
	if body and body.health:
		body.health.damaged.connect(_on_hurt)
	var caster := h.get_node_or_null("SkillCaster") as SkillCaster
	if caster:
		caster.skill_started.connect(func(slot: SkillCaster.Slot, _def: SkillDef) -> void:
			_cast = slot
			_cast_at = _clock)


func _on_hurt(_e: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied > 0 and not _run.is_empty() and is_instance_valid(HitLog.cur) and HitLog.cur in _run.duo:
		_run.hits += 1
		_run.dmg += applied


## 적은 것만 (노드 없이).
func ended() -> Array:
	var out: Array = []
	for r: Dictionary in ends:
		out.append({"k": r.k, "beat": r.beat, "at": r.at if r.has("end") else FoePairs.Step.keys()[r.at], "hits": r.hits, "dmg": r.dmg, "stum": r.stum, "ent": r.ent, "gin": r.gin, "gst": r.gst, "gsf": r.gsf, "ova": r.ova, "ovm": r.ovm, "ovo": r.ovo, "ovs": r.ovs, "sw": r.sw, "gup": r.gup, "end": r.get("end", "open"), "slot": r.get("slot", 0), "near": r.near if r.has("end") else false})
	return out


## 쉼이 끝난 짝이 지금 못 외치는 문 (FoePairs.tick과 같은 차례): boss 대장이 살아 있음 · busy 제 공격·묶임 · far 영웅이 멂 · off 화면 밖 · tell 다른 예고 · none.
static func gate(p: FoePairs) -> String:
	var hero := MetaRef.valid(p.sp.target) as Node2D
	if hero == null:
		return "none"
	if not p._boss_ok():
		return "boss"
	if not FoePairs._ready_for(p.herder) or not FoePairs._ready_for(p.waiter):
		return "busy"
	if p.herder.global_position.distance_to(hero.global_position) > p.data.start_range:
		return "far"
	if FightSense.on_screen(p.sp, p.herder.global_position) == 0 or FightSense.on_screen(p.sp, p.waiter.global_position) == 0:
		return "off"
	return "none" if FoePairMoves.quiet(p) else "tell"


## 물결 한 칸의 까닭 하나: call 외침 · none 적장 없음 · one 하나뿐 · apart 둘 이상 나왔지만 함께 산 때가 없음
## · early 짝마다 쉼이 끝나기 전에 풀림 · gate_<문> 쉼은 끝났는데 그 문에 가장 오래 걸림.
static func why(r: Dictionary) -> String:
	if int(r.calls) > 0:
		return "call"
	if int(r.most) < 2:
		return ["none", "one", "apart"][mini(r.seen.size() if r.seen is Dictionary else int(r.seen), 2)]
	var best := ""
	for g: String in r.gate:
		if best == "" or r.gate[g] > r.gate[best]:
			best = g
	return "early" if best == "" else "gate_" + best


func report() -> Dictionary:
	if waves.has(_at) and not _duo.is_empty() and not _shouted:
		waves[_at].lives.append(snappedf(_life, 0.1))
	var out := {}
	for k: String in waves:
		var r: Dictionary = waves[k].duplicate()
		r["why"] = why(r)
		r["seen"] = r.seen.size()
		out[k] = r
	return out
