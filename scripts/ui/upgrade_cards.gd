class_name UpgradeCards
extends Control
## 강화 고르기 카드 (화면 좌표): 가운데에 카드 셋 — 맨 위 종류 띠(우리말 한 낱말·종류 색), 그림, 기술 이름,
## 패 이름(붓글씨), 바뀌는 값 "지금 → 고른 뒤"(UpgradeReadout, 금색 숫자), 몇 단계인지. 큰 변형은 금 띠·금 테에 설명 한 줄.
## 카드를 눌렀다 떼면 고른다 (누른 카드와 뗀 카드가 같아야). 열린 직후 잠깐은 누름을 받지 않는다 (싸우다 잘못 누름 방지).
## 고르는 규칙·게임 멈춤은 SealChoice가 한다. 여기는 그리기와 누름만.

signal card_picked(index: int)

const DOT_R := 9.0
const MAJOR_W := 1.42  ## 큰 변형은 두 장을 나란히, 더 크게

## 카드 크기와 사이, 열린 뒤 누름을 받기까지(실제 초).
@export var card_size: Vector2 = Vector2(212, 452)
@export var gap: float = 16.0
@export var input_delay: float = 0.5
## 뒤 판을 가리는 어둠 (0~1).
@export var dim: float = 0.8
## 종류 띠 높이, 글자 크기 (화면 px, 720 폭 기준).
@export var band_height: float = 50.0
@export var band_px: int = 30
@export var skill_px: int = 28
@export var name_px: int = 46
@export var value_label_px: int = 22
@export var value_px: int = 32
@export var desc_px: int = 28
@export var level_px: int = 22
## 줄 사이 (화면 px): 아이콘 아래, 같은 묶음 줄 사이, 값 하나 끝, 이름과 값 묶음 사이, 좌우 여백, 아래 여백, 단계 글 위.
## 글씨는 줄이지 않는다 — 값 줄이 많으면 패가 길어진다 (모든 패가 같은 높이, max_height_ratio × 화면 높이까지).
@export var icon_gap: float = 14.0
@export var row_gap: float = 6.0
@export var value_gap: float = 14.0
@export var block_gap: float = 8.0
@export var side_pad: float = 10.0
@export var bottom_pad: float = 14.0
@export var level_gap: float = 18.0
@export var max_height_ratio: float = 0.8

var choices: Array[UpgradeDef] = []
var major: bool = false
var stacks: Dictionary = {}
## 이번에 고르면 오르는 단계 수 (물결 모드는 한 번에 여러 단계).
var gain: int = 1
## 이번 판 수치 (값 "지금 → 뒤" 계산). 없으면 패 설명 글.
var build: RunBuild
## 패 화면 위 짧은 한 줄 (예: 지난 판의 가르침). 닫으면 비운다.
var headline: String = ""
var _age: float = 0.0
var _height: float = 0.0
var _press_index := -1
var _press_card := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)
	hide()


func open(p_choices: Array[UpgradeDef], p_major: bool, p_stacks: Dictionary, p_gain: int = 1) -> void:
	gain = maxi(p_gain, 1)
	choices = p_choices
	major = p_major and not _has_forms()  # 변형 손은 평소 손과 같은 크기 (쓸어버리기 · 몰아치기 · 평소 패)
	stacks = p_stacks
	for u in choices:  # 짝이 맞는 패가 처음 후보에 뜨면 한 번 알린다 (FirstTimeTip)
		if pair_of(u):
			FirstTimeTip.notify(&"pair_candidate")
			break
	_age = 0.0
	_press_index = -1
	_press_card = -1
	_height = 0.0
	show()
	queue_redraw()


func close() -> void:
	choices = []
	headline = ""
	hide()


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func card_rect(i: int) -> Rect2:
	var vp := _vp()
	var n := maxi(choices.size(), 1)
	var gap := FormPairUiData.get_default().form_gap if _has_forms() else self.gap
	var w := minf(card_size.x * (MAJOR_W if major else 1.0), (vp.x - gap * (n - 1) - (32.0 if _has_forms() else 48.0)) / n)
	var x0 := (vp.x - w * n - gap * (n - 1)) * 0.5
	var h := card_height(w, vp)
	return Rect2(x0 + i * (w + gap), vp.y * 0.5 - h * 0.5, w, h)


## 패 높이: 기본 card_size.y, 글이 더 필요한 패가 있으면 셋 다 그만큼 (한 번 재고 기억).
func card_height(w: float, vp: Vector2) -> float:
	if _height <= 0.0:
		_height = 0.0
		for u in choices:
			_height = maxf(_height, ceilf(UpgradeCardLayout.needed_height(self, u, w)))
		_height = minf(_height, vp.y * max_height_ratio)
	return _height


func card_at(pos: Vector2) -> int:
	for i in choices.size():
		if card_rect(i).has_point(pos):
			return i
	return -1


func accepting() -> bool:
	return visible and not choices.is_empty() and _age >= input_delay


## 누름 처리 (테스트에서 직접 부른다). 카드 화면이 열려 있으면 모든 누름을 먹는다 (true).
func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if not visible or choices.is_empty():
		return false
	if pressed:
		if accepting() and _press_index == -1:
			_press_index = index
			_press_card = card_at(pos)
			queue_redraw()
		return true
	if index != _press_index:
		return true
	var c := _press_card
	_press_index = -1
	_press_card = -1
	if c >= 0 and card_at(pos) == c:
		card_picked.emit(c)
	queue_redraw()
	return true


func step(real_delta: float) -> void:
	_age += real_delta


func _process(delta: float) -> void:
	if not visible:
		return
	# 늘 실제 시간으로 (멈춤 중에도 delta에는 Engine.time_scale이 곱해진다: 반격·마무리 느린 시간 직후 열리면
	# 페이드가 0.05배로 기어 패 셋이 흐린 채 판 위에 오래 남고 누름도 늦게 받았다)
	step(delta / maxf(Engine.time_scale, 0.001))
	queue_redraw()


func _input(event: InputEvent) -> void:
	var used := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		used = handle_touch(t.index, t.position, t.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		used = handle_touch(1000, m.position, m.pressed)
	elif event is InputEventScreenDrag and visible and not choices.is_empty():
		used = true
	if used:
		get_viewport().set_input_as_handled()


## 긴 글을 폭에 맞게 줄을 나눈다 (띄어쓰기 기준, 최대 lines줄).
static func wrap_lines(font: Font, text: String, px: int, width: float, lines: int) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	text = Loc.t(text)  # 줄을 나누기 전에 옮긴다 (나눈 조각은 열쇠가 아니다)
	for word in text.split(" "):
		var next := word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			out.append(cur)
			cur = word
		else:
			cur = next
	if cur != "":
		out.append(cur)
	if UiProbe.on and out.size() > lines:
		UiProbe.cut(text)
	return out.slice(0, lines)


## 글을 빠뜨리지 않고 lines줄 안에 넣는다: 넘치면 글씨를 min_px까지 줄이고, 그래도 넘치면 줄을 더 쓴다 (패는 needed_height로 길어진다).
## 돌려줌: [줄들, 글씨 크기].
static func wrap_fit(font: Font, text: String, px: int, width: float, lines: int, min_px: int = 17) -> Array:
	for p in range(px, mini(min_px, px) - 1, -1):
		var got := wrap_lines(font, text, p, width, 99)
		if got.size() <= lines and not Array(got).any(func(l: String) -> bool: return font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x > width):
			return [got, p]
	return [wrap_lines(font, text, mini(min_px, px), width, 99), mini(min_px, px)]


func _draw() -> void:
	if not visible or choices.is_empty():
		return
	var vp := _vp()
	var k := clampf(_age / 0.25, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, dim * k))
	var head := head_text()
	var top := card_rect(0).position.y
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, top - 40), head, UiStyle.fit_px(UiStyle.TITLE_FONT, head, 46, vp.x - 32.0), Color(UiStyle.GOLD, k), vp.x,
		Color(0, 0, 0, 0.9 * k), 8)
	var track_y := maxf(top - 100.0, BranchShowData.get_default().track_px + 10.0)  # 갈래 칸 (12-14 가): 제목 위
	var room := headline == "" or track_y - 56.0 >= 34.0  # 패가 아주 길어 위가 좁으면: 머리 줄이 먼저 (독립 검토 12-14)
	var tracked := false  # 갈래 칸은 안 그린다 (패 v4, 갈래 없음 — 갈래 코드는 넣은 뒤 따로 지움)
	if headline != "":
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, track_y - 56.0 if tracked else top - 104),
			headline, 34, Color(UiStyle.PAPER, k), vp.x, Color(0, 0, 0, 0.9 * k), 6)
	var frames := InkBatch.new()  # 패 셋의 바탕·테두리는 한 번에
	for i in choices.size():
		var fr := _card_box(i, k)
		var t := tier_of(choices[i])
		var gold := t in [CardTier.Tier.MAJOR, CardTier.Tier.PAIR] or SkillRows.completes(build, choices[i], steps_of(choices[i]))  # 금빛 테 = 다 모으는 여섯째 장
		if gold:
			var edge := CardTier.tint(choices[i], UiStyle.GOLD)
			CardTier.draw_glow(self, fr, t, k, edge)
			UpgradeCardFrame.add(frames, fr.grow(5.0), Color(UiStyle.LACQUER, 0.97 * k), Color(edge, k))
		UpgradeCardFrame.add(frames, fr, Color(UiStyle.LACQUER, 0.97 * k), Color(CardTier.tint(choices[i], UiStyle.GOLD) if gold else UiStyle.PAPER.darkened(0.35), k))
	frames.flush(self)
	for i in choices.size():
		_draw_card(i, k)


## 화면 제목. 변형 고르기면 완성한 기술 이름과 함께.
func head_text() -> String:
	var sk := FormPairArt.skill_at(build, choices[0].form_of) if _has_forms() else null
	if sk:
		return Loc.t(FormPairUiData.get_default().head) % Loc.t(sk.display_name)
	return "큰 변형! 하나를 고르세요" if major else "강화를 하나 고르세요"


func _has_forms() -> bool:
	return not choices.is_empty() and FormPairArt.is_form(choices[0])


## 이번 영웅의 강화 패 더미 (갈래가 있는 곳). 없으면 null.
func _pool() -> UpgradePool:
	return build.hero.upgrade_pool if build and build.hero else null


## 이번에 고르면 실제로 오르는 단계 수.
func steps_of(u: UpgradeDef) -> int:
	return maxi(mini(gain, _top(u) - int(stacks.get(u.id, 0))), 1)


## 이 패의 이번 판 최대 단계 (잠긴 갈래면 한 단계 더, BranchLock.top). 큰 변형은 그대로.
func _top(u: UpgradeDef) -> int:
	return u.max_stacks if major else BranchLock.top(_pool(), u, stacks)


## 띠 낱말과 색.
func band_of(u: UpgradeDef) -> Array:
	var d := UpgradeReadout.data()
	if major:
		return [d.major_word, d.major_color]
	var kd := UpgradeReadout.kind(u)
	var br: BranchDef = null  # 갈래 글은 안 쓴다 (패 v4)
	if br:  # 갈래 패 (12-08 카드 개편 '가'): "갈래 · 종류 낱말", 글은 갈래 색 (띠 폭에 맞게 줄임은 fit_px)
		return [Loc.t(br.title) + " · " + Loc.t(d.word(kd)), br.color]
	return [d.word(kd), d.color(kd)]


## 패 등급 (CardTier): 큰 변형 · 짝 · 솜씨(기술 패) · 보통.
func tier_of(u: UpgradeDef) -> CardTier.Tier:
	return CardTier.of(u, major, pair_of(u))


## 패 i장이 지금 그려지는 자리 (열리는 중 떠오름, 누르면 커짐).
func _card_box(i: int, k: float) -> Rect2:
	var r := card_rect(i)
	r.position.y += (1.0 - k) * 60.0 * (1.0 + i * 0.3)
	return r.grow(4.0 if _press_card == i else 0.0)


func _draw_card(i: int, k: float) -> void:
	var u := choices[i]
	var r := card_rect(i)
	r.position.y += (1.0 - k) * 60.0 * (1.0 + i * 0.3)
	var ir := UpgradeCardLayout.icon_rect(self, r)
	var pic := icon_of(u)
	if FormPairArt.draw(self, build, u, ir, k):
		pass
	elif pic:
		draw_texture_rect(pic, ir, false, Color(1, 1, 1, k))
	else:  # 그림이 없는 강화: 먹 인장에 이름 첫 글자
		InkPaint.wash(self, ir.get_center(), ir.size.x * 0.42, Color(Ink.PAPER, k))
		UiStyle.text(self, UiStyle.TITLE_FONT, ir.get_center() + Vector2(-ir.size.x * 0.5, ir.size.x * 0.17), Loc.t(u.title).split(" · ")[-1].left(1),
			int(ir.size.x * 0.45), Color(u.color.darkened(0.3), k), ir.size.x, Color(0, 0, 0, 0.0), 0)
	for it in UpgradeCardLayout.rows(self, u, r):
		UiStyle.text(self, it["font"], it["pos"], it["text"], it["px"], Color(it["color"], k), it["width"], Color(0, 0, 0, 0.9 * k), 6)
	if UpgradeCardLayout.has_dots(u):
		_draw_dots(r, u, k)
	var pair := pair_of(u)
	if pair:
		_draw_pair(r, pair, k)


## 기술 패는 기술 단추와 같은 그림, 나머지는 제 그림.
func icon_of(u: UpgradeDef) -> Texture2D:
	var sk := SkillRows.skill_of(build, u)
	return sk.icon if sk and sk.icon else u.icon


## 점: 기술 패는 넓게 셋 + 많이 셋 (이 패가 켤 점만 숨 쉬듯), 나머지는 셋.
func _draw_dots(r: Rect2, u: UpgradeDef, k: float) -> void:
	var y := r.end.y - bottom_pad - DOT_R
	var sk := SkillRows.skill_of(build, u)
	if sk == null:
		_dots(Vector2(r.get_center().x, y), int(stacks.get(u.id, 0)), steps_of(u), _top(u), k)
		return
	var dot := minf(DOT_R, dot_fit(r.size.x, SkillRows.full()))  # 넷 + 넷도 패 폭 안에
	var half := dot * 3.0 * SkillRows.full() * 0.5 + dot * 0.9
	for row: StringName in [&"wide", &"many"]:
		_dots(Vector2(r.get_center().x + (-half if row == &"wide" else half), y), SkillRows.count(sk, row), steps_of(u) if u.row == row else 0, SkillRows.full(), k, dot)


## 두 줄 n + n개가 패 폭 w 안에 들어가는 점 반지름 (양옆 14px 비움).
static func dot_fit(w: float, n: int) -> float:
	return (w - 28.0) / (6.0 * n + 1.8)


func _dots(mid: Vector2, have: int, add: int, n: int, k: float, dot: float = DOT_R) -> void:
	for j in n:
		var at := mid + Vector2((j - (n - 1) * 0.5) * dot * 3.0, 0.0)
		if j < have:
			InkPaint.wash(self, at, dot * 1.2, Color(UiStyle.PAPER, k))
		elif j < have + add:
			InkPaint.wash(self, at, dot * 1.35, Color(UiStyle.GOLD, k * (0.65 + 0.35 * sin(_age * 5.0))))
		else:
			InkPaint.ring(self, at, dot, Color(UiStyle.PAPER, 0.5 * k))


## 고르면 짝이 맞는 순간에만: 이어진 두 기술의 그림과 한 줄 (패 바로 아래).
func _draw_pair(r: Rect2, pair: SynergyDef, k: float) -> void:
	var s := minf(r.size.x * 0.42, 92.0)
	var y := r.end.y + 16.0
	var mid := r.get_center().x
	var icons := pair_icons(pair)
	draw_line(Vector2(mid - s * 0.5, y + s * 0.5), Vector2(mid + s * 0.5, y + s * 0.5), Color(UiStyle.GOLD, k), 8.0)
	for j in icons.size():
		var box := Rect2(mid + (j - 1) * (s + 10.0) + 5.0, y, s, s)
		draw_rect(box.grow(4.0), Color(UiStyle.GOLD, k))
		draw_texture_rect(icons[j], box, false, Color(1, 1, 1, k))
	var fit := wrap_fit(UiStyle.BODY_FONT, pair.line if pair.line != "" else pair.title, desc_px, r.size.x + 8.0, 2)
	var base := y + s + 14.0
	for line: String in fit[0]:
		base += float(fit[1])
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x - 4.0, base), line, fit[1], Color(UiStyle.GOLD, k), r.size.x + 8.0, Color(0, 0, 0, 0.9 * k), 6)
		base += 5.0


## 짝을 이루는 두 기술의 그림 (짝의 두 패가 건드리는 기술).
func pair_icons(pair: SynergyDef) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for id in pair.needs:
		for u in _pool().upgrades:
			if u.id != id:
				continue
			var sk := build.target_of(u.mods[0].target) as SkillDef if not u.mods.is_empty() else null
			out.append(sk.icon if sk and sk.icon else u.icon)
	return out


## 한 줄이 width 안에 들어가는 글자 크기 (px_max에서 줄여 간다, 최소 14).
func fit_px(line: String, width: float, px_max: int) -> int:
	var px := px_max
	while px > 14 and UiStyle.BODY_FONT.get_string_size(Loc.t(line), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width - 8.0:
		px -= 1
	return px


## 이 패를 고르면 맞는 강화 패 짝 (없으면 null). 큰 변형 고르기에는 없다.
func pair_of(u: UpgradeDef) -> SynergyDef:
	if major or FormPairArt.is_pair(u) or build == null or build.hero == null or build.hero.upgrade_pool == null:  # 짝패는 제 패에 다 적혀 있다 (밑에 금 줄과 같은 글을 또 그리지 않는다)
		return null
	return build.hero.upgrade_pool.completes(u, stacks)


## 값 줄 "지금 → 뒤" (큰 변형·숫자로 못 읽는 패는 빈 목록 → 설명 글).
func values_of(u: UpgradeDef) -> Array[Dictionary]:
	if major:
		return []
	return UpgradeReadout.lines(u, build, steps_of(u))


## 고르기 전 미리 보기 줄 (UpgradeCardHints).
func hints_of(u: UpgradeDef) -> PackedStringArray:
	return UpgradeCardHints.lines(u, build, stacks, steps_of(u), major)


## 패 맨 아래 단계 글 (한 단계뿐인 패는 빈 글).
func level_text(u: UpgradeDef) -> String:
	if u.max_stacks <= 1:
		return ""
	var have := int(stacks.get(u.id, 0))
	var to := mini(have + gain, _top(u))
	return Loc.t("%d단계 → %d단계") % [have, to] if have > 0 else (Loc.t("새 강화") if to <= 1 else Loc.t("새 강화 → %d단계") % to)
