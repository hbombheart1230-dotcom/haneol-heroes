class_name TellLog
extends RefCounted
## 예고 빈도·원거리 박자 측정 (자동 조작 전용, 읽기만 — 게임 값은 그대로; 원거리 리듬 세션 12-09).
##   HH_AP_TELL=1 이면 판마다 [vs-tell] 한 줄 (JSON).
## 예고 = 적 공격이 WINDUP에 들어간 순간 (VsTally.windups와 같은 정의). 전장 사건(포격·화약통)의 바닥 표시는 따로 안 센다.
## 등급: boss = is_boss, mid = boss_feel 있음(중간 우두머리), elite = is_elite, grunt = 나머지.
## 원거리 = 그 공격의 kind가 SHOOT. 동시 = 이번 틱에 WINDUP인 적 수 (전부 / 영웅 화면 안).
## 원거리 박자 (우두머리 물결 전만): 가장 가까운 적이 탭 거리 밖이면 '걷기', 그 적이 원거리면 '원거리로 걷기'.
## 남은 적이 모두 원거리인데 탭 거리 밖 = '원거리 뒤쫓기'. 기 모으기를 시작할 때 가장 가까운 적이 원거리·탭 거리 밖이면 '원거리용 모으기'.

const TIERS := ["grunt", "elite", "mid", "boss"]
const WIN := 10.0  # 물결 안 '몰림' 창 (초)

var on := OS.get_environment("HH_AP_TELL") == "1"
var now := 0.0
var _last := {}
var _born := {}  # 원거리 적 → 처음 본 시각
## 물결 → {t, starts{tier}, ranged, conc, conc_on, peak10, _ts[]}
var waves := {}
var total := {"grunt": 0, "elite": 0, "mid": 0, "boss": 0}
var ranged_starts := 0
var conc_max := 0
var conc_on_max := 0
var r := {"pre_t": 0.0, "fight": 0.0, "walk": 0.0, "walk_ranged": 0.0, "chase_ranged_only": 0.0,
	"charges": 0, "charges_ranged": 0, "dashes_ranged": 0, "shots": 0, "deflects": 0, "chain_hops": 0, "bot_tries": 0, "arrow_hits": 0,
	"ranged_seen": 0, "ranged_dead": 0, "ranged_life": 0.0, "ranged_dist_sum": 0.0, "ranged_dist_n": 0,
	"off_secs": 0.0, "off_ranged_secs": 0.0, "off_hard_secs": 0.0, "seen": 0, "seen_ranged": 0, "seen_hard": 0}  # 화면 밖 체류 (적·초, 12-10)
var _seen := {}
var oc := OffCause.new()  # 화면 밖 원거리 원인 (연구, 12-13)
var _was_charging := false
var _was_dash := false
var _tree: SceneTree
var _hp := -1


func start(tree: SceneTree) -> void:
	if not on:
		return
	_tree = tree
	if not tree.node_added.is_connected(_on_added):
		tree.node_added.connect(_on_added)


func stop() -> void:
	if _tree and _tree.node_added.is_connected(_on_added):
		_tree.node_added.disconnect(_on_added)


func _on_added(n: Node) -> void:
	if n is EnemyArrow:
		r["shots"] += 1
	elif n is ArrowDeflect:
		if (n as ArrowDeflect).hit_ids.is_empty():
			r["deflects"] += 1
		else:
			r["chain_hops"] += 1  # 사슬 이음 (12-09 A)


static func tier(e: Enemy) -> String:
	if e.data == null:
		return "grunt"
	if e.data.is_boss:
		return "boss"
	if e.data.boss_feel != null:
		return "mid"
	return "elite" if e.data.is_elite else "grunt"


static func is_ranged(e: Enemy) -> bool:
	var a: EnemyAttackData = e.attack.data if e.attack and e.attack.data else (e.data.attack if e.data else null)
	return a != null and a.kind == EnemyAttackData.Kind.SHOOT


func _w(name: String) -> Dictionary:
	if not waves.has(name):
		waves[name] = {"t": 0.0, "grunt": 0, "elite": 0, "mid": 0, "boss": 0, "ranged": 0, "conc": 0, "conc_on": 0, "peak10": 0, "_ts": []}
	return waves[name]


## 한 틱 (고르기·멈춤이 아닐 때). charging = 이번 틱에 봇이 기 모으는 중, tap = 봇 탭 거리.
func tick(wave: String, list: Array, p: Player, charging: bool, tap: float) -> void:
	if not on or p == null or not is_instance_valid(p):
		return
	var dt := 1.0 / 60.0
	now += dt
	var w := _w(wave)
	w["t"] += dt
	var conc := 0
	var conc_on := 0
	var pp := p.global_position
	var near: Enemy = null
	var nd := INF
	var any_melee := false
	var targets := 0
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null:
			continue
		var st: int = e.attack.state
		if st == EnemyAttack.State.WINDUP:
			conc += 1
			if VsTally.on_screen(e.global_position, pp):
				conc_on += 1
			if int(_last.get(e, -1)) != EnemyAttack.State.WINDUP:
				var tr := tier(e)
				total[tr] += 1
				w[tr] += 1
				var ts: Array = w["_ts"]
				ts.append(now)
				while not ts.is_empty() and now - float(ts[0]) > WIN:
					ts.pop_front()
				w["peak10"] = maxi(int(w["peak10"]), ts.size())
				if is_ranged(e):
					ranged_starts += 1
					w["ranged"] += 1
		_last[e] = st
		if e.data and (e.data.move_speed <= 0.0 and not e.data.is_boss or not e.data.auto_target):
			continue  # 세운 것·깃발은 쫓을 상대가 아님
		targets += 1
		_off(e, dt)
		var d := e.global_position.distance_to(pp)
		if is_ranged(e):
			if not _born.has(e):
				_born[e] = now
				r["ranged_seen"] += 1
				r["ranged_dist_sum"] += d
				r["ranged_dist_n"] += 1
		else:
			any_melee = true
		if d < nd:
			nd = d
			near = e
	w["conc"] = maxi(int(w["conc"]), conc)
	w["conc_on"] = maxi(int(w["conc_on"]), conc_on)
	conc_max = maxi(conc_max, conc)
	conc_on_max = maxi(conc_on_max, conc_on)
	_ranged_deaths(list)
	oc.tick(now, dt, wave, list, p)
	if _last.size() > 4000:
		_last.clear()
	var hp := p.health.current
	if _hp >= 0 and hp < _hp and p.hit_log and String(p.hit_log.last) == "arrow":
		r["arrow_hits"] += 1
	_hp = hp
	var dash := p.is_dashing()
	if wave != "boss" and near != null:
		r["pre_t"] += dt
		var far := nd > tap
		var rn := is_ranged(near)
		if far:
			r["walk"] += dt
			if rn:
				r["walk_ranged"] += dt
			if not any_melee and targets > 0:
				r["chase_ranged_only"] += dt
		else:
			r["fight"] += dt
		if charging and not _was_charging:
			r["charges"] += 1
			if rn and far:
				r["charges_ranged"] += 1
		if dash and not _was_dash and rn and far:
			r["dashes_ranged"] += 1
	_was_charging = charging
	_was_dash = dash


## 화면 밖 체류: 쫓는 적마다 판정 화면(OffscreenCatchup.is_off, 여유 24) 밖이면 dt를 더한다. 처음 본 적 수도 센다.
func _off(e: Enemy, dt: float) -> void:
	var hard := e.data != null and (e.data.is_elite or e.data.is_boss or e.data.boss_feel != null or e.data.super_armor)
	var rn := is_ranged(e)
	if not _seen.has(e):
		_seen[e] = true
		r["seen"] += 1
		r["seen_ranged"] += int(rn)
		r["seen_hard"] += int(hard)
	if not OffscreenCatchup.is_off(e.get_viewport(), e.global_position, 24.0):
		return
	r["off_secs"] += dt
	if rn:
		r["off_ranged_secs"] += dt
	if hard:
		r["off_hard_secs"] += dt


func _ranged_deaths(list: Array) -> void:
	for e in _born.keys():
		if not is_instance_valid(e) or not list.has(e):
			r["ranged_dead"] += 1
			r["ranged_life"] += now - float(_born[e])
			_born.erase(e)


func line(stage: String, miss: float, s: int, total_t: float) -> String:
	var wv := {}
	for k in waves:
		var w: Dictionary = (waves[k] as Dictionary).duplicate()
		w.erase("_ts")
		w["t"] = snappedf(float(w["t"]), 0.1)
		wv[k] = w
	var out := {"t": snappedf(total_t, 0.1), "tiers": total, "ranged": ranged_starts, "conc": conc_max, "conc_on": conc_on_max, "waves": wv}
	r["bot_tries"] = SimDeflect.tries
	out["oc"] = oc.summary()
	for k in r:
		out[k] = snappedf(float(r[k]), 0.01) if r[k] is float else r[k]
	return "[vs-tell] game %s miss %d%% seed %d: %s" % [stage, roundi(miss * 100.0), s, JSON.stringify(out)]
