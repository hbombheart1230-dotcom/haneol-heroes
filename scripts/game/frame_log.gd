class_name FrameLog
extends Node
## 폰 프레임 기록기: 싸우는 동안 50ms 넘는 프레임마다 그때의 물결·적 수·생성/죽음 수·그리기 호출·효과 수를 모아
## 판이 끝나거나 앱이 뒤로 가거나 장면이 바뀔 때 user://framelog/run_<날짜시각>.csv로 쓴다 (최근 40개·폴더 10MB, LogPrune). 개인정보는 없다.
## 디버그 빌드에서만 켜진다 (출시 빌드·headless 시험은 꺼짐, force로 강제).
## 폰에서 꺼내기: adb exec-out run-as com.haneol.heroes ls files/framelog  →  ... cat files/framelog/<파일>
## 한 프레임 = 지난 _process 끝에서 이번 _process 끝까지의 실제 시간. 그 사이의 생성·죽음·노드 수를 센다
## (draws는 그 사이에 그린 프레임의 값).

const DIR := "user://framelog"

## 시험·도구용: 디버그 빌드·화면 조건과 상관없이 켠다.
static var force := false
static var dir := DIR

var book := FrameLogBook.new()
var path := ""
var result := "중간"
var _main: Node
var _last_usec: int = 0
var _last_physics: int = 0
var _spawned: int = 0
var _died: int = 0
var _added: int = 0
var _removed: int = 0
var _extra: FrameLogExtra  # 뒤쪽 칸 (스크립트·그리기·동작 첫 사용 따위)
var _last_ms := 0.0
var _dirty := false
var _ended := false  # 판이 끝났다: 끝난 프레임까지 적은 다음 쓴다


static func enabled() -> bool:
	return force or (OS.is_debug_build() and DisplayServer.get_name() != "headless")


## MainWiring이 판 상태(GameState)를 만든 뒤 부른다. 꺼져 있으면 아무것도 붙이지 않는다.
static func attach(m: Node) -> FrameLog:
	if not enabled():
		return null
	var f := FrameLog.new()
	f.name = "FrameLog"
	f._main = m
	m.add_child(f)
	return f


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000  # 그 프레임의 다른 일이 끝난 뒤에 잰다
	FrameLogTally.reset()  # 앞 판의 진동·소리 세기를 지운다 (앱을 안 껐다 켠 다음 판)
	_extra = FrameLogExtra.new(_main)
	_extra.start()
	get_tree().node_added.connect(_on_node_added)
	get_tree().node_removed.connect(_on_node_removed)
	_main.state.ended.connect(_on_ended)
	if _main.settings:  # 설정을 열면 지금 판까지 파일에 담아 둔다 ("기록 보내기")
		_main.settings.opened.connect(write)


func _process(_delta: float) -> void:
	_extra.tick()
	var now := Time.get_ticks_usec()
	var physics := Engine.get_physics_frames()
	if _last_usec > 0:  # 판이 끝난 그 프레임(마무리 연출·기록 저장)도 한 번은 적는다
		_last_ms = (now - _last_usec) / 1000.0
		var fb := Feedback.instance
		book.add(_last_ms, _info.bind(physics - _last_physics), fb.kill_fx.record_count() if fb and fb.kill_fx else 0)
		book.note_state(0.0 if get_tree().paused else _delta, hero_state(_main.player))
		_dirty = true
	# 판 밖 시간은 다음 프레임 길이에 넣지 않는다
	_last_usec = now if not _main.waiting_pick and _main.state.is_playing() else 0
	if _ended:
		_ended = false
		write()
	_last_physics = physics
	_extra.reset()
	_spawned = 0
	_died = 0
	_added = 0
	_removed = 0


## 영웅이 지금: 제 평타로 느림 · 적이 느리게 함 · 묶이거나 끌림 (맞은 기록 HitRecord.state_of와 같은 잣대, 읽기만).
static func hero_state(p: Player) -> int:
	if p == null:
		return 0
	var f := 0
	if p._swing_left > 0.0 and p._swing_mult < 0.95:
		f |= FrameLogBook.HeroState.SWING if p.slow_own else FrameLogBook.HeroState.SLOWED
	if p.cc_guard and (p.cc_guard.rooted() or p.cc_guard.pulling() or p.cc_guard.pushing()):
		f |= FrameLogBook.HeroState.BOUND
	return f


## slow 줄의 ms 뒤 칸 (FrameLogBook.SLOW_COLUMNS 차례).
func _info(physics_steps: int) -> Array:
	var sp: EnemySpawner = _main.spawner
	var fb := Feedback.instance
	return [
		sp.waves.index + 1 if sp and sp.waves else 0,
		int(not get_tree().get_nodes_in_group(Enemy.BOSS_GROUP).is_empty()),
		sp.alive_count() if sp else 0,
		_spawned, _died,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		fb.fx.record_count() if fb and fb.fx else 0,
		HitImpact.active_count(),
		fb.kill_fx.record_count() if fb and fb.kill_fx else 0,
		_added, _removed, physics_steps,
		"%.2f" % Engine.time_scale,
		int(_main.is_choosing()),
		int(get_tree().paused),
	] + _extra.values(_last_ms)


func header() -> PackedStringArray:
	var hero: HeroData = _main.player.hero if _main.player else null
	var rc: RunConfig = _main.run_config
	var view := DisplayServer.window_get_size()
	return PackedStringArray([
		"hero=%s stage=%s difficulty=%d result=%s" % [hero.id if hero else &"-",
			rc.stage.id if rc and rc.stage else &"-", rc.difficulty_level if rc else -1, result] + RunKind.text(_main),
		BuildStamp.text(),
		"device=%s os=%s refresh=%.0f window=%dx%d slow_ms=%.0f" % [OS.get_model_name(), OS.get_name(),
			DisplayServer.screen_get_refresh_rate(), view.x, view.y, book.slow_ms],
		"framecap=%s events=%s" % ["on" if FrameCap.is_on() else "off", ", ".join(FrameCap.events) if not FrameCap.events.is_empty() else "-"],  # 상한 걸림·풀림과 그때 화면 (접었다 폈을 때 확인, 12-22)
		"pace=%s" % FramePacer.summary,  # 화면 박자에 맞췄는지, 늦은 그림 수 (40)
	])


## 지금까지를 파일로 (같은 판은 같은 파일에 덮어쓴다).
func write() -> void:
	if not _dirty or book.is_empty():
		return
	if path == "":
		DirAccess.make_dir_recursive_absolute(dir)
		path = "%s/run_%s_%d.csv" % [dir, Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_msec()]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(book.text(header()))
	f.close()
	_dirty = false
	print("[HH framelog] %s · 느린 프레임 %d" % [ProjectSettings.globalize_path(path), book.slow_count])
	prune()


## 오래된 파일부터 지워 KEEP개만 남기되 크기 상한도 (LogPrune).
static func prune() -> void:
	LogPrune.prune(dir)  # 최근 40개·폴더 10MB 안 (12-25: 열 판 한도가 사용자의 판을 지웠다)


func _on_ended(r: GameState.Result) -> void:
	result = "이김" if r == GameState.Result.VICTORY else "짐"
	_dirty = true
	_ended = true  # 이번 프레임 _process에서 쓴다 (그 전에 장면이 빠지면 EXIT_TREE가 쓴다)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:  # 앱이 뒤로: 꺼질 수 있으니 지금 쓰고, 쉰 시간은 프레임으로 세지 않는다
			write()
			_last_usec = 0
		NOTIFICATION_APPLICATION_RESUMED:
			_last_usec = 0
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			write()


func _on_node_added(n: Node) -> void:
	_added += 1
	if n is Enemy:
		_spawned += 1
		var e := n as Enemy
		if not e.killed.is_connected(_on_enemy_died):
			e.killed.connect(_on_enemy_died)


func _on_node_removed(_n: Node) -> void:
	_removed += 1


func _on_enemy_died(_e: Enemy) -> void:
	_died += 1
