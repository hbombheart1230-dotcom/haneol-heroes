class_name TideTally
extends RefCounted
## 물결의 숨 재기 (자동 조작 전용, 읽기만): HH_AP_TIDE=1이면 물결마다 [vs-tide] 한 줄 (JSON).
##   secs 물결 길이 (싸움 구간), alive 살아 있는 적 평균·최대, seen 화면 안 평균, low 화면 안 적이 둘 이하인 초,
##   quiet 5초 넘게 아무도 안 친 (영웅이 적을, 적이 영웅을) 때의 초, gap 가장 긴 조용한 틈, hits 영웅이 친 수,
##   tides 밀물마다 [물결 시작 뒤 초, 앞줄이 REACH px 안에 닿기까지 초].
## HH_AP_NO_TIDE=1: 짝 재기의 '끔' (밀물 값을 0으로, 시험 판만 — 0이면 등장 난수도 옛 판과 같다).

const REACH := 130.0
const QUIET := 5.0

var on := OS.get_environment("HH_AP_TIDE") == "1"
var _m: Node
var _label := ""
var _i := -1
var _r := {}
var _still := 0.0
var _hits := 0
var _hp := 0
var _tide := -1
var _born := {}


static func off_if_asked(st: StageTheme) -> void:
	if st == null or st.waves == null:  # 끝없는 싸움 벌판은 물결이 없다
		return
	var size := OS.get_environment("HH_AP_TIDE_SIZE")
	for w: WaveData in st.waves.waves:
		if OS.get_environment("HH_AP_NO_TIDE") == "1":
			w.tide = 0
		elif size != "" and w.tide > 0:
			w.tide = int(size)


static func begin(m: Node, label: String) -> TideTally:
	var t := TideTally.new()
	t._m = m
	t._label = label
	if t.on:
		m.get_tree().physics_frame.connect(t._tick)
	return t


func _tick() -> void:
	if not is_instance_valid(_m) or not _m.is_inside_tree() or _m.get_tree().paused or not _m.state.is_playing() or _m.is_choosing():
		return
	var sp: EnemySpawner = _m.spawner
	var run := sp.waves != null and sp.waves.phase == WaveRunner.Phase.RUN
	if not run or sp.waves.index != _i:
		flush()
		if not run:
			return
		_i = sp.waves.index
		_r = {"n": 0, "sum": 0, "max": 0, "seen": 0, "low": 0, "quiet": 0.0, "gap": 0.0, "hits": 0, "tides": []}
		_still = 0.0
		_tide = -1
		_hits = Feedback.hit_serial
		_hp = _m.player.health.current
	var view := CameraView.rect(_m.get_viewport())
	var alive := 0
	var seen := 0
	var near := INF
	var at: Vector2 = _m.player.global_position
	for c in sp.get_children():
		var e := c as Enemy
		if e == null or e.is_queued_for_deletion() or e.health == null or e.health.is_dead():
			continue
		alive += 1
		seen += 1 if view.has_point(e.global_position) else 0
		if _born.get(e.get_instance_id(), -2) == -2:
			_born[e.get_instance_id()] = sp.waves.tide.index if sp.waves.tide and e.formation == null else -1
		if int(_born[e.get_instance_id()]) == _tide and _tide >= 0:
			near = minf(near, e.global_position.distance_to(at))
	_r["n"] += 1
	_r["sum"] += alive
	_r["max"] = maxi(_r["max"], alive)
	_r["seen"] += seen
	_r["low"] += 1 if seen <= 2 else 0
	if sp.waves.tide and sp.waves.tide.index != _tide:
		_tide = sp.waves.tide.index
		(_r["tides"] as Array).append([snappedf(_r["n"] / 60.0, 0.1), -1.0])
	elif near <= REACH and not (_r["tides"] as Array).is_empty() and float(_r["tides"][-1][1]) < 0.0:
		_r["tides"][-1][1] = snappedf(_r["n"] / 60.0 - float(_r["tides"][-1][0]), 0.1)
	var hp: int = _m.player.health.current
	if Feedback.hit_serial != _hits or hp < _hp:
		_r["hits"] += maxi(Feedback.hit_serial - _hits, 0)
		_close_gap()
	else:
		_still += 1.0 / 60.0
	_hits = Feedback.hit_serial
	_hp = hp


func _close_gap() -> void:
	_r["gap"] = maxf(_r["gap"], snappedf(_still, 0.1))
	if _still > QUIET:
		_r["quiet"] += snappedf(_still, 0.1)
	_still = 0.0


func flush() -> void:
	if _i < 0 or _r.is_empty():
		return
	_close_gap()
	var n := maxf(_r["n"], 1.0)
	print("[vs-tide] %s w%d %s" % [_label, _i + 1, JSON.stringify({"secs": snappedf(n / 60.0, 0.1), "alive": snappedf(_r["sum"] / n, 0.01), "max": _r["max"],
		"seen": snappedf(_r["seen"] / n, 0.01), "low": snappedf(_r["low"] / 60.0, 0.1), "quiet": _r["quiet"], "gap": _r["gap"], "hits": _r["hits"], "tides": _r["tides"]})])
	_i = -1
	_r = {}


func finish() -> void:
	if not on:
		return
	flush()
	if is_instance_valid(_m) and _m.is_inside_tree() and _m.get_tree().physics_frame.is_connected(_tick):
		_m.get_tree().physics_frame.disconnect(_tick)
