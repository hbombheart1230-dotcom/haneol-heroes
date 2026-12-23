class_name RushWorn
extends Control
## 대장 바로: 입은 패를 한눈에 (시험판 전용, 사용자 12-24 "패가 먹는 건지 모르겠다"): 길 이름 + 패 그림·이름·장 수.
## 싸움 시작 전에 한 번 (손으로 켠 판만, 누르면 시작) · 싸움 중 멈춤 화면의 시험 설정에서 다시 볼 수 있다.
## 그림은 패 카드의 그림(UpgradeDef.icon)을 그대로 쓴다.

## 마지막으로 입힌 것 (BossRush.dress가 채움): hero, way(길 이름), stacks(판의 패 장 수, 살아 있는 참조).
static var last: Dictionary = {}

const ROWS_PER_COL := 9
const ROW_H := 100.0

var _was_paused := false
var _age := 0.0


static func available() -> bool:
	return BossRush.on() and not last.is_empty()


static func remember(h: HeroData, way_title: String, stacks: Dictionary) -> void:
	last = {"hero": h, "way": way_title, "stacks": stacks}


static func reset() -> void:
	last = {}


## [{icon, title, count, color}] 갈래 패 먼저(갈래 차례), 다음 공용·큰 패. 이름은 "갈래 · 이름"에서 뒤쪽만.
static func entries(h: HeroData, stacks: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var order: Array[StringName] = []
	for br in (h.upgrade_pool.branches if h and h.upgrade_pool else []):
		if br:
			order.append(br.id)
	order.append(&"")
	for b: StringName in order:
		for pool: UpgradePool in [h.upgrade_pool, h.major_pool]:
			var cards: Array = pool.upgrades.duplicate() if pool else []
			for br in (pool.branches if pool else []):
				if br and br.reward:
					cards.append(br.reward)  # 갈래 변형은 더미 밖에 있다
			for u in cards:
				var n := int(stacks.get(u.id, 0)) if u else 0
				if n > 0 and u.branch == b and not out.any(func(e: Dictionary) -> bool: return e["id"] == u.id):
					out.append({"id": u.id, "icon": u.icon, "title": Loc.t(u.title).split(" · ")[-1], "count": n, "color": u.color,
						"major": pool == h.major_pool})
	return out


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


## 연다: 멈추고, 누르면 닫고 멈춤을 되돌린다. 입은 게 없으면 열지 않는다 (false).
func open() -> bool:
	if last.is_empty():
		return false
	_age = 0.0
	if is_inside_tree():
		_was_paused = get_tree().paused
		get_tree().paused = true
	show()
	queue_redraw()
	return true


func close() -> void:
	if not visible:
		return
	hide()
	if is_inside_tree():
		get_tree().paused = _was_paused
		get_tree().call_group(TouchController.GROUP, &"cancel_all")
	closed.emit()


signal closed


func is_open() -> bool:
	return visible


func handle_touch(pressed: bool) -> bool:
	if not visible:
		return false
	if not pressed and _age >= 0.4:
		close()
	return true


func _process(delta: float) -> void:
	if visible:
		_age += delta / maxf(Engine.time_scale, 0.001)
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		handle_touch((event as InputEventScreenTouch).pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		handle_touch((event as InputEventMouseButton).pressed)
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible or last.is_empty():
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var k := clampf(_age / 0.25, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.8 * k))
	var h: HeroData = last["hero"]
	var list := entries(h, last["stacks"])
	var total := 0
	for e in list:
		total += int(e["count"])
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, 120), "입은 패", 64, Color(UiStyle.GOLD, k), vp.x)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, 176), "길: %s   ·   %d종 %d장" % [last["way"], list.size(), total], 32, Color(UiStyle.PAPER, k), vp.x)
	var cols := 2 if list.size() > ROWS_PER_COL else 1
	var col_w := minf((vp.x - 40.0) / cols, 340.0)
	var left := (vp.x - col_w * cols) * 0.5
	for i in list.size():
		var e: Dictionary = list[i]
		var r := Rect2(left + (i / ROWS_PER_COL) * col_w, 230.0 + (i % ROWS_PER_COL) * ROW_H, col_w - 8.0, ROW_H - 8.0)
		InkPaint.wash_rect(self, r, Color(0.05, 0.05, 0.07, 0.85 * k))
		var ir := Rect2(r.position + Vector2(8, 8), Vector2.ONE * (r.size.y - 16.0))
		if e["icon"]:
			draw_texture_rect(e["icon"], ir, false, Color(1, 1, 1, k))
		else:
			draw_rect(ir, Color(e["color"], 0.5 * k))
		var nx := ir.end.x + 10.0
		var px := UiStyle.fit_px(UiStyle.BODY_FONT, e["title"], 26, r.end.x - nx - 70.0, 16)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(nx, r.position.y + r.size.y * 0.5 + 9.0), e["title"], px, Color(UiStyle.PAPER, k), -1.0, Color(0, 0, 0, 0.9 * k), 5)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.end.x - 64.0, r.position.y + r.size.y * 0.5 + 12.0), "%d장" % int(e["count"]), 30, Color(UiStyle.GOLD, k), 56.0, Color(0, 0, 0, 0.9 * k), 5)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, vp.y - 90), "누르면 닫는다", 30, Color(UiStyle.PAPER, 0.8 * k), vp.x)
