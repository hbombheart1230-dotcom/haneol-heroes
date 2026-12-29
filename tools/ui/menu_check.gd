extends RefCounted
## UiProbe.log(한 틀에 그려진 글·판)를 보고 화면 문제를 찾는다 (순수 계산). 돌려주는 것: {kind, text, detail, hard}.
## hard = 시험이 실패로 치는 것. 나머지(작은 단추)는 적기만 한다.
##   잘림: 받은 칸 폭보다 긴 글 (엔진이 뒤를 잘라 낸다) · 화면 밖 · 겹침: 글끼리 · 판 넘침: 글이 제 판 밖으로
##   · 덮임: 뒤에 그린 판이 글을 일부 가림 · 톱니: 오른쪽 위 설정 톱니와 닿음 · 한글: 영어 화면에 한글이 남음 · 작음: 48dp보다 작은 단추

## 48dp: 720 폭 화면(폰, 폴드 바깥)은 약 411dp라 84. 폴드 안쪽·태블릿은 화면 1단위가 더 커서 넉넉하다.
const TAP_MIN := 84.0
const SLACK := 2.0
## 언어를 고르는 글은 두 말을 함께 쓴다.
const BOTH := ["언어 · Language", "한국어", "확인 · OK", "한", "얼"]  # 끝 둘은 첫 화면 낙관
## 가장 작은 글: 덧글 12dp = 24px. 우리말 문장("…다"·"…요"로 끝나는 풀이·안내)은 본문 14dp = 28px (UiStyle 글자 단계, 12-29).
const NOTE_MIN := UiStyle.NOTE_PX
const BODY_MIN := UiStyle.BODY_PX
## 시험판에만 있는 글은 옮기지 않아도 된다.
const TEST_ONLY := ["출시판처럼"]
## 패의 설명: 1초에 읽히게 줄 수를 안 늘린다 (12-29). 변형·짝패의 긴 한 줄 몇 장은 그래서 이 크기까지 작다 (가장 긴 영어 줄, 메인이 그대로 두기로 함).
const TIGHT := {"upgrade_cards.gd": 20}


static func run(log: Array[Dictionary], vp: Vector2, gear: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var screen := Rect2(Vector2.ZERO, vp).grow(0.5)
	var texts := []
	for e in log:
		if e["kind"] == "cut":
			_add(out, "잘림", e["text"], "줄이 모자라 뒤가 버려짐")
	log = log.filter(func(e: Dictionary) -> bool: return e["kind"] != "cut")
	for i in log.size():
		if log[i]["kind"] == "text" and not _floating(log[i]) and not _hidden(log, i, out):
			texts.append(i)
	for i: int in texts:
		_one(log, i, screen, vp, gear, out)
	for a in texts.size():
		for b in range(a + 1, texts.size()):
			var x: Dictionary = log[texts[a]]
			var y: Dictionary = log[texts[b]]
			if x["owner"] == y["owner"] and (x["rect"] as Rect2).grow(-SLACK).intersects((y["rect"] as Rect2).grow(-SLACK)):
				_add(out, "겹침", x["text"], "'%s' (%s · %s)" % [y["text"], x["rect"], y["rect"]])
	for e in log:
		if e["kind"] != "button":
			continue
		var r: Rect2 = e["rect"]
		if not screen.encloses(r):
			_add(out, "화면 밖", "단추", str(r))
		if minf(r.size.x, r.size.y) < TAP_MIN * minf(1.0, 720.0 / vp.x * 1.17 if vp.x > 720.0 else 1.0):
			_add(out, "작음", _label(log, r), "%d×%d" % [r.size.x, r.size.y], false)
	return out


## 기준보다 작은 글 (화면 크기와 상관없이 px로 본다: 가장 좁은 폰이 가장 작다).
static func small(log: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in log:
		if e["kind"] != "text" or _floating(e) or TEST_ONLY.any(func(t: String) -> bool: return String(e["text"]).begins_with(t)):
			continue
		var who: Script = e["owner"].get_script() if e["owner"] else null
		var least: int = TIGHT.get(who.resource_path.get_file() if who else "", BODY_MIN if is_sentence(e["text"]) and not _note(e) else NOTE_MIN)
		if e["px"] < least:
			_add(out, "작은 글", e["text"], "%d < %d" % [e["px"], least])
	return out


## 문장이지만 덧글 크기(12dp)로 두는 두 자리만 (메인 12-29): 영웅 카드 안의 여는 조건 꼬리표 (같은 글이 화면 아래에는 본문 크기로 나온다),
## 구매 창의 시험용 글 (시험판에만).
static func _note(e: Dictionary) -> bool:
	if e["owner"] is PurchasePanel:
		return e["text"] == Loc.t(PurchasePanel.TEST_NOTE)
	var sel := e["owner"] as HeroSelect
	if sel == null or not sel.locks.values().has(e["text"]):
		return false
	return range(sel.heroes.size()).any(func(i: int) -> bool: return sel.slot_rect(i).encloses(e["rect"]))


static func is_sentence(s: String) -> bool:
	s = s.strip_edges().trim_suffix(".")
	return s.length() >= 6 and (s.ends_with("다") or s.ends_with("요"))


## 자리를 알 수 없는 글: 원점(기준선 y ≤ 0)에 그려 놓고 옮기는 글(튀어나오는 글)·적 머리 위 이름·예열 글자.
static func _floating(e: Dictionary) -> bool:
	return float(e["base"]) <= 0.5


## 뒤에 그린 판이 글을 덮었나: 다 덮으면 안 보이는 글이라 빼고(true), 일부만 덮으면 문제로 적는다.
static func _hidden(log: Array[Dictionary], i: int, out: Array[Dictionary]) -> bool:
	var t: Rect2 = (log[i]["rect"] as Rect2).grow(-SLACK)
	for j in range(i + 1, log.size()):
		if log[j]["kind"] == "text" or log[j]["owner"] != log[i]["owner"]:
			continue
		var b: Rect2 = log[j]["rect"]
		if b.encloses(t):
			return true
		if b.intersects(t):
			_add(out, "덮임", log[i]["text"], "글 %s · 판 %s" % [log[i]["rect"], b])
			return false
	return false


static func _one(log: Array[Dictionary], i: int, screen: Rect2, vp: Vector2, gear: bool, out: Array[Dictionary]) -> void:
	var e: Dictionary = log[i]
	var r: Rect2 = e["rect"]
	if e["clip"]:
		_add(out, "잘림", e["text"], "글 %d > 칸 %d (글씨 %d)" % [r.size.x, e["width"], e["px"]])
	elif not screen.encloses(r):
		_add(out, "화면 밖", e["text"], str(r))
	var home := Rect2()
	for j in i:
		var b: Dictionary = log[j]
		if b["kind"] != "text" and b["owner"] == e["owner"] and (b["rect"] as Rect2).has_point(r.get_center()) \
				and (home.size == Vector2.ZERO or (b["rect"] as Rect2).get_area() < home.get_area()):
			home = b["rect"]
	if home.size != Vector2.ZERO and not home.grow(0.5).encloses(r):
		_add(out, "판 넘침", e["text"], "글 %s · 판 %s" % [r, home])
	if gear:
		var c := SettingsButton.center_in(vp)
		if Rect2(c - Vector2.ONE * 36.0, Vector2.ONE * 72.0).intersects(r):
			_add(out, "톱니", e["text"], str(r))
	if Loc.english and not BOTH.has(e["text"]) and has_hangul(e["text"]) and not e["owner"] is TestSettingsScreen \
			and not TEST_ONLY.any(func(t: String) -> bool: return String(e["text"]).begins_with(t)):
		_add(out, "한글", e["text"], "")


static func has_hangul(s: String) -> bool:
	for k in s.length():
		var u := s.unicode_at(k)
		if u >= 0xAC00 and u <= 0xD7A3:
			return true
	return false


static func _label(log: Array[Dictionary], r: Rect2) -> String:
	for e in log:
		if e["kind"] == "text" and r.has_point((e["rect"] as Rect2).get_center()):
			return e["text"]
	return "?"


static func _add(out: Array[Dictionary], kind: String, text: String, detail: String, hard: bool = true) -> void:
	out.append({"kind": kind, "text": text, "detail": detail, "hard": hard})


## 붙어 있는 톱니가 있나 (메뉴 화면마다 다름).
static func has_gear(sv: Node) -> bool:
	return sv.get_children().any(func(c: Node) -> bool: return c is SettingsButton)


## 한 틀을 새로 그리게 하고 sv 안에서 적힌 것만 돌려준다. (UiProbe는 온 앱의 글을 적는다: 앞 스위트가 뿌리에 남긴 대장 싸움 글이
## 뿌리 창 1280 너비로 재여 720 화면 밖이라고 걸렸다, 12-25)
static func capture(sv: Node) -> Array[Dictionary]:
	var tree := sv.get_tree()
	await tree.process_frame
	UiProbe.start()
	redraw(sv)
	await tree.process_frame
	await tree.process_frame
	var log := UiProbe.stop().filter(func(e: Dictionary) -> bool:
		return e["owner"] == null or (is_instance_valid(e["owner"]) and sv.is_ancestor_of(e["owner"])))
	return _once(log)


## 틀마다 다시 그린 같은 글은 하나로.
static func _once(log: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for e in log:  # 같은 이가 같은 글을 같은 자리에 두 번 (틀마다 다시 그림) → 하나만
		var key := "%d|%s|%s|%s" % [e["owner"].get_instance_id() if e["owner"] else 0, e["kind"], e.get("text", ""), e["rect"]]
		if not seen.has(key):
			seen[key] = true
			out.append(e)
	return out


static func redraw(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		redraw(c)
