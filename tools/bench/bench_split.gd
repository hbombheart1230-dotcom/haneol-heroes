extends RefCounted
## 끊김 측정용: 한 프레임의 시간을 나눠 잰다 (물리·_process·_draw·그리기 제출·나머지). 측정용 앱에서만 쓴다.
## 방법: 시각 표시를 이어 찍어, 앞 표시부터 지금까지를 한 칸에 더한다 (칸끼리 겹치지 않는다).
##  - SceneTree.physics_frame / process_frame, RenderingServer.frame_pre_draw / frame_post_draw
##  - 감시 노드 넷 (우선순위 -1000·499·599·900): 노드를 '그 밖 < 적·전투(500) < 효과·투사체(600)' 차례로 돌게 해 사이를 잰다
##  - 모든 CanvasItem의 draw 신호. 4.7은 신호를 _draw보다 **먼저** 낸다(2026-12-03 시험): 신호부터 다음 표시까지가 그 항목 몫.
##    그래서 내 연결을 다른 draw 연결(신호로 그리는 층)보다 앞에 둔다. 묶음 끝은 첫 신호 때 걸어 둔 미룬 호출이 닫는다.
##  - bot = 자동 플레이의 생각 (physics_frame 신호, 노드들보다 먼저). 사람이 하는 판에는 없는 시간이라 따로 뺀다: 대장전에서 한 걸음에 10~15ms로
##    튀어 게임이 느린 것처럼 보였다 (S20, 01-03)
## 한계: 엔진 Control(글 칸 등)의 자체 그리기는 신호 앞이라 앞 항목에 섞인다. 우선순위를 바꾸므로 도는 차례가 조금 다르다.

const COLS := "t_s,ms,alive,died,spawned,boss,steps,bot,ph_other,ph_combat,ph_shot,ph_server,pr_other,pr_combat,pr_fx,flush," \
	+ "draw_combat,draw_fx,draw_ui,draw_world,draw_hero,render,rest,rcpu,rgpu,draws,objects,prims,nodes,fx_rec,impacts,kill_rec"
const PHASES := ["bot", "ph_other", "ph_combat", "ph_shot", "ph_server", "pr_other", "pr_combat", "pr_fx", "flush",
	"draw_combat", "draw_fx", "draw_ui", "draw_world", "draw_hero", "render", "rest"]
const CROWD := 12
const PRIO_FIRST := -1000
const PRIO_COMBAT := 500
const PRIO_LATE := 600
const SHOTS := ["projectile", "enemy_arrow", "damage_zone", "orbit_glyphs", "ground_patch", "summon_critter", "wave_rake"]

var rows := PackedStringArray()
var _tree: SceneTree
var _last := 0
var _bucket: Dictionary = {}
var _steps := 0
var _in := ""  # 지금 구간: "phys" | "proc" | "flush" | "render" | "rest"
var _open: Array = []  # 지금 그리는 항목 [이름, 칸] (비면 그리는 중 아님)
var _frame_draw: Dictionary = {}  # 이 프레임의 스크립트별 [us, 횟수]
var _by: Dictionary = {}  # 스크립트 → [몰릴 때 us, 횟수, 그 밖 us, 횟수]
var _crowd_frames := 0
var _calm_frames := 0
var _vp: RID


class Sentinel extends Node:
	var split  # 이 스크립트 (BenchSplit, class_name 없음)
	var index := 0

	func _process(_d: float) -> void:
		split.sentinel(index, false)

	func _physics_process(_d: float) -> void:
		split.sentinel(index, true)


func _init(tree: SceneTree) -> void:
	_tree = tree
	for i in 4:
		var s := Sentinel.new()
		s.split = self
		s.index = i
		s.process_mode = Node.PROCESS_MODE_ALWAYS
		s.process_priority = [PRIO_COMBAT - 1, PRIO_LATE - 1, 900, PRIO_FIRST][i]
		s.process_physics_priority = s.process_priority
		tree.root.add_child.call_deferred(s)
	tree.node_added.connect(_on_node_added)
	tree.physics_frame.connect(_on_physics_frame)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	_vp = tree.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	reset()


func reset() -> void:
	rows.clear()
	_by.clear()
	_frame_draw.clear()
	_bucket.clear()
	_crowd_frames = 0
	_calm_frames = 0
	_steps = 0
	_last = Time.get_ticks_usec()


## 앞 표시부터 지금까지를 한 칸에. 그리는 항목이 열려 있으면 그 시간은 그 항목 몫이고 항목을 닫는다.
func _mark(phase: String) -> void:
	var now := Time.get_ticks_usec()
	var us := now - _last
	if not _open.is_empty():
		phase = _open[1]
		var f: Array = _frame_draw.get_or_add(_open[0], [0, 0])
		f[0] += us
		f[1] += 1
		_open = []
	_bucket[phase] = int(_bucket.get(phase, 0)) + us
	_last = now


## 지금 구간에서 앞 표시 뒤에 남은 시간의 칸.
func _tail() -> String:
	match _in:
		"phys": return "ph_server"
		"proc", "flush": return "flush"
		"render": return "render"
	return "rest"


func sentinel(index: int, physics: bool) -> void:
	if physics:
		_mark(["ph_other", "ph_combat", "ph_shot", "bot"][index])
		if index == 2:
			_in = "phys"
	elif index < 3:
		_mark(["pr_other", "pr_combat", "pr_fx"][index])
		if index == 2:
			_in = "flush"


func _on_physics_frame() -> void:
	_mark(_tail())
	_in = "phys"
	_steps += 1


func _on_pre_draw() -> void:
	_mark(_tail())
	_in = "render"


func _on_post_draw() -> void:
	_mark("render")
	_in = "rest"


## BenchSeg가 process_frame마다 부른다: 지난 부름부터의 칸들을 한 줄로 (record가 아니면 버린다).
func cut(record: bool, t: float, ms: float, alive: int, died: int, spawned: int, boss: bool) -> void:
	_mark(_tail())
	_in = "proc"
	if record:
		var parts := PackedStringArray(["%.2f" % t, "%.2f" % ms, str(alive), str(died), str(spawned), str(int(boss)), str(_steps)])
		for p in PHASES:
			parts.append("%.2f" % (int(_bucket.get(p, 0)) / 1000.0))
		parts.append("%.2f" % (RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()))
		parts.append("%.2f" % RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		for m in [Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME, Performance.RENDER_TOTAL_OBJECTS_IN_FRAME,
				Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME, Performance.OBJECT_NODE_COUNT]:
			parts.append(str(int(Performance.get_monitor(m))))
		var fb := Feedback.instance
		parts.append(str(fb.fx.record_count() if fb and fb.fx else 0))
		parts.append(str(HitImpact.active_count()))
		parts.append(str(fb.kill_fx.record_count() if fb and fb.kill_fx else 0))
		rows.append(",".join(parts))
		var crowd := alive >= CROWD
		_crowd_frames += int(crowd)
		_calm_frames += int(not crowd)
		var at := 0 if crowd else 2
		for key in _frame_draw:
			var total: Array = _by.get_or_add(key, [0, 0, 0, 0])
			total[at] += _frame_draw[key][0]
			total[at + 1] += _frame_draw[key][1]
	_frame_draw.clear()
	_bucket.clear()
	_steps = 0
	_last = Time.get_ticks_usec()  # 줄을 만드는 시간은 어느 칸에도 넣지 않는다


func _on_node_added(n: Node) -> void:
	if n is Sentinel:
		return
	var script := n.get_script() as Script
	var path := script.resource_path if script else ""
	if path.begins_with("res://scripts/") and n.process_priority == 0 and n.process_physics_priority == 0:
		var shot := SHOTS.has(path.get_file().get_basename())
		if path.contains("/fx/") or shot:
			n.process_priority = PRIO_LATE
			n.process_physics_priority = PRIO_LATE
		elif path.contains("/combat/"):
			n.process_priority = PRIO_COMBAT
			n.process_physics_priority = PRIO_COMBAT
	if n is CanvasItem:
		var key := _key(n)
		_connect_first(n as CanvasItem, _on_draw.bind(key[0], key[1]))


static func _connect_first(item: CanvasItem, mine: Callable) -> void:
	var others := item.draw.get_connections()
	for c in others:
		item.draw.disconnect(c["callable"])
	item.draw.connect(mine)
	for c in others:
		item.draw.connect(c["callable"], c["flags"])


## [표에 쓸 이름, 칸]. 스크립트가 없는 노드는 가까운 부모 스크립트 이름을 빌린다.
static func _key(n: Node) -> Array:
	var at := n
	while at != null:
		var script := at.get_script() as Script
		if script and script.resource_path != "":
			var path := script.resource_path
			var name := path.get_file() if at == n else "%s>%s" % [path.get_file(), n.get_class()]
			if path.contains("/fx/") or path.contains("/skills/"):
				return [name, "draw_fx"]
			if path.contains("/combat/"):
				return [name, "draw_combat"]
			if path.contains("/ui/") or n is Control:
				return [name, "draw_ui"]
			if path.contains("/player/") or path.contains("/heroes/") or path.contains("/run/"):
				return [name, "draw_hero"]
			return [name, "draw_world"]
		at = at.get_parent()
	return [n.get_class(), "draw_ui" if n is Control else "draw_world"]


func _on_draw(key: String, phase: String) -> void:
	var first := _open.is_empty()
	_mark(_tail())  # 앞 항목이 있으면 그 몫, 없으면(묶음 첫 항목) 지금 구간 몫
	if first:
		_close_draw.call_deferred()  # 이미 걸린 다시 그리기 뒤에 돈다 = 묶음 끝
	_open = [key, phase]


func _close_draw() -> void:
	if not _open.is_empty():
		_mark(_tail())


## base = 판 기록 이름에서 .csv 뺀 것 (user://bench/NN_<전장>_<난이도>): base_split.csv · base_drawby.csv.
func write(base: String, head: String) -> void:
	var f := FileAccess.open(base + "_split.csv", FileAccess.WRITE)
	if f == null:
		return
	f.store_string("# %s\n# %s\n" % [head, COLS])
	f.store_string("\n".join(rows) + "\n")
	f.close()
	var d := FileAccess.open(base + "_drawby.csv", FileAccess.WRITE)
	if d == null:
		return
	d.store_string("# %s crowd_frames=%d calm_frames=%d\n# script,crowd_us,crowd_n,calm_us,calm_n\n" % [head, _crowd_frames, _calm_frames])
	for key in _by:
		d.store_string("%s,%d,%d,%d,%d\n" % [key, _by[key][0], _by[key][1], _by[key][2], _by[key][3]])
	d.close()
