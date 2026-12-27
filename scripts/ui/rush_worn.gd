class_name RushWorn
extends Control
## 대장 바로: 입은 패를 한눈에 (시험판 전용, 사용자 12-24 "패가 먹는 건지 모르겠다"): 길 이름 + 패 그림·이름·장 수.
## 싸움 시작 전에 한 번 (손으로 켠 판만, 누르면 시작) · 싸움 중 멈춤 화면의 시험 설정에서 다시 볼 수 있다.
## 그림은 고르는 화면과 같다: 변형·짝패는 FormPairArt, 나머지는 패의 그림(UpgradeDef.icon).

## 마지막으로 입힌 것 (BossRush.dress가 채움): hero, way(길 이름), stacks(판의 패 장 수, 살아 있는 참조).
static var last: Dictionary = {}

const ROWS_PER_COL := 9
const ROW_H := 100.0

var _was_paused := false
var _age := 0.0
## 싸움 시작 전에 연 것 (누르면 싸움을 시작한다) / 멈춤 화면에서 연 것 (누르면 닫힌다).
var start_mode := false


static func available() -> bool:
	return BossRush.on() and not last.is_empty()


static func remember(h: HeroData, way_title: String, stacks: Dictionary) -> void:
	last = {"hero": h, "way": way_title, "stacks": stacks}


static func reset() -> void:
	last = {}


## 갈래마다 묶어 [머리 줄(header), 큰 패, 일반 패]… 차례 (갈래 차례, 마지막이 공용). 줄 = {id, def(패), icon, skill(기술 이름, 작게), title, count, color, major}. 짝패의 skill은 두 기술 이름.
## 머리 줄은 {header: 갈래 이름, count: 0}. 이름은 "기술 · 이름"을 나눠 앞이 기술 이름.
static func entries(h: HeroData, stacks: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var order: Array[StringName] = []
	for br in (h.upgrade_pool.branches if h and h.upgrade_pool else []):
		if br:
			order.append(br.id)
	order.append(&"")
	for b: StringName in order:
		var rows: Array[Dictionary] = []
		for major: bool in [true, false]:  # 큰 패가 맨 위
			var pool: UpgradePool = h.major_pool if major else h.upgrade_pool
			var cards: Array = pool.upgrades.duplicate() if pool else []
			for br in (pool.branches if pool else []):
				if br and br.reward:
					cards.append(br.reward)  # 갈래 변형은 더미 밖에 있다
			for u in cards:
				var n := int(stacks.get(u.id, 0)) if u else 0
				if n > 0 and u.branch == b and not rows.any(func(e: Dictionary) -> bool: return e["id"] == u.id):
					var parts := Loc.t(u.title).split(" · ")
					rows.append({"id": u.id, "def": u, "icon": u.icon, "skill": parts[0] if parts.size() > 1 else _both(h, u), "title": parts[-1], "count": n,
						"color": u.color, "major": major})
		if rows.is_empty():
			continue
		var br := _branch(h, b)
		out.append({"header": Loc.t(br.title) if br else Loc.t("공용"), "count": 0, "color": br.color if br else Color(UiStyle.PAPER)})
		out.append_array(rows)
	return out


## 짝패의 두 기술 이름 (다른 패는 빈 글).
static func _both(h: HeroData, u: UpgradeDef) -> String:
	if not FormPairArt.is_pair(u):
		return ""
	var b := look(h)
	return " + ".join(u.pair.map(func(slot: StringName) -> String:
		var s := FormPairArt.skill_at(b, slot)
		return Loc.t(s.display_name) if s else ""))


## 그림을 그릴 때 읽기만 하는 판 (기술 그림과 영웅 색).
static func look(h: HeroData) -> RunBuild:
	var b := RunBuild.new()
	b.own = false
	b.hero = h
	return b


static func _branch(h: HeroData, id: StringName) -> BranchDef:
	for br in (h.upgrade_pool.branches if h and h.upgrade_pool else []):
		if br and br.id == id:
			return br
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)
	hide()


## 연다: 멈추고, 누르면 닫고 멈춤을 되돌린다. 입은 게 없으면 열지 않는다 (false).
func open(p_start: bool = false) -> bool:
	start_mode = p_start
	if last.is_empty():
		return false
	_age = 0.0
	if is_inside_tree() and not visible:  # 이미 열려 있을 때 다시 부르면 멈춤 값을 덮어쓰지 않게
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
		Feedback.ui()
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
	var b := look(h)
	var total := 0
	var kinds := 0
	for e in list:
		total += int(e["count"])
		kinds += 1 if not e.has("header") else 0
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, 120), "입은 패", 64, Color(UiStyle.GOLD, k), vp.x)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, 176), Loc.t("길: %s   ·   %d종 %d장") % [Loc.t(str(last["way"])), kinds, total], 32, Color(UiStyle.PAPER, k), vp.x)
	var cols := 2 if list.size() > ROWS_PER_COL else 1
	var col_w := minf((vp.x - 40.0) / cols, 340.0)
	var left := (vp.x - col_w * cols) * 0.5
	var per := ceili(float(list.size()) / cols)
	for i in list.size():
		var e: Dictionary = list[i]
		var r := Rect2(left + (i / per) * col_w, 250.0 + (i % per) * ROW_H, col_w - 8.0, ROW_H - 8.0)
		if e.has("header"):  # 갈래 머리 줄: 갈래 색 먹 띠 + 이름
			InkPaint.wash_rect(self, Rect2(r.position + Vector2(0, 22), Vector2(r.size.x, r.size.y - 44)), Color(Color(e["color"]).darkened(0.6), 0.85 * k))
			UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 11.0), "― %s ―" % e["header"], 30, Color(UiStyle.PAPER, k), r.size.x, Color(0, 0, 0, 0.9 * k), 5)
			continue
		var ir := Rect2(r.position + Vector2(8, 8), Vector2.ONE * (r.size.y - 16.0))
		var u: UpgradeDef = e["def"]
		var td := CardTierData.get_default()  # 변형·짝패 줄은 고르는 화면처럼 바탕째 제 색 (12-27)
		var tier := CardTier.of(u, false, null) if FormPairArt.special(u) else CardTier.Tier.COMMON
		var ink := td.body_color(tier)
		var halo := td.halo_of(tier)
		InkPaint.wash_rect(self, r, Color(td.fill_of(tier), 0.96 * k) if td.filled(tier) else Color(0.05, 0.05, 0.07, 0.85 * k))
		if FormPairArt.draw(self, b, u, ir, k):
			pass
		elif e["icon"] and bool(e["major"]):  # 완성한 큰 패: 별 표시까지 온전한 제 그림 그대로
			draw_texture_rect(e["icon"], ir, false, Color(1, 1, 1, k))
		elif e["icon"]:
			FormPairArt.plain(self, e["icon"], ir, k, td.plain_edge, true)
		else:
			draw_rect(ir, Color(e["color"], 0.5 * k))
		var nx := ir.end.x + 10.0
		var px := UiStyle.fit_px(UiStyle.BODY_FONT, e["title"], 26, r.end.x - nx - 70.0, 16)
		var mid := r.position.y + r.size.y * 0.5
		if String(e["skill"]) != "":  # 기술 이름은 작게 위에
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(nx, mid - 8.0), e["skill"], UiStyle.fit_px(UiStyle.BODY_FONT, e["skill"], 19, r.end.x - nx - 70.0, 13), Color(ink, (0.85 if td.filled(tier) else 0.62) * k), -1.0, halo, 4)
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(nx, mid + 22.0), e["title"], px, Color(ink, k), -1.0, halo, 5)
		else:
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(nx, mid + 9.0), e["title"], px, Color(ink, k), -1.0, halo, 5)
		if bool(e["major"]):  # 큰 패 표시 (변형·짝패는 제 색으로)
			var tag := "변형" if FormPairArt.is_form(u) else ("짝" if FormPairArt.is_pair(u) else "큰 패")
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.end.x - 64.0, mid - 14.0), tag, UiStyle.fit_px(UiStyle.BODY_FONT, tag, 18, 56.0), Color(td.name_color(tier), 0.9 * k), 56.0, halo, 4)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.end.x - 64.0, mid + 16.0), ("×%d" if Loc.english else "%d장") % int(e["count"]), 30, Color(td.name_color(tier), k), 56.0, halo, 5)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, 214), ("누르면 싸움을 시작한다" if start_mode else "누르면 닫힌다"), 26, Color(UiStyle.PAPER, 0.75 * k), vp.x)
