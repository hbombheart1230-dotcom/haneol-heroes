class_name HeroWarmAhead
extends Node
## 전장 목록이 떠 있는 동안 고른 영웅 몫을 미리 데운다 (끊김 37): 앱을 켠 뒤 그 영웅의 첫 판은 시작 1초 안에 0.4~0.8초를 섰다(폴드 36 기록).
## 전장·적 몫과 덜 끝난 것은 판 시작 예열(FxWarmup.run)이 틀마다 나눠 마저 한다: 여기서 한 것은 WarmMarks에 적혀 다시 하지 않는다.
##   · 한 틀에 세는 일은 STEP_MS 안, 그리기는 셰이더 하나·그림 몇 장·글자 몇 자씩.
##   · 손가락이 닿아 있거나 뗀 지 REST초 안이면, 목록이 가려져 있으면(영웅 고르기·전장 여는 중) 쉰다.
##   · 모두 숨은 작은 화면에 그린다 (FxWarmup.hide_in_view: 본 화면에 비치지 않는다). 영웅을 바꾸면 앞 영웅 표를 버린다.

const NODE := ^"HeroWarmAhead"
## 목록이 뜬 뒤 이만큼 있다가 시작한다 (뜨는 틀과 겹치지 않게).
const WAIT := 0.4
const REST := 0.35
const STEP_MS := 3.0
const TEXTURES := 3
const CHARS := 6

## 시험용: 화면 없는 실행에서도 돈다.
static var force := false

var main: Node
var hero: HeroData
var _tasks: Array[Callable] = []
var _found := {}
var _seen := {}
var _rows: Array = []
var _job := {}
var _down := {}
var _quiet := -WAIT  # 마지막 손짓 뒤 흐른 시간 - 쉬는 시간


## 목록을 열 때. 같은 영웅을 이미 데우는 중이면 그대로 둔다.
static func begin(m: Node, h: HeroData) -> void:
	if h == null or not FxWarmup.enabled or (DisplayServer.get_name() == "headless" and not force):
		return
	var now := m.get_node_or_null(NODE) as HeroWarmAhead
	if now != null:
		if now.hero == h:
			return
		stop(m)
	WarmMarks.open(h.id, FoldRewarm.key_of(m.get_viewport()))
	if WarmMarks.done:
		return
	var n := HeroWarmAhead.new()
	n.name = String(NODE)
	n.main = m
	n.hero = h
	m.add_child(n)


## 판이 시작된다 (FxWarmup.run 앞)·영웅이 바뀐다: 남은 일을 버린다 (한 것은 WarmMarks에 남는다).
static func stop(m: Node) -> void:
	var n := m.get_node_or_null(NODE) if m != null else null
	if n != null:
		m.remove_child(n)
		n.queue_free()


func _ready() -> void:
	get_tree().root.size_changed.connect(_on_size)
	process_mode = Node.PROCESS_MODE_ALWAYS  # 목록이 떠 있는 동안 나무는 멈춰 있다
	_found = FxWarmup.empty_found()
	_seen[hero.get_instance_id()] = true
	if hero.kit:  # 기술마다 한 일씩 (한꺼번에 따라가면 한 틀이 길다)
		for d: SkillDef in [hero.kit.tap, hero.kit.dash, hero.kit.charge, hero.kit.counter]:
			_tasks.append(func() -> void: FxWarmup.collect_into(d, _found, _seen))
	for p in hero.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and int(p["type"]) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
			var key := String(p["name"])
			_tasks.append(func() -> void: FxWarmup.collect_into(hero.get(key), _found, _seen))
	_tasks.append(_draw_art)
	var w := get_viewport().get_visible_rect().size.x
	for part: Callable in [RewardFx.warm_texts.bind(hero), TextWarm.hero_line_texts.bind(hero), DeathFx.warm_texts.bind(hero),
			TextWarm.skill_texts.bind(hero, Feedback.feel_data().impact_data())]:  # TextWarm.texts의 영웅 몫 (전장·늘 나오는 글은 판 시작에)
		_tasks.append(func() -> void: _rows += part.call())
	_tasks.append(func() -> void: _job = UpgradeCardWarm.begin(hero, w))


## 폴드를 접거나 폈다: 글자를 새 배율로 처음부터 (그림·셰이더 표는 그대로).
func _on_size() -> void:
	WarmMarks.drop_text()
	_restart.call_deferred()


func _restart() -> void:
	if is_inside_tree():
		var m := main
		var h := hero
		stop(m)
		begin(m, h)


func resting() -> bool:
	var list: StageSelect = main.stage_select if main and "stage_select" in main else null
	return not _down.is_empty() or _quiet < 0.0 or (list != null and not list.is_open()) or StageWait.on(main)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		var id: int = (e as InputEventScreenTouch).index if e is InputEventScreenTouch else 1000
		if e.is_pressed() and not e.is_canceled():
			_down[id] = true
		else:
			_down.erase(id)
		_quiet = -REST
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and not _down.is_empty()):
		_quiet = -REST


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_down.clear()  # 뗀 소식이 안 온다


func _process(delta: float) -> void:
	if _down.is_empty():
		_quiet = minf(_quiet + delta, 0.0)
	if resting():
		return
	var t0 := Time.get_ticks_usec()
	while (Time.get_ticks_usec() - t0) / 1000.0 < STEP_MS:
		if not _tasks.is_empty():
			(_tasks.pop_front() as Callable).call()
		elif not _job.is_empty():
			if not UpgradeCardWarm.step(_job, STEP_MS):
				_rows += UpgradeCardWarm.finish(_job)
				_job = {}
		elif get_child_count() == 0:  # 그림이 끝난 뒤 글자
			if _rows.is_empty():
				WarmMarks.done = true
				set_process(false)
				return
			var layer := _layer()
			layer.texts = _rows
			layer.words = _found["words"]
			_rows = []
			FxWarmup.hide_in_view(self, layer)
			return
		else:
			return


## 영웅의 기술 그림·셰이더와 패 그림.
func _draw_art() -> void:
	var layer := _layer()
	layer.textures = _found["textures"]
	layer.flow = _found["flow"]
	FxWarmup.hide_in_view(self, layer)
	PickFirstDraw.ahead(self, hero, resting)


func _layer() -> FxWarmupLayer:
	var layer := FxWarmupLayer.new()
	layer.hero_id = String(hero.id)
	layer.flow_per_frame = 1
	layer.materials_per_frame = 1
	layer.textures_per_frame = TEXTURES
	layer.chars_per_frame = CHARS
	layer.mark = true
	layer.rest = resting
	return layer


func _exit_tree() -> void:
	if not _job.is_empty():
		UpgradeCardWarm.finish(_job)  # 패 화면 틀을 지운다
		_job = {}
