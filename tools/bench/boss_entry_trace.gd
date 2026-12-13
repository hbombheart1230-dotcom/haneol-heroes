extends RefCounted
## 벤치 전용 (끊김 12-13, S20 한산 3물결 165~172ms): 우두머리·중간 우두머리가 나오는 프레임과 그 뒤 몇 프레임을 폰에서 나눠 적는다.
##   pre_ms  = 그 프레임 시작부터 boss_spawned까지 (몸 만들기 spawn_at·물결 처리 등 스크립트)
##   frame   = 프레임 길이, proc = 스크립트 처리(Performance TIME_PROCESS), rcpu·rgpu = 그리기 CPU·GPU (뷰포트 측정)
## logcat 줄: [bossentry] <전장> <적 id> pre_ms <> frames <ms/proc/rcpu/rgpu, ...>
## 게임 코드는 건드리지 않는다: SceneTree.node_added로 EnemySpawner를 찾아 신호에 붙는다.

const FRAMES := 6

var tree: SceneTree
var stage := ""
var _frame_start := 0
var _left := -1
var _pre := 0.0
var _last := 0
var _rows := PackedStringArray()
var _who := ""
var _phys_start := 0
var _emit := 0
var _split := ""
var _prev: Array[float] = []
var _before := ""
## 나온 뒤 이 시간(초) 동안 40ms 넘는 프레임을 그 프레임에 생긴 노드 이름과 함께 적는다 (S20: 나온 뒤 2.5~3초의 169ms).
const WATCH_SEC := 4.5
## 싸움 시작(첫 적)부터 이 시간(초) 동안 처음 생기는 노드 종류를 적는다 (1물결 멈칫: S20 7~12초 122~136ms).
const START_SEC := 20.0
var _fight_t := -1
var _kinds := {}
const LoadWatch := preload("res://tools/bench/load_watch.gd")
var _loads := LoadWatch.new()
var _loads_on := false
var _watch := 0.0
var _since := 0.0
var _added := PackedStringArray()  # 신호 앞 프레임 길이들 (가장 최근이 끝)


func _init(t: SceneTree) -> void:
	tree = t
	tree.node_added.connect(_on_node)
	tree.process_frame.connect(_on_frame)
	tree.physics_frame.connect(func() -> void:
		if _phys_start < _frame_start:  # 이 프레임의 첫 물리 틱 시작
			_phys_start = Time.get_ticks_usec())
	RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), true)


func _on_node(n: Node) -> void:
	if _watch > 0.0 and _added.size() < 40:
		_added.append("%s:%s" % [n.get_class(), n.name])
	if n is Enemy and _fight_t < 0:  # 첫 적 = 싸움 시작: 여기부터 처음 생기는 노드 종류를 시각과 함께 (1물결 멈칫 12-13)
		_fight_t = Time.get_ticks_usec()
		_kinds.clear()
		_watch = START_SEC  # 40ms 넘는 프레임도 이 동안 적는다
		_loads.start()
		print("[benchstart] %s %d" % [stage, Time.get_ticks_msec()])
		_loads_on = true
		_since = 0.0
	if _fight_t >= 0:
		var sc: Script = n.get_script()
		var kind := String(sc.get_global_name()) if sc and sc.get_global_name() != &"" else n.get_class()
		if not _kinds.has(kind):
			_kinds[kind] = true
			if (Time.get_ticks_usec() - _fight_t) / 1e6 < START_SEC:
				print("[benchfirst] %s %.2fs %s" % [stage, (Time.get_ticks_usec() - _fight_t) / 1e6, kind])
	if n is EnemySpawner:
		_fight_t = -1
		(n as EnemySpawner).boss_spawned.connect(_on_boss)
		(n as EnemySpawner).elite_spawned.connect(func(e: Enemy) -> void:
			if e.is_in_group(Enemy.BOSS_GROUP) or (e.data and e.data.boss_feel):  # 중간 우두머리 (S20 3물결 '우두머리' 칸이 이것)
				_on_boss(e))


func _on_boss(b: Enemy) -> void:
	if _left > 0:  # 같은 틀에 둘 (무리): 첫 것만 재고 이름만 더한다
		_who += "+" + String(b.data.id if b.data else &"?")
		return
	_who = String(b.data.id if b.data else &"?")
	_before = ",".join(_prev.map(func(x: float) -> String: return "%.0f" % x))
	_emit = Time.get_ticks_usec()
	_watch = WATCH_SEC
	_since = 0.0
	_pre = (_emit - _frame_start) / 1000.0
	_last = _frame_start
	_left = FRAMES
	_rows.clear()


func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	if _loads_on and _fight_t >= 0:
		var secs := (now - _fight_t) / 1e6
		for path in _loads.poll():
			print("[benchload] %s %.2fs %s" % [stage, secs, path])
		_loads_on = secs < START_SEC
	if _left == FRAMES:  # 나온 프레임 나누기: 앞 프레임 끝~물리 시작(그리기·기다림) / 물리 시작~신호 / 신호~처리 시작
		_split = "idle %.1f phys_to_emit %.1f emit_to_proc %.1f" % [(_phys_start - _frame_start) / 1000.0 if _phys_start > _frame_start else -1.0,
			(_emit - _phys_start) / 1000.0, (now - _emit) / 1000.0]
	if _left > 0:
		var vp := tree.root.get_viewport_rid()
		_rows.append("%.1f/%.1f/%.1f/%.1f" % [(now - _last) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(),
			RenderingServer.viewport_get_measured_render_time_gpu(vp)])
		_last = now
		_left -= 1
		if _left == 0:
			print("[bossentry] %s %s before %s pre_ms %.1f (%s) frames %s" % [stage, _who, _before, _pre, _split, ", ".join(_rows)])
	if _watch > 0.0 and _frame_start > 0:
		var ms := (now - _frame_start) / 1000.0
		_since += ms / 1000.0
		if ms > 40.0:
			var vp2 := tree.root.get_viewport_rid()
			print("[bosslong] %s +%.2fs %.1fms phys_start %.1f rcpu %.1f rgpu %.1f ts %.2f added %d %s" % [stage, _since, ms,
				(_phys_start - _frame_start) / 1000.0 if _phys_start > _frame_start else -1.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp2) + RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(vp2), Engine.time_scale, _added.size(), " ".join(_added)])
		_watch -= ms / 1000.0
	_added.clear()
	if _frame_start > 0:
		_prev.append((now - _frame_start) / 1000.0)
		if _prev.size() > 4:
			_prev.pop_front()
	_frame_start = now
