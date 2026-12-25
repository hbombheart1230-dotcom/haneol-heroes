class_name PairTally
extends RefCounted
## 협공 셈 (12-25). 게임은 읽기만.
## [vs-pair] 전장/영웅 seed 씨앗 done 끝난 수 broken 깨진 수 delayed 미룬 수 kinds {종류 번호: 끝난 수} calls {종류 번호: 외친 수} (마지막 번호 = 몰고 기다렸다 치기).
## [pair-why] 전장/영웅 seed 씨앗 {물결: 칸} — 물결마다 왜 안 외쳤나 (메인 12-25): why 까닭 (아래 why()) · calls 외친 수 · seen 나온 적장 수 · most 함께 산 적장 수
##   lives 외치지 못하고 끝난 짝이 산 초들 · firsts 짝이 선 뒤 첫 외침까지 초들 · gate 쉼이 끝났는데 못 외친 초 (문마다) · open 물결이 끝나기 전에 판이 끝남

static var _now: PairTally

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
	FoePairHerd.no_wait = OS.get_environment("HH_AP_PAIR_NOWAIT") == "1"
	FoePairs.quick = OS.get_environment("HH_AP_PAIR_QUICK") == "1"  # 첫 외침을 난이도대로 앞당김 (FoePairData.first_waits)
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
	if _now:
		print("[pair-why] %s seed %d %s" % [who, s, JSON.stringify(_now.report())])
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
