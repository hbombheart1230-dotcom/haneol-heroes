class_name FoldRewarm
extends Node
## 폴드를 접고 펼 때 글자 다시 데우기 (S20 아침 목록 1번, 12-28): 접고 펴면 화면 폭과 글자판 배율(oversampling)이 바뀐다.
## 글꼴은 배율마다 글자판을 따로 만들어, 판 시작에 데운 글자는 새 배율에선 쓸모가 없고 첫 글자마다 다시 그려진다 (싸움 가운데 멈칫).
## 그래서 화면 크기가 바뀌고 SETTLE초 가만하면(접는 동안 여러 번 바뀐다) 새 폭·배율로 같은 글을 숨은 화면에 다시 그린다.
##   · 한 틀 STEP_MS 안: 가벼운 목록(HUD·기술 이름·물결 제목, ~30ms, 한 번)을 먼저 그리고, 느린 몫(패 카드 글 폭 ~0.5초·우두머리 글 ~0.4초)은
##     일 하나씩 쪼개 틀마다 STEP_MS만큼만 센다 (UpgradeCardWarm.begin/step, 우두머리는 한 명씩). 다 세면 한 번에 그린다.
##   · TextWarmCache(user:// 묶음)는 쓰지 않는다: 묶음은 빌드에 구워진 것이 아니라 영웅·전장·폭·언어마다 처음 센 뒤 적는 파일이라 새 폭이면 어차피 없다.
##     (접은 뒤 같은 폭이 다시 오면 판 시작 때 적힌 묶음이 쓰인다.)
## 그림·글꼴 크기는 그대로, 부르는 때만 정한다. 판 시작(FxWarmup.run)이 달아 두고 영웅·전장을 알려 준다.

const SETTLE := 0.5
## 느린 몫을 세는 한 틀의 몫 (ms).
const STEP_MS := 3.0

var hero: HeroData
var stage: StageTheme
var _key := ""
var _pending := false
var _rows: Array = []  # 센 느린 몫
var _card_job: Dictionary = {}
var _boss_todo: Array = []
var _view_w := 0.0


## 지금 폭(px)과 글자판 배율: 둘 중 하나라도 바뀌면 다시 데운다.
static func key_of(vp: Viewport) -> String:
	return "%d|%.2f" % [int(vp.get_visible_rect().size.x), vp.get_oversampling()]


## 다시 데울까: 폭·배율이 달라졌을 때만.
static func plan(last: String, now: String) -> bool:
	return last != now


## 판 시작 때 달고 (이미 있으면 영웅·전장만 새로).
static func watch(parent: Node, h: HeroData, st: StageTheme) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var w := parent.get_node_or_null("FoldRewarm") as FoldRewarm
	if w == null:
		w = FoldRewarm.new()
		w.name = "FoldRewarm"
		w.process_mode = Node.PROCESS_MODE_ALWAYS  # 멈춘 동안에도 돈다
		parent.add_child(w)
	w.hero = h
	w.stage = st
	w._key = key_of(w.get_viewport())
	w._cancel()


func _ready() -> void:
	set_process(false)
	var root := get_tree().root
	if not root.size_changed.is_connected(_on_size):
		root.size_changed.connect(_on_size)
	if _key == "":
		_key = key_of(get_viewport())


func _exit_tree() -> void:
	_cancel()
	var root := get_tree().root if get_tree() else null
	if root and root.size_changed.is_connected(_on_size):
		root.size_changed.disconnect(_on_size)


func _on_size() -> void:
	WarmMarks.drop_text()  # 목록에서 데운 글자도 새 배율에선 쓸모가 없다: 아래 다시 데우기가 건너뛰지 않게
	if _pending:
		return
	_pending = true
	get_tree().create_timer(SETTLE, true, false, true).timeout.connect(_settle)  # 멈춘 동안·느린 시간에도 실제 시간으로


func _settle() -> void:
	_pending = false
	if not is_inside_tree():
		return
	var now := key_of(get_viewport())
	if not plan(_key, now):
		return
	_key = now
	_cancel()  # 세던 것이 있으면 새 폭으로 처음부터
	_view_w = get_viewport().get_visible_rect().size.x
	var light := FxWarmupLayer.new()
	light.texts = TextWarm.texts(hero, stage, _view_w, true)
	FxWarmup.hide_in_view(self, light)
	if hero != null:
		_card_job = UpgradeCardWarm.begin(hero, _view_w)
	for b: EnemyData in TextWarm.bosses(stage):
		_boss_todo.append(b)
	set_process(true)


func _ready_state() -> bool:
	return _card_job.is_empty() and _boss_todo.is_empty()


## 틀마다 STEP_MS만큼: 패 카드 글 → 우두머리 한 명씩 (한 명이 예산을 넘으면 그 한 명은 끝낸다). 다 세면 한 번에 그린다.
func _process(_delta: float) -> void:
	if _ready_state():
		_draw_rows()
		return
	var t0 := Time.get_ticks_usec()
	if not _card_job.is_empty():
		if not UpgradeCardWarm.step(_card_job, STEP_MS):
			_rows += UpgradeCardWarm.finish(_card_job)
			_card_job = {}
		return
	while not _boss_todo.is_empty():
		var one: Array[EnemyData] = [_boss_todo.pop_front()]
		_rows += BossBanner.warm_texts(one, _view_w) + BossMoveName.warm_texts(one) + BossTextWarm.texts(one)
		if (Time.get_ticks_usec() - t0) / 1000.0 >= STEP_MS:
			break
	if _boss_todo.is_empty():
		_draw_rows()


func _draw_rows() -> void:
	set_process(false)
	if _rows.is_empty():
		return
	var layer := FxWarmupLayer.new()
	layer.texts = _rows
	_rows = []
	FxWarmup.hide_in_view(self, layer)


## 세던 것을 버린다 (새 크기가 또 왔을 때·판이 바뀔 때).
func _cancel() -> void:
	if not _card_job.is_empty():
		UpgradeCardWarm.finish(_card_job)  # 패 화면 틀을 지운다
	_card_job = {}
	_boss_todo = []
	_rows = []
	set_process(false)
