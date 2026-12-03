class_name BenchFrames
extends RefCounted
## 끊김 측정용: 싸우는 모든 프레임의 길이와 그때 일(기술·죽음·생성·그리기 수)을 모아 판이 끝나면 한 번에 쓴다.
## (FrameLog는 50ms 넘는 프레임만 적어 p95·p99를 못 낸다.) BenchLoop가 SceneTree.process_frame에 잇는다.
## 한 줄 = 지난 process_frame부터 이번까지. 재는 동안에는 파일을 쓰지 않는다.

const COLS := "t_s,ms,wave,boss,alive,spawned,died,draws,skill,since_skill,hop,time_scale"

var rows := PackedStringArray()
var split: BenchSplit  # 시간 나눠 재기
var _tree: SceneTree
var _last_usec := 0
var _t := 0.0
var _spawned := 0
var _died := 0
var _skill := ""
var _since_skill := 999.0
var _caster: SkillCaster
var _zone: ZoneHop


func _init(tree: SceneTree) -> void:
	_tree = tree
	split = BenchSplit.new(tree)
	tree.process_frame.connect(_tick)
	tree.node_added.connect(_on_node_added)


func reset() -> void:
	rows.clear()
	split.reset()
	_last_usec = 0
	_t = 0.0
	_spawned = 0
	_died = 0
	_skill = ""
	_since_skill = 999.0
	_caster = null
	_zone = null


func _tick() -> void:
	var m := _tree.current_scene
	if m == null or not ("state" in m) or m.state == null or m.player == null or not is_instance_valid(m.player) \
			or not m.state.is_playing() or m.is_choosing() or m.waiting_pick or _tree.paused:
		_last_usec = 0
		_spawned = 0
		_died = 0
		split.cut(false, 0.0, 0.0, 0, 0, 0, false)
		return
	_bind(m)
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		var ms := (now - _last_usec) / 1000.0
		_t += ms / 1000.0
		_since_skill += ms / 1000.0
		var sp: EnemySpawner = m.spawner
		rows.append("%.2f,%.2f,%d,%d,%d,%d,%d,%d,%s,%.2f,%d,%.2f" % [_t, ms, sp.waves.index + 1 if sp.waves else 0,
			int(not _tree.get_nodes_in_group(Enemy.BOSS_GROUP).is_empty()), sp.alive_count(), _spawned, _died,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), _skill, minf(_since_skill, 999.0),
			int(_zone != null and _zone.state != ZoneHop.State.FIGHT), Engine.time_scale])
	var sp2: EnemySpawner = m.spawner
	split.cut(_last_usec > 0, _t, (now - _last_usec) / 1000.0, sp2.alive_count(), _died, _spawned,
		not _tree.get_nodes_in_group(Enemy.BOSS_GROUP).is_empty())
	_last_usec = now
	_spawned = 0
	_died = 0


func _bind(m: Node) -> void:
	if _caster == null or not is_instance_valid(_caster) or _caster.player != m.player:
		_caster = m.player.get_node_or_null("SkillCaster") as SkillCaster
		if _caster:
			_caster.skill_started.connect(_on_skill)
	if _zone == null or not is_instance_valid(_zone):
		for c in m.get_children():
			if c is ZoneHop:
				_zone = c


func _on_skill(slot: SkillCaster.Slot, def: SkillDef) -> void:
	_skill = "%s:%s" % [SkillCaster.Slot.keys()[slot], def.id if def else &"-"]
	_since_skill = 0.0


func _on_node_added(n: Node) -> void:
	if n is Enemy:
		_spawned += 1
		var e := n as Enemy
		if not e.killed.is_connected(_on_died):
			e.killed.connect(_on_died)


func _on_died(_e: Enemy) -> void:
	_died += 1


func write(path: String, head: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string("# %s refresh=%.0f window=%dx%d device=%s\n# %s\n" % [head, DisplayServer.screen_get_refresh_rate(),
		DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, OS.get_model_name().replace(" ", "_"), COLS])
	f.store_string("\n".join(rows) + "\n")
	f.close()
	split.write(path, head)
