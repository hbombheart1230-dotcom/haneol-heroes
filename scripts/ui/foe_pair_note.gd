class_name FoePairNote
extends Control
## 협공 안내 한 줄 (FoePairLook, 메인 12-25): 위쪽 가운데의 짧은 옻칠 띠. 적 몸·이름표·연타 수와 겹치지 않는 화면 고정 자리.
## 글은 한지빛 (깨짐은 금빛) — 붉은 인주는 적 예고 전용. 외침은 종류마다 처음 몇 번만 (본 수는 GameSettings.tips_seen).

const SEEN := "pair_call_%d_%d"  # 종류 번호, 몇 번째
const OUTLINE := 5

var data: FoePairData
var _text := ""
var _col := Color.WHITE
var _left := 0.0
var _y := 0.158


## avoid = 비킬 자리들 (화면 좌표, 두 적의 머리와 이름표).
static func show_line(text: String, col: Color, d: FoePairData, avoid: Array[Rect2] = []) -> bool:
	var tip := FirstTimeTip.instance
	if tip == null or not is_instance_valid(tip) or tip.is_showing() or _hud_busy(tip.get_parent()) or BigBeatCueView.word_up():
		return false  # 다른 띠가 떠 있으면 겹치지 않게 이번엔 안 띄운다
	var hud := tip.get_parent()
	var n := hud.get_node_or_null("FoePairNote") as FoePairNote
	if n == null:
		n = FoePairNote.new()
		n.name = "FoePairNote"
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(n)
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.add_to_group(SealChoice.BATTLE_TEXT)
	n.data = d
	n._text = text
	n._col = col
	n._left = d.note_time
	n._y = pick_y(n.size, n._box_w(), d, avoid)
	n.queue_redraw()
	return true


## 순수: 비킬 것과 가장 덜 겹치는 자리 (같으면 앞의 것).
static func pick_y(view: Vector2, w: float, d: FoePairData, avoid: Array[Rect2]) -> float:
	var best := d.note_ys[0]
	var least := INF
	for y in d.note_ys:
		var box := _box(view, w, y, d.text_px)
		var over := 0.0
		for r in avoid:
			over += box.intersection(r).get_area()
		if over < least - 1.0:
			least = over
			best = y
	return best


static func _box(view: Vector2, w: float, y: float, px: int) -> Rect2:
	return Rect2((view.x - w) * 0.5, view.y * y - px * 0.85, w, px * 1.7)


func _box_w() -> float:
	return minf(UiStyle.TITLE_FONT.get_string_size(Loc.t(_text), HORIZONTAL_ALIGNMENT_LEFT, -1, data.text_px).x + data.text_px * 1.6, size.x)


static func _hud_busy(n: Node) -> bool:
	return n is Hud and (n as Hud).wave_banner_busy()


## 이 종류의 외침 글을 아직 더 보여 주나 (times번까지).
static func fresh(kind: int, times: int) -> bool:
	return GameSettings.tips_enabled and _count(kind, times) < times


static func count_up(kind: int, times: int) -> void:
	GameSettings.mark_tip_seen(StringName(SEEN % [kind, _count(kind, times)]))
	GameSettings.save_settings()


static func _count(kind: int, times: int) -> int:
	var n := 0
	while n < times and GameSettings.tips_seen.has(SEEN % [kind, n]):
		n += 1
	return n


func _process(delta: float) -> void:
	var hud := get_parent() as Hud
	if hud and hud.state and not hud.state.is_playing() and _left > 0.0:  # 결과 화면 위에 남지 않게
		_left = 0.0
		queue_redraw()
	if _left > 0.0 and not get_tree().paused:  # 패 고르기로 가려진 동안은 시간이 안 간다
		_left = maxf(_left - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	if _left <= 0.0 or data == null:
		return
	var a := clampf(_left / 0.25, 0.0, 1.0)
	var px := data.text_px
	var w := _box_w()
	var box := _box(size, w, _y, px)
	draw_rect(box, Color(UiStyle.LACQUER, 0.88 * a))
	draw_line(box.position, Vector2(box.end.x, box.position.y), Color(UiStyle.GOLD, a), 2.0)
	draw_line(Vector2(box.position.x, box.end.y), box.end, Color(UiStyle.GOLD, a), 2.0)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(box.position.x, box.position.y + px * 1.2), _text, px, Color(_col, a), w, Color(0, 0, 0, 0.9), OUTLINE)
