class_name BranchLockBanner
extends Control
## 갈래가 잠기는 순간 크게 붓글씨 띠 "물결 갈래로 잠김!" (사용자 12-14 '추천' 가 — 전에는 간판을 받은 뒤 패 미리 보기 줄에만).
## 패를 고른 그 순간(RunOffers.on_upgrade_chosen이 note) 차례에 넣고, 패 화면이 닫혀 판이 다시 돌 때 띄운다.
## 글·크기·시간은 BranchShowData, 색은 그 갈래 테두리 색 (BranchDef.frame). 입력을 막지 않는다. 시험 스위치 '지금'이면 안 띄움.

## 띄울 갈래 (판마다 attach에서 비운다).
static var pending: Array[BranchDef] = []
## 띠가 쓸 갈래 더미 (아랫줄 '다른 갈래'). note가 넣는다.
static var pending_pool: UpgradePool

var current: BranchDef
var _left := 0.0


## HUD에 붙인다 (판 시작).
static func attach(hud: Control) -> BranchLockBanner:
	pending.clear()
	pending_pool = null
	var b := BranchLockBanner.new()
	hud.add_child(b)
	return b


## 패 하나를 고르기 전·후 잠긴 갈래 id: 새로 잠겼으면 띄울 차례에 넣는다. 넣었으면 true.
static func note(pool: UpgradePool, before: StringName, after: StringName) -> bool:
	if pool == null or after == &"" or after == before or not BranchShow.on():
		return false
	for br in pool.branches:
		if br and br.id == after:
			pending.append(br)
			pending_pool = pool
			return true
	return false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김 → 닫히면 바로


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	step(delta)


func step(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
	elif not pending.is_empty():
		current = pending.pop_front()
		_left = BranchShowData.get_default().show_time + (BranchShowData.get_default().rule_show_add if rule_of(current) != "" else 0.0)
	queue_redraw()


## 0~1 진하기.
func alpha() -> float:
	if _left <= 0.0 or current == null:
		return 0.0
	return clampf(_left / maxf(BranchShowData.get_default().fade_time, 0.001), 0.0, 1.0)


func text_of(br: BranchDef) -> String:
	return text_for(br)


static func text_for(br: BranchDef) -> String:
	return Loc.t(BranchShowData.get_default().lock_text) % Loc.t(br.title)


## 아랫줄 "<다른 갈래> 갈래 패는 닫힘" (잠금이 변형만 닫으면 "갈래 변형은 닫힘") (다른 갈래가 없으면 빈 글).
func sub_of(br: BranchDef) -> String:
	var names := PackedStringArray()
	if pending_pool:
		for o in pending_pool.branches:
			if o and o != br:
				names.append(Loc.t(o.title))
	return Loc.t(BranchShowData.get_default().sub_format()) % ", ".join(names) if not names.is_empty() else ""


## 셋째 줄 "물살 · 맞은 졸병이 …" (그 갈래 규칙이 있고 규칙이 켜진 판만, 없으면 빈 글).
static func rule_of(br: BranchDef) -> String:
	if br == null or br.rule == null or not UpgradeFormsData.get_default().rules_on:
		return ""
	return Loc.t(BranchShowData.get_default().rule_line) % [Loc.t(br.rule.title), Loc.t(br.rule.description)]


func _draw() -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var d := BranchShowData.get_default()
	var col := current.frame if current.frame.a > 0.0 else current.color
	var y := size.y * d.lock_y_ratio
	var rule := rule_of(current)
	var band_h := d.lock_band_h + (d.rule_px + 14.0 if rule != "" else 0.0)
	var band := Rect2(0, y - band_h * 0.5, size.x, band_h)
	InkPaint.brush_fill(self, band, Color(UiStyle.LACQUER, 0.85 * a), 3.0, 3)  # 붓 획 판 (늘인 네모 대신)
	InkPaint.edge(self, 0.0, size.x, band.position.y, 6.0, Color(col, 0.9 * a))
	InkPaint.edge(self, 0.0, size.x, band.end.y, 6.0, Color(col, 0.9 * a))
	var sub := sub_of(current)
	var ty := y - (d.lock_sub_px * 0.75 if sub != "" else 0.0) - ((d.rule_px + 14.0) * 0.5 if rule != "" else 0.0)  # 아랫줄이 있으면 큰 글을 조금 위로
	var px := UiStyle.fit_px(UiStyle.TITLE_FONT, text_of(current), d.lock_px, size.x - 24.0)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, ty + px * 0.36), text_of(current), px, Color(col.lightened(0.3), a),
		size.x, Color(0, 0, 0, 0.9 * a), 8)
	if sub != "":
		var spx := UiStyle.fit_px(UiStyle.BODY_FONT, sub, d.lock_sub_px, size.x - 24.0)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, ty + px * 0.5 + spx + 16.0), sub, spx, Color(UiStyle.PAPER, 0.9 * a),
			size.x, Color(0, 0, 0, 0.9 * a), 6)
	if rule != "":
		var rpx := UiStyle.fit_px(UiStyle.BODY_FONT, rule, d.rule_px, size.x - 24.0)
		var ry := ty + px * 0.5 + (d.lock_sub_px + 16.0 if sub != "" else 0.0) + rpx + 18.0
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, ry), rule, rpx, Color(col.lightened(0.45), a), size.x, Color(0, 0, 0, 0.9 * a), 6)
