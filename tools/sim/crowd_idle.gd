class_name CrowdIdle
extends RefCounted
## 졸병이 곁에 있는데 아무도 치지 않는 시간 재기 (CrowdTally가 매 틱 부른다, 게임은 읽기만).
##   nears = 330 안에 큰 대형 밖 근접 졸병이 셋 이상 (맞아서 굳었거나 밀리는 졸병은 뺀다: 영웅이 이긴 시간) 있던 초, gap2 = 그동안 예고 없이 이어진 시간이 2초를 넘은 몫의 합, gapmax = 가장 길게 이어진 초.
##   셋 아래로 줄거나 누가 치기 시작하면 0부터. 모두 멈춰야 하는 때 (전장 띠·큰 사건·대장 큰 한 방)는 세지 않는다.
##   [crowd-gap] 3초를 넘은 빈 시간: 시각, 길이, 2초째에 곁 졸병의 까닭 (CrowdTally.why, 줄에서 기다리면 앞에 r_), 들어와 있던 무리 수, 대장이 있나.
##   [crowd-died] 사라진(죽은) 졸병 수: all 모두, line 줄에서 기다리다, line_ready 그때 420 안에서 칠 준비가 됐던, line_ready_new 그 가운데 한 번도 못 친.
##   [crowd-foe] 졸병 종류마다: n 330 안에 온 수, hit 한 번이라도 예고한 수, st 예고 수, far 330 밖에서 시작한 예고 수, first 온 뒤 첫 예고까지 초 평균, sec 330 안에 있던 초.

const NEAR := 330.0
const MEN := 3
const LONG := 3.0

var nears := 0.0
var gap2 := 0.0
var gapmax := 0.0
var _run := 0.0
var _gaps: Array[String] = []
var _snap := ""
var _foe := {}
var _came := {}
var _p: Player
var _t := 0
var _close := 0
var _began := false
var _hush := false
var _whys := {}
var _last := {}  # 적 → [마지막으로 본 틱, 줄에서 기다리나, 칠 수 있었나, 친 적 있나]
var _died := {"all": 0, "line": 0, "line_ready": 0, "line_ready_new": 0}


func open(p: Player, t: int) -> void:
	_p = p
	_t = t
	_close = 0
	_began = false
	_hush = TellUnderUi.banner_holding() or SetPieceHush.holding()
	_whys = {}


func note(e: Enemy, on: bool, why: String) -> void:
	var id := e.get_instance_id()
	var here := e.global_position.distance_to(_p.global_position) <= NEAR
	_began = _began or on
	_close += int(here and why != "hurt")
	_hush = _hush or (_run > 1.0 and BossHush.holds(e))
	if here:
		var k := ("r_" if e.brain.on_ring else "") + why
		_whys[k] = int(_whys.get(k, 0)) + 1
	_kind(String(e.data.id), id, on, here)
	_last[id] = [_t, e.brain.on_ring, e.brain.ready_in <= e.brain.squads.lead and e.global_position.distance_to(_p.global_position) <= e.brain.squads.reach, on or (_last.has(id) and _last[id][3])]


func _kind(k: String, id: int, on: bool, here: bool) -> void:
	if not _foe.has(k):
		_foe[k] = {"n": 0, "hit": 0, "st": 0, "far": 0, "first": 0.0, "sec": 0.0}
	var f: Dictionary = _foe[k]
	f["far"] += int(on and not here)
	if here and not _came.has(id):
		_came[id] = _t
		f["n"] += 1
	if not _came.has(id):
		return
	f["sec"] += float(here) / 60.0
	f["st"] += int(on)
	if on and int(_came[id]) >= 0:
		f["hit"] += 1
		f["first"] += (_t - int(_came[id])) / 60.0
		_came[id] = -1


func close() -> void:
	for id: int in _last.keys():
		var l: Array = _last[id]
		if l[0] < _t:
			_died["all"] += 1
			_died["line"] += int(l[1])
			_died["line_ready"] += int(l[1] and l[2])
			_died["line_ready_new"] += int(l[1] and l[2] and not l[3])
			_last.erase(id)
	if _began or _close < MEN or _hush:
		_end()
	if _close < MEN or _hush:
		return
	var was := _run
	_run += 1.0 / 60.0
	nears += 1.0 / 60.0
	gap2 += 1.0 / 60.0 if _run > 2.0 else 0.0
	gapmax = maxf(gapmax, _run)
	if was < 2.0 and _run >= 2.0:
		_snap = "%s inside %d boss %d" % [JSON.stringify(_whys), GruntSquads._squads.filter(func(s: GruntSquads.Squad) -> bool: return s.inside).size(), int(_p.get_tree().get_nodes_in_group(Enemy.GROUP).any(func(x: Node) -> bool: return x is Enemy and (x as Enemy).data and (x as Enemy).data.is_boss))]


func _end() -> void:
	if _run > LONG:
		_gaps.append("t %.1f len %.1f %s" % [_t / 60.0, _run, _snap])
	_run = 0.0


func finish(label: String, sd: int) -> void:
	_end()
	for g in _gaps:
		print("[crowd-gap] %s seed %d %s" % [label, sd, g])
	print("[crowd-died] %s seed %d %s" % [label, sd, JSON.stringify(_died)])
	for k: String in _foe:
		var w: Dictionary = _foe[k]
		w["first"] = snappedf(float(w["first"]) / maxf(w["hit"], 1.0), 0.01)
		w["sec"] = snappedf(w["sec"], 0.1)
		print("[crowd-foe] %s %s seed %d %s" % [label, k, sd, JSON.stringify(w)])
