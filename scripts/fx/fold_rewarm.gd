class_name FoldRewarm
extends Node
## 폴드를 접고 펼 때 글자 다시 데우기 (S20 아침 목록 1번, 12-28): 접고 펴면 화면 폭과 글자판 배율(oversampling)이 바뀐다.
## 글꼴은 배율마다 글자판을 따로 만들어, 판 시작에 데운 글자는 새 배율에선 쓸모가 없고 첫 글자마다 다시 그려진다 (싸움 가운데 멈칫).
## 그래서 화면 크기가 바뀌고 SETTLE초 가만하면(접는 동안 여러 번 바뀐다) 새 폭·배율로 같은 글을 숨은 화면에 다시 그린다.
##   · 싸우는 중이면 '가벼운 목록'(HUD·기술 이름·물결 제목, TextWarm light)만 — 목록을 세는 값(패 카드·우두머리 글 0.4~0.9초)이 싸움 중에 몰리지 않게.
##   · 멈춘 때(패 고르기·일시 정지·결과)에는 전체 목록 (TextWarmCache), 싸움 중에 가벼운 것만 했으면 처음 멈출 때 나머지를 채운다.
## 그림·글꼴 크기는 그대로, 부르는 때만 정한다. 판 시작(FxWarmup.run)이 달아 두고 영웅·전장을 알려 준다.

const SETTLE := 0.5

var hero: HeroData
var stage: StageTheme
var _key := ""
var _pending := false
var _dirty_full := false


## 지금 폭(px)과 글자판 배율: 둘 중 하나라도 바뀌면 다시 데운다.
static func key_of(vp: Viewport) -> String:
	return "%d|%.2f" % [int(vp.get_visible_rect().size.x), vp.get_oversampling()]


## 무엇을 할까: none(같음) · light(싸우는 중) · full(멈춘 때).
static func plan(last: String, now: String, paused: bool) -> StringName:
	if last == now:
		return &"none"
	return &"full" if paused else &"light"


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
	w._dirty_full = false


func _ready() -> void:
	var root := get_tree().root
	if not root.size_changed.is_connected(_on_size):
		root.size_changed.connect(_on_size)
	if _key == "":
		_key = key_of(get_viewport())


func _exit_tree() -> void:
	var root := get_tree().root if get_tree() else null
	if root and root.size_changed.is_connected(_on_size):
		root.size_changed.disconnect(_on_size)


func _on_size() -> void:
	if _pending:
		return
	_pending = true
	get_tree().create_timer(SETTLE, true, false, true).timeout.connect(_settle)  # 멈춘 동안·느린 시간에도 실제 시간으로


func _settle() -> void:
	_pending = false
	if not is_inside_tree():
		return
	var now := key_of(get_viewport())
	var mode := plan(_key, now, get_tree().paused)
	if mode == &"none":
		return
	_key = now
	_dirty_full = mode == &"light"
	_draw(mode == &"full")


func _process(_delta: float) -> void:
	if _dirty_full and get_tree().paused:
		_dirty_full = false
		_draw(true)


func _draw(full: bool) -> void:
	var w := get_viewport().get_visible_rect().size.x
	var layer := FxWarmupLayer.new()
	layer.texts = TextWarmCache.texts(hero, stage, w) if full else TextWarm.texts(hero, stage, w, true)
	FxWarmup.hide_in_view(self, layer)
