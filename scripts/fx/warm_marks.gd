class_name WarmMarks
extends RefCounted
## 이미 데운 것의 표 (끊김 37): 전장 목록에서 미리 데운 영웅 몫(HeroWarmAhead)을 판 시작 예열(FxWarmupLayer·PickFirstDraw)이 또 하지 않게.
## 자원을 쥐지 않고 번호만 적는다 (영웅을 바꾸면 clear — 그림 메모리를 붙들지 않는다). 그림이 놓였다 다시 읽히면 번호가 달라 다시 데운다.
## 글자는 글꼴·크기·테두리마다. 화면 폭·글자판 배율(FoldRewarm.key_of)이 달라지면 글자 표만 버린다.

static var hero: StringName = &""
## 이 영웅 몫을 다 데웠다 (목록을 다시 열 때 또 세지 않게).
static var done := false
static var _res := {}
static var _glyphs := {}
static var _view := ""


## 이 영웅·이 화면의 표로. 영웅이 다르면 모두, 화면만 다르면 글자만 버린다.
static func open(hero_id: StringName, view: String) -> void:
	if hero != hero_id:
		clear()
		hero = hero_id
	if _view != view:
		drop_text()
		_view = view


## 화면 크기가 바뀌었다: 글자판이 새로 만들어지니 글자 표를 버린다 (접었다 도로 펴도).
static func drop_text() -> void:
	_glyphs.clear()
	done = false


static func clear() -> void:
	hero = &""
	_view = ""
	done = false
	_res.clear()
	_glyphs.clear()


## 그림·셰이더 (kind: 같은 셰이더의 다른 갈래, 패 묶음 따위).
static func add(o: Object, kind: String = "") -> void:
	if o != null:
		_res[[o.get_instance_id(), kind]] = true


static func has(o: Object, kind: String = "") -> bool:
	return o != null and _res.has([o.get_instance_id(), kind])


static func add_text(font: Font, s: String, px: int, outline: int) -> void:
	var set_of: Dictionary = _glyphs.get_or_add([font.get_instance_id(), px, outline], {})
	for ch in s:
		set_of[ch] = true


## 글 목록에서 처음 나오는 글자만 남긴다 (목록 안에서 거듭 나오는 것, 이미 데운 것은 뺀다: 글꼴은 같은 글자를 다시 만들지 않는다).
## 화면 말로 먼저 옮긴다 (UiStyle.text가 옮긴 글을 그리므로, 쪼갠 뒤에는 못 옮긴다).
static func fresh(rows: Array) -> Array:
	var seen := {}
	var out: Array = []
	for r: Array in rows:
		var key := [(r[0] as Font).get_instance_id(), int(r[2]), int(r[3])]
		var mine: Dictionary = seen.get_or_add(key, {})
		var old: Dictionary = _glyphs.get(key, {})
		var keep := ""
		for ch in Loc.t(String(r[1])):
			if ch == " " or ch == "\n" or mine.has(ch) or old.has(ch):
				continue
			mine[ch] = true
			keep += ch
		if keep != "":
			out.append([r[0], keep, r[2], r[3]])
	return out


## 적은 수 (시험·측정): (그림·셰이더, 글자).
static func count() -> Vector2i:
	var n := 0
	for k in _glyphs:
		n += (_glyphs[k] as Dictionary).size()
	return Vector2i(_res.size(), n)
