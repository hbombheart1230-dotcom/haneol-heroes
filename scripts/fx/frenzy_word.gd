class_name FrenzyWord
extends Node2D
## '광폭 · 무적' 글을 대장 몸·먹 고리·머리 위 방패보다 위에 그린다 (38). 처음부터 서서히 옅어져 흰 털옷에 묻히고 방패에 덮이던 것.
## 기록(자리·크기·색·머무는 때·이름표)은 FxLayer의 것 그대로 읽고, 옅어지는 것만 끝으로 모은다. 붉은 예고 테(z 22)보다는 아래.

## 이 칸이 있는 기록은 FxLayer가 그리지 않는다.
const OVER := &"over"
const Z := 20
## 머무는 때의 이 몫까지는 또렷하고, 그 뒤에 옅어진다.
const FULL := 0.8
## 글 밑줄이 보이는 화면 위 끝에서 이만큼(높이의 몫)보다 위로 못 간다: 거인은 머리가 높아 글이 대장 체력 칸 뒤로 들어갔다.
const TOP := 0.215

var _tag: StringName


## 이 이름표의 글을 위 층으로 올린다.
static func lift(fx: FxLayer, tag: StringName) -> FrenzyWord:
	for f: Dictionary in fx._fx:
		if f.get("tag", &"") == tag:
			f[OVER] = true
	for c in fx.get_children():
		if c is FrenzyWord and c._tag == tag and not c.is_queued_for_deletion():
			return c  # 두 대장이 잇달아 외쳐도 글은 하나
	var n := FrenzyWord.new()
	n._tag = tag
	n.z_as_relative = false
	n.z_index = Z
	fx.add_child(n)
	return n


## 진하기 (순수): k = 지난 몫 0~1.
static func alpha(k: float) -> float:
	return clampf((1.0 - k) / (1.0 - FULL), 0.0, 1.0)


## 글 밑줄 자리 (순수): 위 칸에 닿으면 그 아래로.
static func under_bar(y: float, seen: Rect2) -> float:
	return maxf(y, seen.position.y + seen.size.y * TOP) if seen.has_area() else y


func _record() -> Dictionary:
	for f: Dictionary in (get_parent() as FxLayer)._fx:
		if f.get("tag", &"") == _tag and f.has(OVER):
			return f
	return {}


func _process(_delta: float) -> void:
	if _record().is_empty():
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var f := _record()
	if f.is_empty() or FxLayer.numbers_hidden:
		return
	var im := Feedback.feel_data().impact_data()
	var a := alpha(float(f["t"]) / float(f["dur"]))
	var w := float(f["w"])
	var at: Vector2 = (f["pos"] as Vector2) + Vector2(-w * 0.5, -im.number_rise * FxLayer.rise_k(f, im) - 30.0)
	at.y = under_bar(at.y, CameraView.rect(get_viewport()))
	draw_string_outline(UiStyle.TITLE_FONT, at, f["text"], HORIZONTAL_ALIGNMENT_CENTER, w, int(f["size"]), int(f["rim"]), Color(im.number_outline_color, a))
	draw_string(UiStyle.TITLE_FONT, at, f["text"], HORIZONTAL_ALIGNMENT_CENTER, w, int(f["size"]), Color(f["color"] as Color, a))
