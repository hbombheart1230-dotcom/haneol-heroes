class_name StageShelf
extends RefCounted
## 진짜 전장 자료를 하나만 쥐는 선반 (메모리 다이어트 12-24). 목록(Main.stages)은 가벼운 StageCard이고, 판에 쓸 때 full로 바꾼다.
## 읽는 동안 화면이 서지 않게: 앱을 켤 때(boot)와 전장 목록을 열 때 뒤에서 미리 읽고(request), 고른 전장이 아직이면
## 목록을 띄운 채 기다렸다가(arrive) 판으로 넘어간다. 같은 전장을 다시 하면 쥔 것을 그대로 쓴다.

## 앱을 켤 때 boot가 미리 읽은 전장을 넘겨주는 자리 (트리 루트의 메타).
const BOOT_META := &"hh_boot_stage"

static var _held: StageTheme
static var _asked := {}  # 뒤에서 읽는 중인 경로


## 카드면 그 진짜 전장 (없으면 그 자리에서 읽는다), 이미 진짜면 그대로. 뒤 읽기가 실패했으면 그 자리에서 한 번 더 읽고,
## 그래도 못 읽으면 null (StartFlow가 전장 목록으로 돌린다).
static func full(st: StageTheme) -> StageTheme:
	if not (st is StageCard):
		return st
	var path := (st as StageCard).full_path
	if _held and _held.resource_path == path:
		return _held
	var got: StageTheme = null
	if _asked.has(path):
		_asked.erase(path)
		got = ResourceLoader.load_threaded_get(path) as StageTheme
	if got == null:
		got = load(path) as StageTheme
	if got:
		_held = got
	return got


## 판 장면이 막 떴을 때 깔아 둘 전장: 곧 판이면 그 전장, 고르기 화면이 먼저면 쥐고 있던 것 (화면 뒤라 안 보이니 새로 읽지 않는다).
static func first(m: Node, want: StageTheme, menus_first: bool) -> StageTheme:
	var root := m.get_tree().root
	if root.has_meta(BOOT_META):
		var pre := root.get_meta(BOOT_META) as StageTheme
		root.remove_meta(BOOT_META)
		if pre:
			_held = pre
	if menus_first and _held and DisplayServer.get_name() != "headless":
		return _held
	return full(want)


## 뒤에서 읽기 시작 (쥔 것·읽는 중인 것은 그냥 둔다). 시험(headless)은 하지 않는다: 쓸 때 바로 읽는다.
static func request(st: StageTheme) -> void:
	if not (st is StageCard) or DisplayServer.get_name() == "headless":
		return
	var path := (st as StageCard).full_path
	if _asked.has(path) or (_held and _held.resource_path == path):
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_asked[path] = true


## 고른 전장이 다 읽힐 때까지 틀을 넘기며 기다린다 (읽는 것이 없으면 바로 돌아오고, 있으면 적어도 두 틀: 기다림 화면이 그려진다). 미리 읽다가 안 쓰게 된 것도 받아서 놓는다.
static func arrive(tree: SceneTree, st: StageTheme) -> void:
	request(st)
	if busy():  # 두 틀: 첫 신호는 이번 틀을 그리기 전에 온다. 그려 두면 판을 여는 동안 (한 틀이 길다) 그 글이 화면에 남는다
		await tree.process_frame
		await tree.process_frame
	while _asked.keys().any(func(p: String) -> bool: return ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		await tree.process_frame
	full(st)
	for p: String in _asked.keys():
		ResourceLoader.load_threaded_get(p)
	_asked.clear()


static func busy() -> bool:
	return not _asked.is_empty()


## 그 전장의 노래 (카드면 노래 자료만 읽는다).
static func song_of(st: StageTheme) -> StageSong:
	if st is StageCard:
		var c := st as StageCard
		return load(c.song_path) as StageSong if c.song_path != "" else null
	return st.song if st else null
