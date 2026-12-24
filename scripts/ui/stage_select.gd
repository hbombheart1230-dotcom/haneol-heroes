class_name StageSelect
extends Control
## 전장 고르기 (영웅 고르기 다음, 판이 끝나면 다시 여기로): 위에 영웅 초상·이름, 아래 줄 "영웅 고르기",
## 가운데 그 영웅의 전장 패를 시간 순으로 (이김 · 출전 · 잠김 · 곧 열림), 아래 "원정" (자기 전장을 expedition_needs개 이기면 열림, 지금 1장).
## 원정: 다른 영웅의 전장 목록을 지금 영웅으로 (초상이나 "다음 영웅의 전장" 단추를 누르면 다음 영웅, "내 전장"으로 돌아옴).
## 한 손 세로: 누를 것(전장 패·원정)은 화면 아래쪽 2/3에. 상태는 CampaignProgress, 저장은 GameSettings.
## 깬 패에는 다음 단계 인장 단추 (StageCardSeal, 누르면 그 단계로 바로), 새로 열린 다음 전장 패는 금빛으로 숨 쉰다 —
## '다음 전장'과 '어려움 도전'이 오른쪽 칸에 나란히 (사용자 12-08 나안). 인장 뜻은 처음 한 번만 위 안내 줄에.

signal stage_picked(id: StringName)
signal change_hero

const CARD_H := 206.0
const GAP := 22.0
const HEAD := Vector2(96, 140)  # 초상 중심
const HEAD_R := 64.0
const CHANGE_W := 190.0
const CHANGE_PX := 30
## 원정 보기 "다음 영웅의 전장" 단추 (손가락 닿는 크기: 높이 88 이상, 글 약 32px).
const NEXT_W := 264.0
const NEXT_H := 88.0
const NEXT_PX := 38
## 안내 한 줄의 밑줄이 첫 전장 패 위로 뜨는 높이: 패의 금빛 숨 테두리 (밖으로 14px)에 글 아래쪽이 잘리지 않게 (메인 12-24).
const HINT_UP := 21.0
## 원정 단추 아래 한 줄 글자 크기.
const SUB_PX := 17

## 판을 뛸 영웅 (지금 영웅).
var hero: HeroData
## 목록을 보여 주는 영웅 (원정이면 다른 영웅).
var view_hero: HeroData
var expedition: bool = false
## 원정에서 돌아볼 다른 영웅들.
var others: Array[HeroData] = []
var progress: CampaignProgress
var notice: String = ""
var _notice_left: float = 0.0
var _press_index: int = -1
var _press_what: int = -99  # 칸 번호, -1 영웅 고르기/내 전장, -2 원정, -3 초상(원정 다음 영웅), -4 난이도, -10-i 칸 i 인장, -100-i 칸 i 기록 줄
## 칸마다 인장 단추의 단계 (없으면 null): 열 때·보는 영웅이 바뀔 때 다시 센다.
var _seals: Array[DifficultyData] = []
## 칸마다 자물쇠 인장 (이겼지만 전체판에서 열리는 다음 단계, 없으면 null).
var _shut: Array[DifficultyData] = []
## 이번에 띄울 처음 한 번 인장 안내 (없으면 null).
var _seal_hint: DifficultyData = null
var _t: float = 0.0
## 초상 원 (꼭짓점·UV): 한 번만 만든다 (매 프레임 다시 만들지 않게).
var _head_pts := PackedVector2Array()
var _head_uvs := PackedVector2Array()
var _growth: HeroGrowth
## 전체판 구매 (Main이 서비스를 넘겨 준다). 사야 열리는 칸·원정·난이도를 누르면 구매 창이 뜬다.
var purchase_service: PurchaseService
var purchase_panel: PurchasePanel
## 으뜸 다섯 두루마리 (기록 줄을 누르면 펼침).
var scroll: RecordScroll


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	purchase_panel = PurchasePanel.new()
	purchase_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(purchase_panel)
	purchase_panel.closed.connect(_refresh_seals)  # 샀으면 자물쇠 인장이 풀린다
	purchase_panel.bought_waiting.connect(_say)  # 조건이 남은 채 산 직후: 무엇을 이기면 열리는지
	scroll = RecordScroll.new()
	add_child(scroll)
	hide()


func open(h: HeroData, p: CampaignProgress, all_heroes: Array[HeroData] = []) -> void:
	hero = h
	view_hero = h
	progress = p
	expedition = false
	others = []
	for o in all_heroes:
		if o and o != h and o.playable and o.campaign:
			others.append(o)
	_press_index = -1
	_press_what = -99
	notice = ""
	_refresh_seals()
	_seal_hint = StageCardSeal.first_hint(_seals) if HeroUnlock.waiting_line(others) == "" else null  # 새 영웅 줄이 먼저: 못 본 안내를 본 것으로 적지 않는다
	show()
	queue_redraw()
	StageSelectSide.on_open(self)


func is_open() -> bool:
	return visible


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func slot_count() -> int:
	return view_hero.campaign.slots.size() if view_hero and view_hero.campaign else 0


func state_of(i: int) -> CampaignProgress.State:
	return progress.expedition_state(hero, view_hero, i) if expedition else progress.state(hero, i)


## 칸 i에서 뛸 단계와, 그 단계로 본 상태 (이김은 그 단계로 이긴 전장만, StageClearShown — 사용자 12-08).
func shown_level(i: int) -> int:
	return StageClearShown.level_of(hero, view_hero, progress, view_hero.campaign.slots[i].id)


func shown_state(i: int) -> CampaignProgress.State:
	if StageCardLowered.closed(self, i):
		return CampaignProgress.State.LOCKED  # 고른 난이도가 이 패에선 닫혀 있다 (보통으로 이겨야 열림): 잠긴 패로 보이고 누르면 시작 안 함
	return StageClearShown.state(state_of(i), hero, shown_level(i), view_hero.campaign.slots[i].id)


## 새로 열린 다음 전장 패가 빛난다 (처음 하는 사람에겐 첫 전장, 앞 전장을 이긴 뒤엔 그다음 전장).
func highlight(i: int) -> bool:
	return not expedition and state_of(i) == CampaignProgress.State.OPEN and not StageCardLowered.closed(self, i) \
		and (i == 0 or state_of(i - 1) == CampaignProgress.State.CLEARED)


## 칸 i 인장 단추의 단계 (깬 패에 다음 단계가 열려 있을 때만, 없으면 null).
func seal_of(i: int) -> DifficultyData:
	return _seals[i] if i >= 0 and i < _seals.size() else null


## 자물쇠 인장 (seal_of와 겹치지 않는다). 목록이 떠 있는 사이 산 것이 확인되면 (늦은 답·복원) 바로 다시 센다.
func shut_seal_of(i: int) -> DifficultyData:
	if not FullUnlock.enforcing() and _shut.any(func(e: DifficultyData) -> bool: return e != null): _refresh_seals()
	return _shut[i] if i >= 0 and i < _shut.size() else null


func _refresh_seals() -> void:
	_seals.clear()
	_shut.clear()
	if progress == null or hero == null:  # 열기 전 (난이도 단추만 누르는 시험)
		return
	for i in slot_count():
		var e: DifficultyData = null
		if shown_state(i) == CampaignProgress.State.CLEARED:  # 보이는 단계로 이긴 패에 그 위 단계 인장
			e = StageCardSeal.next_level(hero, view_hero, progress, view_hero.campaign.slots[i].id, shown_level(i))
		_seals.append(e)
		_shut.append(null if e else StageCardSeal.shut_level(self, i))
	if _seal_hint and not _seals.has(_seal_hint):  # 난이도를 바꾸면 처음 한 번 안내도 지금 인장에 맞춘다 (독립 검토)
		var left := _seals.filter(func(x: DifficultyData) -> bool: return x != null)
		_seal_hint = left[0] if not left.is_empty() else null


func card_rect(i: int) -> Rect2:
	var vp := _vp()
	var n := maxi(slot_count(), 1)
	var top := vp.y - 190.0 - (0.0 if expedition else StageSelectSide.lift()) - n * CARD_H - (n - 1) * GAP  # 곁 모드 단추 줄만큼 위로 (원정 보기엔 그 줄이 없다)
	return Rect2(24, top + i * (CARD_H + GAP), vp.x - 48, CARD_H)


## 아래 줄 왼쪽 "영웅 고르기" (처음 영웅 고르기 화면과 같은 이름) (원정 보기에서는 "내 전장"). 한 손 엄지 자리, 오른쪽 위 톱니와 겹치지 않게.
func change_rect() -> Rect2:
	var vp := _vp()
	return Rect2(24, vp.y - 150, CHANGE_W, 96)


func head_rect() -> Rect2:
	return Rect2(HEAD - Vector2(HEAD_R + 8, HEAD_R + 8), Vector2(HEAD_R * 2 + 16 + 260, HEAD_R * 2 + 16))


func expedition_rect() -> Rect2:
	var vp := _vp()
	var x := 24.0 + CHANGE_W + 16.0
	return Rect2(x, vp.y - 150, DifficultyPick.rect(vp).position.x - 16.0 - x, 96)


## 원정 보기에서 이름 아래, 다음 영웅의 전장으로 넘기는 단추 (초상을 눌러도 같다).
func next_rect() -> Rect2:
	return Rect2(184, 156, NEXT_W, NEXT_H)


func what_at(pos: Vector2) -> int:
	for i in slot_count():  # 인장이 패보다 먼저 (패 안에 있다)
		if (seal_of(i) or shut_seal_of(i)) and StageCardSeal.rect(card_rect(i)).has_point(pos):
			return -10 - i
	for i in slot_count():  # 기록 줄 (으뜸 다섯이 있을 때만 두루마리를 펼친다, 없으면 패 누름)
		if StageCardRecord.rect(card_rect(i)).has_point(pos) and StageCardRecord.has_board(view_hero.campaign.slots[i].id, shown_level(i)):
			return -100 - i
	for i in slot_count():
		if card_rect(i).has_point(pos):
			return i
	if change_rect().has_point(pos):
		return -1
	if DifficultyPick.rect(_vp()).has_point(pos):
		return -4
	if StageSelectRush.what_at(pos, _vp(), not expedition) != -99:
		return StageSelectRush.what_at(pos, _vp(), not expedition)  # 대장 바로 -5, 그 패의 길 -7 (시험판)
	if StageSelectSide.shown(self) and StageSelectSide.hit(_vp(), pos):
		return StageSelectSide.WHAT
	if expedition_rect().has_point(pos) and not expedition:
		return -2
	if expedition and (head_rect().has_point(pos) or next_rect().has_point(pos)):
		return -3
	return -99


## 터치 처리 (테스트에서 직접 부른다). 무언가 골랐으면 true.
func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if not visible:
		return false
	if purchase_panel and purchase_panel.visible:
		return purchase_panel.handle_touch(index, pos, pressed)
	if scroll and scroll.visible:
		return scroll.handle_touch(pressed)
	if pressed:
		_press_index = index
		_press_what = what_at(pos)
		return false
	if index != _press_index:
		return false
	var w := what_at(pos)
	var was := _press_what
	_press_index = -1
	_press_what = -99
	if w != was or w == -99:
		return false
	return press(w)


## 칸 w를 누름 (-1 영웅 고르기·내 전장, -2 원정, -3 원정 다음 영웅, -4 난이도, -10-i 칸 i 인장, -100-i 칸 i 기록 줄, 0.. 전장).
func press(w: int) -> bool:
	if w <= -100:  # 기록 줄: 그 전장·난이도의 으뜸 다섯 두루마리
		var id: StringName = view_hero.campaign.slots[-100 - w].id
		scroll.open(id, shown_level(-100 - w), progress.stage_of(id).title if progress.stage_of(id) else "")
		return true
	if w <= -10:  # 인장: 그 단계로 바꿔 저장하고 바로 그 전장에 (난이도 단추에도 보인다)
		var e := seal_of(-10 - w)
		if e == null and shut_seal_of(-10 - w):  # 구매 창은 띄우지 않는다 (12-24)
			_say(StageCardSeal.shut_note(shut_seal_of(-10 - w), progress.stage_of(view_hero.campaign.slots[-10 - w].id)))
			return false
		if e == null or shown_state(-10 - w) != CampaignProgress.State.CLEARED:  # 연 뒤 환불 등으로 잠겼으면 인장도 못 씀
			_refresh_seals()
			queue_redraw()
			return false
		GameSettings.difficulty_id = e.id
		GameSettings.save_settings()
		hide()
		stage_picked.emit(view_hero.campaign.slots[-10 - w].id)
		return true
	match w:
		-1:
			if expedition:
				set_expedition(false)
				return true
			hide()
			change_hero.emit()
			return true
		-2:
			if FullUnlock.expedition_locked() and not OpenAll.on():  # 조건 전이어도 사 둘 수 있게 (사용자 12-22)
				StageSelectBuy.expedition(self, progress, hero)
				return false
			if not progress.expedition_open(hero) or others.is_empty():
				_say(progress.expedition_reason(hero) if not progress.expedition_open(hero) else "다른 영웅이 없습니다")
				return false
			set_expedition(true)
			return true
		-4:
			var shut := DifficultyPick.next_locked(hero, view_hero, progress)
			var list := DifficultyList.get_default()
			var before := list.level_of(DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, view_hero, progress, list))
			var now := list.level_of(DifficultyPick.press(hero, view_hero, progress))  # 보이는 전장(내 전장·원정)의 열린 단계만
			if shut and FullUnlock.difficulty_locked(shut.level):
				StageSelectBuy.difficulty(self, shut, FullUnlock.would_open(shut, hero, view_hero, progress))
			elif shut and now <= before:  # 닫힌 단계 앞에서 돌아옴 (사용자 18.2 "난이도 안 눌러지네"): 왜 잠겼는지 아래 줄에
				_say("%s: %s" % [Loc.t(shut.title), Loc.t(shut.unlock_hint)])
			_refresh_seals()  # 이김 표시·인장은 고른 단계로 (12-08)
			Feedback.ui()
			return true
		-5:
			StageSelectRush.press()
			return true
		-7:
			StageSelectRush.press_path()
			return true
		StageSelectSide.WHAT:
			StageSelectSide.press(self)
			return true
		-3:
			view_hero = others[(others.find(view_hero) + 1) % others.size()]
			_refresh_seals()
			return true
	if w >= 0 and StageCardLowered.closed(self, w):
		_say(StageCardLowered.note(self, w))  # 조용히 보통으로 낮춰 시작하지 않는다
		return false
	match state_of(w):
		CampaignProgress.State.PAID:
			_ask_to_buy("이 전장은 전체판에서 열립니다")
			return false
		CampaignProgress.State.LOCKED:
			_say("앞 전장을 이기면 열립니다")
			return false
		CampaignProgress.State.COMING:
			_say("곧 열립니다")
			return false
	hide()
	stage_picked.emit(view_hero.campaign.slots[w].id)
	return true


func set_expedition(on: bool) -> void:
	expedition = on and not others.is_empty()
	view_hero = others[0] if expedition else hero
	_refresh_seals()
	Feedback.ui()


func _ask_to_buy(why: String, waiting: String = "", after: String = "") -> void:
	if purchase_panel == null:
		return
	purchase_panel.service = purchase_service
	purchase_panel.open(why, waiting, after)


func _say(text: String) -> void:
	notice = Loc.t(text)  # 화면 글 언어로 (그릴 때도 옮기지만 원문에서 옮겨 둔다, Codex 18.3)
	_notice_left = 1.6


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		handle_touch(t.index, t.position, t.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		handle_touch(1000, m.position, m.pressed)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_notice_left = maxf(_notice_left - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	if not visible or hero == null or progress == null:
		return
	var vp := _vp()
	DifficultyLook.backdrop(self, vp, DifficultyLook.of_level(DifficultyList.get_default().level_of(
		DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, view_hero, progress))))  # 난이도마다 바탕 (12-08)
	StageSelectHead.draw(self)
	if PurchaseLockTest.on():  # 시험판 출시판처럼 표시
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, 30), ReleaseLookMode.badge(), 18, Color(UiStyle.PAPER, 0.6), vp.x, Color(0, 0, 0, 0.6), 3)
	var top := card_rect(0).position.y
	var room := StageSelectRush.left_of(vp, top) if StageSelectRush.shown() and not expedition else vp.x  # 시험판 '대장 바로' 단추 옆까지만
	var head := Loc.t("원정 · %s의 전장") % Loc.t(view_hero.display_name) if expedition else "전장"
	var head_px := UiStyle.fit_px(UiStyle.TITLE_FONT, head, 60 if not expedition else 48, (minf(room, vp.x) - vp.x * 0.5) * 2.0 - 24.0, 30)  # 영어 제목이 옆 단추에 닿지 않게
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, top - 62), head, head_px, UiStyle.GOLD, vp.x)
	UiStyle.gold_rule(self, Vector2(vp.x * 0.5, top - 44), minf(vp.x * 0.3, room - vp.x * 0.5))
	var low := StageCardLowered.line(self)  # 고른 난이도가 닫힌 패는 낮춰 뛴다고 말해 준다 (12-23)
	var wait := HeroUnlock.waiting_line(others)  # 새로 열린 영웅을 아직 안 만났다 (12-24)
	var hint := Loc.t("%s, 다른 영웅의 전장에 나선다 · 단추나 초상을 누르면 다음 영웅") % Loc.t(hero.display_name) if expedition \
		else low if not low.is_empty() \
		else wait if wait != "" \
		else StageCardSeal.hint_line(_seal_hint, LookTier.of(hero.id)) if _seal_hint else "앞 전장을 이기면 다음 전장이 열린다" if _some_locked() else ""
	StageSelectRush.draw_hint(self, Vector2(0, top - HINT_UP), hint, room, vp.x, wait != "" and hint == wait)
	for i in slot_count():
		var glow := 0.5 + 0.5 * sin(_t * 3.2) if highlight(i) else -1.0
		StageCardDrawer.draw(self, card_rect(i), view_hero, hero, progress, i, shown_state(i), _press_what == i, glow, i == 0,
			seal_of(i) if seal_of(i) else shut_seal_of(i), _press_what == -10 - i, DifficultyLook.stamp_ink(DifficultyLook.of_level(shown_level(i))), shown_level(i),
			StageCardLowered.note(self, i) if StageCardLowered.closed(self, i) else "", shut_seal_of(i) != null)
	StageSelectExpedition.draw(self)
	StageSelectSide.draw(self, vp)
	DifficultyPick.draw(self, DifficultyPick.rect(vp), _press_what == -4, hero, view_hero, progress)
	StageSelectRush.draw(self, vp, _press_what, hero, not expedition)
	if _notice_left > 0.0:
		var a := clampf(_notice_left, 0.0, 1.0)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, vp.y - 24), notice, 24, Color(UiStyle.PAPER, a), vp.x)


func _some_locked() -> bool:
	return range(slot_count()).any(func(i: int) -> bool: return state_of(i) == CampaignProgress.State.LOCKED)


## 아래 줄 왼쪽 단추 글: 영웅 고르기 화면으로 (원정 보기에서는 내 전장으로).
func change_label() -> String:
	return "내 전장" if expedition else "영웅 고르기"


## 위 한 줄: "깬 전장 n · 영웅 성장 +x% · 기술 n단계 시작" (HeroGrowth, 깬 전장 목록에서).
func growth_line() -> String:
	if _growth == null:
		_growth = HeroGrowth.load_default()
	return _growth.line(HeroGrowth.points(GameSettings.hero_cleared, hero.id)) if hero else ""


## 지금 누르고 있는 곳 (StageSelect.press 번호, 없으면 -99): 나눈 그리기가 눌림 모양에 쓴다.
func press_what() -> int:
	return _press_what


## 잠긴 원정 단추 아래 한 줄 (왜 잠겼는지, 영웅 이름과 전장 이름).
func locked_line() -> String:
	return progress.expedition_reason(hero) if progress and not progress.expedition_open(hero) else "다른 영웅이 없습니다"
