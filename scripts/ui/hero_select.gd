class_name HeroSelect
extends Control
## 판 시작 전 영웅 고르기 (하데스 참고): 옻칠 판에 영웅 전신 일러스트 카드 2×2.
## 카드 위에서 눌렀다 같은 카드에서 떼면 선택. 아직 못 쓰는 영웅(playable = false)은 "준비 중".
## 순서대로 열기 (HeroUnlock): 잠긴 영웅은 먹 실루엣 + 여는 조건 한 줄, 새로 열린 영웅은 처음 한 번 실루엣에서 색이 차오른다.

signal picked(hero: HeroData)

var heroes: Array[HeroData] = []
## 잠긴 영웅 id → 카드 한 줄 ("순신으로 한산도를 깨면 열립니다"). 비면 다 열림.
var locks: Dictionary = {}
## 열림 연출 중인 영웅 id들 (비면 없음)과 진행 초. 연출 중에는 고르지 않는다.
var reveal_ids: PackedStringArray = PackedStringArray()
var _reveal_t: float = 0.0
const UNLOCK := preload("res://data/progression/hero_unlock_order.tres")
## 고를 수 없는 카드를 누르면 잠깐 띄우는 안내.
var notice: String = ""
var _notice_left: float = 0.0
var _press_index: int = -1
var _press_slot: int = -1
var _t: float = 0.0
const FEEL := preload("res://data/ui/hero_select_feel.tres")
## 고르는 연출 (카드 번호, 진행 초). 연출이 끝나면 숨기고 picked를 낸다. 창이 없는 시험에서는 바로 고른다.
var _pick_slot: int = -1
var _pick_time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func open(list: Array[HeroData], p_locks: Dictionary = {}, p_reveal: PackedStringArray = PackedStringArray()) -> void:
	heroes = list
	locks = p_locks
	reveal_ids = p_reveal
	_reveal_t = 0.0
	_press_index = -1
	_press_slot = -1
	_pick_slot = -1
	notice = ""
	sounds_played.clear()
	show()
	queue_redraw()


func is_open() -> bool:
	return visible


## 떠 있는 사이 사거나 환불됨: 잠긴 카드를 바로 다시 (StartFlow).
func set_locks(p_locks: Dictionary) -> void:
	if locks == p_locks:
		return  # 앱에 돌아올 때의 구매 조회도 알린다: 달라진 것이 없으면 떠 있는 안내를 지우지 않는다
	locks = p_locks
	notice = ""
	queue_redraw()


## 고를 수 있는 영웅 (준비 중도 잠김도 아님).
func usable(h: HeroData) -> bool:
	return h.playable and not locks.has(String(h.id))


## 열림 연출 진행 0~1 (연출이 없으면 -1).
func reveal_progress() -> float:
	return clampf(_reveal_t / maxf(UNLOCK.reveal_time, 0.001), 0.0, 1.0) if not reveal_ids.is_empty() else -1.0


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


## 카드 i의 영역 (2열, 아래쪽에 모아 오른엄지가 닿게).
func slot_rect(i: int) -> Rect2:
	var vp := _vp()
	var gap := 18.0
	var w := minf((vp.x - 48.0 - gap) * 0.5, 330.0)
	var h := w * 1.55
	var rows := ceili(heroes.size() / 2.0)
	var top := vp.y - 70.0 - rows * h - (rows - 1) * gap
	var x0 := (vp.x - (w * 2 + gap)) * 0.5
	return Rect2(x0 + (i % 2) * (w + gap), top + (i / 2) * (h + gap), w, h)


func slot_at(pos: Vector2) -> int:
	for i in heroes.size():
		if slot_rect(i).has_point(pos):
			return i
	return -1


## 터치 처리 (테스트에서 직접 부른다). 고르면 true.
func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if not visible or _pick_slot >= 0 or (not reveal_ids.is_empty() and reveal_progress() < 1.0):
		return false
	if pressed:
		_press_index = index
		_press_slot = slot_at(pos)
		if _press_slot >= 0:  # 카드를 누르면 그 영웅의 무기 소리 (준비 중·잠긴 영웅은 단추 소리)
			_sound(touch_sound_of(heroes[_press_slot]) if usable(heroes[_press_slot]) else FEEL.touch_sound)
		return false
	if index != _press_index:
		return false
	var slot := slot_at(pos)
	var was := _press_slot
	_press_index = -1
	_press_slot = -1
	if slot < 0 or slot != was:
		return false
	var h := heroes[slot]
	if not h.playable:
		notice = Loc.t("%s · 준비 중") % Loc.t(h.display_name)
		_notice_left = 1.6
		return false
	if locks.has(String(h.id)):
		notice = String(locks[String(h.id)])
		_notice_left = 1.6
		return false
	for k in FEEL.pick_sounds:  # 기운 터지는 소리 (징 + 큰 국악 소리)
		_sound(k)
	if FEEL.pick_time > 0.0 and DisplayServer.get_name() != "headless":
		_pick_slot = slot  # 연출 뒤에 hide + picked (_process)
		_pick_time = 0.0
		return true
	hide()
	picked.emit(h)
	return true


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		handle_touch(t.index, t.position, t.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		handle_touch(1000, m.position, m.pressed)  # 마우스 (터치 에뮬레이션과 겹쳐도 마지막 누름만 기억)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_notice_left = maxf(_notice_left - delta, 0.0)
		if not reveal_ids.is_empty():
			_reveal_t += delta
		if _pick_slot >= 0:
			_pick_time += delta
			if _pick_time >= FEEL.pick_time:
				var h := heroes[_pick_slot]
				_pick_slot = -1
				hide()
				picked.emit(h)
		queue_redraw()


## 고르는 연출 진행 0~1 (연출 중이 아니면 -1). 캡처·시험이 읽는다.
func pick_progress() -> float:
	return clampf(_pick_time / maxf(FEEL.pick_time, 0.001), 0.0, 1.0) if _pick_slot >= 0 else -1.0


func _draw() -> void:
	if not visible:
		return
	var vp := _vp()
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.04, 0.04, 0.97))
	var top := slot_rect(0).position.y
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, top - 78), "영웅을 고르세요", 64, UiStyle.GOLD, vp.x)
	UiStyle.gold_rule(self, Vector2(vp.x * 0.5, top - 52), vp.x * 0.3)
	for i in heroes.size():
		_draw_card(i)
	var rp := reveal_progress()
	if rp >= 0.0 and rp < 1.0:  # 새로 열린 영웅: 고르는 연출의 기운이 그 카드에서 한 번 터진다
		for i in heroes.size():
			if reveal_ids.has(String(heroes[i].id)):
				var rr := slot_rect(i)
				HeroSelectFx.draw_burst(self, rr.get_center(), rr.size.x * FEEL.burst_reach, heroes[i].select_aura, rp, FEEL.burst_count)
	var pp := pick_progress()
	if pp >= 0.0:
		var h := heroes[_pick_slot]
		var r := slot_rect(_pick_slot)
		HeroSelectFx.draw_burst(self, r.get_center(), r.size.x * FEEL.burst_reach, h.select_aura, clampf((pp - 0.15) / 0.6, 0.0, 1.0), FEEL.burst_count)
		var fa := HeroSelectFx.flash_alpha(pp, FEEL)
		if fa > 0.01:
			draw_rect(Rect2(Vector2.ZERO, vp), Color(1, 1, 1, fa))
		HeroSelectFx.draw_wipe(self, vp, clampf((pp - (1.0 - FEEL.wipe_part)) / FEEL.wipe_part, 0.0, 1.0))
	if _notice_left > 0.0:
		var a := clampf(_notice_left, 0.0, 1.0)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, vp.y - 30), notice, UiStyle.BODY_PX, Color(UiStyle.PAPER, a), vp.x)


func _draw_card(i: int) -> void:
	var h := heroes[i]
	var r := slot_rect(i)
	var pressed := _press_slot == i
	var open := usable(h)
	var lit := _lit(h)  # 0 = 먹 실루엣, 1 = 제 색 (열림 연출 중이면 그 사이)
	UiStyle.press_panel(self, r, pressed, UiStyle.GOLD if open else UiStyle.GOLD_DIM)
	draw_rect(Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 6)), h.body_color)
	var pp := pick_progress()
	var chosen := pp >= 0.0 and i == _pick_slot
	if open and lit >= 1.0:
		HeroSelectFx.draw_aura(self, r, h.select_aura, _t + float(i) * 1.7, 1.0, FEEL)
	if h.card_art:
		var inner := r.grow(-14.0)
		inner.size.y -= 74.0
		var art := h.select_art if (chosen and h.select_art and pp > 0.5) else h.card_art  # 고른 뒤 그림 (채워진 영웅만)
		var tex_size := art.get_size()
		var k := minf(inner.size.x / tex_size.x, inner.size.y / tex_size.y)
		var grow := HeroSelectFx.breath_scale(_t, float(i), FEEL) if open else 1.0
		if chosen:
			grow *= lerpf(1.0, FEEL.zoom, smoothstep(0.0, 0.55, pp))  # 앞으로 다가온다
		var draw_size := tex_size * k * grow
		var at := Vector2(inner.get_center().x - draw_size.x * 0.5, inner.end.y - draw_size.y + (3.0 * sin(_t * 1.6 + i) if open else 0.0))
		var dim := 1.0 - (FEEL.others_dim * smoothstep(0.0, 0.4, pp) if pp >= 0.0 and not chosen else 0.0)
		var tint := Color(dim, dim, dim) if h.playable else Color(0.35, 0.33, 0.33)
		if h.playable and lit < 1.0:  # 잠김: 같은 그림을 먹빛으로 (새 그림 없이 색만)
			var k0 := UNLOCK.silhouette
			tint = Color(dim, dim, dim).lerp(Color(k0, k0 * 0.95, k0 * 0.9), 1.0 - lit)
		draw_texture_rect(art, Rect2(at, draw_size), false, tint)
	if chosen:
		HeroSelectFx.draw_aura(self, r, h.select_aura, _t * 2.0, 1.0, FEEL)
	var tags := tag_lines(h, r.size.x - 24.0)
	var hinted := HeroUnlock.first_hint(h) != ""  # 마지막 줄 = 처음 안내 (금빛)
	var name_y := r.end.y - 49.0 - 26.0 * (tags.size() - 1)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.position.x, name_y), h.display_name, 46,
		UiStyle.GOLD if open else UiStyle.GOLD_DIM, r.size.x)
	for k in tags.size():
		var color := UiStyle.GOLD if hinted and k == tags.size() - 1 else Color(UiStyle.PAPER, 0.85)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, name_y + 30 + 26 * k), tags[k], UiStyle.NOTE_PX, color,
			r.size.x, Color(0, 0, 0, 0.6), 4)


## 카드 이름 아래 줄들: 소개 (잠겼으면 여는 조건) + 처음이면 순서 첫 영웅에게 안내 한 줄.
func tag_lines(h: HeroData, width: float) -> PackedStringArray:
	var tag := Loc.t(h.tagline).split("\n")[0] if h.playable else "준비 중"
	if locks.has(String(h.id)):
		tag = String(locks[String(h.id)])
	var lines := PackedStringArray(UpgradeCards.wrap_lines(UiStyle.BODY_FONT, tag, UiStyle.NOTE_PX, width, 2))  # 긴 조건 글(영어)은 두 줄
	var hint := HeroUnlock.first_hint(h)
	if hint != "":
		lines.append(hint)
	return lines


## 카드 밝기: 잠김 0, 열림 1, 열림 연출 중이면 차오름.
func _lit(h: HeroData) -> float:
	if locks.has(String(h.id)):
		return 0.0
	if reveal_ids.has(String(h.id)):
		return smoothstep(0.15, 1.0, reveal_progress())
	return 1.0


## 효과음 (Feedback이 없으면 조용히: 시험). 버스 SFX라 설정의 효과음 크기를 따른다.
## sounds_played = 이번 open() 뒤 낸 소리 이름 차례 (시험용, 열 때 비운다).
const SOUNDS_KEPT := 8
var sounds_played: Array[StringName] = []


func _sound(kind: StringName) -> void:
	if kind == &"":
		return
	sounds_played.append(kind)
	if sounds_played.size() > SOUNDS_KEPT:  # 화면을 연 채 오래 눌러도 끝없이 늘지 않게
		sounds_played.remove_at(0)
	if Feedback.instance:
		Feedback.instance.play(kind, 0.05)


## 카드를 누를 때 소리: 영웅 무기 소리 (기본 공격 BasicAttackData.melee_hit_sfx), 없거나 준비 중이면 FEEL.touch_sound.
static func touch_sound_of(h: HeroData) -> StringName:
	if h.playable and h.attack and h.attack.melee_hit_sfx != &"":
		return h.attack.melee_hit_sfx
	return FEEL.touch_sound
