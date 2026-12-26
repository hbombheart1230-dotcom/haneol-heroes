class_name VfxInkShadow
extends Node2D
## 기술 그림·띠 밑에 까는 같은 모양 먹 그림자 (SkillVfxData.ink_shadow). VfxDecals의 자식, 부모 뒤에 그린다
## (show_behind_parent): 금빛 그림이 금 모래 바닥에 묻히지 않게 (사용자 2026-12-04 숏폼 점수, 광개토 네 기술).
## 셰이더 없이 보통 투명도로 그림 모양(알파)만 먹색으로 찍는다. 상한은 SkillStageFeel.max_ground와 같이.

var stage: SkillStageFeel
## {tex, pos, rot, size, grow, color, t, life} 또는 띠 {tex, a, b, w, color, t, life, strip}
var _items: Array[Dictionary] = []


func _init(p_stage: SkillStageFeel = null) -> void:
	stage = p_stage if p_stage else SkillStageFeel.get_default()
	show_behind_parent = true


func count() -> int:
	return _items.size()


## 그림 하나의 그림자: 그림과 같이 커지며 옅어진다.
## fade_in > 0이면 그 초 동안 옅게 시작 (그림이 나타나는 시간에 맞춤, 기술 모습 성장 꾸밈 LookDecor).
func add(tex: Texture2D, pos: Vector2, rot: float, size: float, color: Color, life: float, grow: float = 1.0,
		fade_in: float = 0.0, decor: bool = false, delay: float = 0.0) -> void:
	if tex == null or color.a <= 0.0:
		return
	_items.append({"tex": tex, "pos": pos, "rot": rot, "size": size, "grow": grow, "color": color, "t": 0.0,
		"life": maxf(life, 0.01), "strip": false, "in": fade_in, "decor": decor, "delay": delay})
	_trim()


## 띠 하나의 그림자 a→b (폭 w). reveal > 0이면 본획과 같이 reveal초 동안 꼬리 → 머리로 자란다
## (ease = 사임당 칠함 곡선 1-(1-k)^2; GPT-6.3 검토 12-19 '그림자가 처음부터 전체 길이').
func add_strip(tex: Texture2D, a: Vector2, b: Vector2, w: float, color: Color, life: float, decor: bool = false,
		reveal: float = 0.0, ease: bool = false, together := false) -> void:
	if tex == null or color.a <= 0.0 or a.distance_squared_to(b) < 1.0:
		return
	_items.append({"tex": tex, "a": a, "b": b, "w": w, "color": color, "t": 0.0, "life": maxf(life, 0.01), "strip": true,
		"decor": decor, "reveal": reveal, "ease": ease, "together": together})
	_trim()


## 상한: 먹 그림자는 max_ground, 기술 모습 성장 꾸밈(decor)은 따로 그 DECOR_K배 — 꾸밈이 본 그림자를 밀어내지 않게.
const DECOR_K := 3


func _trim() -> void:
	for decor in [false, true]:
		var cap := maxi(stage.max_ground, 1) * (DECOR_K if decor else 1)
		var n := 0
		for it in _items:
			n += int(bool(it.get("decor", false)) == decor)
		var i := 0
		while n > cap and i < _items.size():
			if bool(_items[i].get("decor", false)) == decor:
				_items.remove_at(i)
				n -= 1
			else:
				i += 1


func _process(delta: float) -> void:
	var had := not _items.is_empty()
	step(delta)
	if had:
		queue_redraw()


func step(delta: float) -> void:
	var i := _items.size() - 1
	while i >= 0:
		_items[i]["t"] = float(_items[i]["t"]) + delta
		if float(_items[i]["t"]) >= float(_items[i]["life"]):
			_items.remove_at(i)
		i -= 1


func _draw() -> void:
	for it in _items:
		var k := float(it["t"]) / float(it["life"])
		var c: Color = it["color"]
		var fi := float(it.get("in", 0.0))
		var ti := float(it["t"]) - float(it.get("delay", 0.0))  # delay: 붓 그림이 얼추 그어진 뒤부터 (12-20 구루시마 화포: 그림자가 통째 모양을 먼저 보임)
		var fade := (1.0 - k) * (1.0 - k) if it.get("together", false) else 1.0 - k  # together: 본 띠가 꼬리부터 마르는 동안 먹이 남아 가는 검은 줄로 보이지 않게 (파도격 32)
		var col := Color(c.r, c.g, c.b, c.a * fade * (clampf(ti / fi, 0.0, 1.0) if fi > 0.0 else (1.0 if ti >= 0.0 else 0.0)))
		var tex: Texture2D = it["tex"]
		if it["strip"]:
			var a: Vector2 = it["a"]
			var d: Vector2 = (it["b"] as Vector2) - a
			var w := float(it["w"])
			var rv := float(it.get("reveal", 0.0))
			var g := minf(float(it["t"]) / rv, 1.0) if rv > 0.0 else 1.0
			if it.get("ease", false):
				g = 1.0 - pow(1.0 - g, 2.0)
			if g <= 0.0:
				continue
			draw_set_transform(a, d.angle(), Vector2.ONE)
			var ts := Vector2(tex.get_size())
			for cu in StripTip.cuts(0.0, 1.0, d.length() * g, d.length()):  # 곁 모드: 띠 끝을 옅게
				draw_texture_rect_region(tex, Rect2(d.length() * g * cu[0], -w * 0.5, d.length() * g * (cu[1] - cu[0]), w),
					Rect2(ts.x * g * cu[0], 0.0, ts.x * g * (cu[1] - cu[0]), ts.y), Color(col, col.a * cu[2]))
		else:
			var s := float(it["size"]) * lerpf(1.0, float(it["grow"]), 1.0 - pow(1.0 - k, 2.0))
			draw_set_transform(it["pos"], float(it["rot"]), Vector2.ONE)
			draw_texture_rect(tex, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
