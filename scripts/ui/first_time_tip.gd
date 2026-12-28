class_name FirstTimeTip
extends Control
## 처음 한 번 뜨는 안내 띠 (TipData): 판 안에서 처음 그 일이 올 때 위쪽에 두 줄까지. 본 것은 GameSettings.tips_seen에 저장.
## 입력을 막지 않고 싸움도 안 멈춘다. 조작 안내(튜토리얼) 중, 패 고르기 화면 동안은 뜨지 않고 기다린다.
## 안내가 필요한 곳에서 FirstTimeTip.notify(&"이벤트")를 부르면 된다 (붙어 있지 않으면 아무 일도 없음 — 시험 안전).
## 글은 안내 띠와 같은 한지 글꼴, 색은 평소 글 색 (붉은 인주는 적 위험 전용).

static var instance: FirstTimeTip

@export var fade_time: float = 0.4
## 기본 글 크기 (예열이 장면 없이 읽는다: 내보낸 앱엔 스크립트 기본값 읽기가 없다).
const FONT_PX := 30
@export var font_px: int = FONT_PX
## 띠 세로 자리 (화면 높이 비율)와 높이 (px). 위 시계·처치 수, 짝 띠(0.2), 물결 띠(0.36)와 안 겹치고 아래 오른쪽 기술 단추도 안 가린다.
@export var y_ratio: float = 0.28
@export var band_height: float = 116.0
## 지금 안내를 막아야 하는지 (조작 안내 중 등). Main이 붙일 때 정한다.
var blocked: Callable = Callable()
## 다른 큰 글이 떠 있는 동안 줄 선 안내를 미룬다 (버리지 않음, 적장 사냥).
var wait := false
## 등장 그림·영웅 대사 그림이 이 자리를 덮고 있나 (BossBanner.scene_up, MainWiring이 붙인다): 줄 선 안내는 본 것으로 적지 않고 기다리고, 뜬 것은 숨었다 이어진다 (12-29).
var covered: Callable = Callable()
var list: TipList
var current: TipData
var _left := 0.0
var _yielding := false  # 필살 답 글·등장 그림에 비켜 주는 중
var _queue: Array[TipData] = []


## 판 시작 예열(TextWarm)이 미리 그릴 글자 [글꼴, 글, px, 테두리 px]: 모든 안내 글 (띠에 뜨는 크기·테두리, _draw와 같게).
static func warm_texts() -> Array:
	var tl := TipList.get_default()
	var all := PackedStringArray()
	if tl:
		for t: TipData in tl.tips:
			if t:
				all.append(t.text.replace("\n", " "))
	var px := FONT_PX
	return [[UiStyle.BODY_FONT, " ".join(all), px, 5]] if not all.is_empty() else []


static func attach(hud: Control, blocked_check: Callable = Callable()) -> FirstTimeTip:
	var t := FirstTimeTip.new()
	t.blocked = blocked_check
	hud.add_child(t)
	return t


static func notify(event: StringName) -> void:
	if instance and is_instance_valid(instance):
		instance.on_event(event)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 트리 안에서 앵커만 바꾸면 크기가 0으로 남는다
	add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김
	if list == null:
		list = TipList.get_default()
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


## 일이 일어났다: 이미 안 것으로 칠 안내를 거르고, 띄울 안내를 줄 세운다.
func on_event(event: StringName) -> void:
	if blocked.is_valid() and bool(blocked.call()):  # 조작 안내 중: 쌓지 않고 버린다 (본 것으로 안 쳐서 다음에 진짜 올 때 뜬다)
		return
	var changed := false
	for id in TipRules.cancelled_by(list, event, GameSettings.tips_seen):
		GameSettings.mark_tip_seen(StringName(id))
		changed = true
	var t := TipRules.pick(list, event, GameSettings.tips_seen, GameSettings.tips_enabled)
	if t and FoeHunt.on() and not FoeHunt.data().tips.has(String(t.id)):
		t = null  # 적장 사냥: 배우는 안내는 안 띄운다
	if t and not _queue.has(t) and t != current:
		_queue.append(t)
	if changed:
		GameSettings.save_settings()


## 뜬 것과 줄 선 것을 모두 걷는다 (판이 끝남, 적장 사냥에서 그 대장이 쓰러짐).
func drop() -> void:
	current = null
	_left = 0.0
	_queue.clear()
	queue_redraw()


func is_showing() -> bool:
	return current != null and _left > 0.0


## 판이 끝났나 (Hud에 붙은 때만).
func _run_over() -> bool:
	var h := get_parent() as Hud
	return h != null and h.state != null and not h.state.is_playing()


func _process(delta: float) -> void:
	if _run_over():  # 결과 판 제목 위에 띠가 멈춘 채 남지 않게 (쓰러질 무렵 뜬 안내, 12-24)
		if current or not _queue.is_empty():
			drop()
		return
	if get_tree().paused:
		return
	var hid := covered.is_valid() and bool(covered.call())
	if hid or BigBeatCueView.word_up():  # 필살 답 글과 겹치면 둘 다 안 읽힌다: 새로 안 띄우고, 뜬 것은 숨겼다가 이어서 (메인 12-24)
		if hid and not _yielding and current and _left > current.seconds * 0.5:
			_left = current.seconds  # 읽기도 전에 그림이 덮었다: 걷힌 뒤 처음부터
		_yielding = true
		queue_redraw()
		return
	_yielding = false
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
	elif not wait and not _queue.is_empty() and not SceneBeat.busy() and not (blocked.is_valid() and bool(blocked.call())):  # 원인 장면이 끝난 뒤 (SceneBeat)
		current = _queue.pop_front()
		if GameSettings.tips_seen.has(String(current.id)) or not GameSettings.tips_enabled:  # 줄 서 있는 사이 취소·끔
			current = null
			return
		_left = current.seconds
		GameSettings.mark_tip_seen(current.id)  # 띄운 순간 본 것으로 (도중에 나가도 다시 안 뜬다)
		GameSettings.save_settings()
	queue_redraw()


## 0~1 진하기 (끝 fade_time 동안 흐려진다).
func alpha() -> float:
	if _left <= 0.0 or current == null or _yielding:
		return 0.0
	return clampf(_left / maxf(fade_time, 0.001), 0.0, 1.0)


func _draw() -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var bv := BossClearView.band(self, y_ratio)  # 우두머리 싸움: 체력 막대 아래로·옅게 (몸·발을 안 가리게)
	var y := size.y * bv.x
	var top := y - band_height * 0.5
	draw_rect(Rect2(0, top, size.x, band_height), Color(UiStyle.LACQUER, 0.85 * a * bv.y))
	draw_line(Vector2(0, top), Vector2(size.x, top), Color(UiStyle.GOLD, a), 2.0)
	draw_line(Vector2(0, top + band_height), Vector2(size.x, top + band_height), Color(UiStyle.GOLD, a), 2.0)
	var lines := Loc.t(current.text).split("\n")
	for i in lines.size():
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, top + 46.0 + i * 40.0), lines[i], font_px, Color(UiStyle.PAPER, a), size.x,
			Color(0, 0, 0, 0.9 * a), 5)
