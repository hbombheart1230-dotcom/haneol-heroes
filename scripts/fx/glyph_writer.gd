class_name GlyphWriter
extends Node2D
## 붓으로 써지는 스물여덟 자 (세종 정음진 끝마무리, 12-16): 글자가 저마다 바른 획순으로 먹 방울을 이어 써지고(먹빛) →
## 옅게 빛나며 글자 색으로 차오른 뒤 → 한꺼번에 날아간다. 날아가는 글자도 이 노드가 그린다 (탄은 숨김, 판정만):
## 글자 모두가 먹 방울 그림 한 장, 변환 없이 찍혀 그리기 한 묶음 (예전 글자 탄 28개 = 글꼴·외곽선 따로 약 49번).

var data: GlyphWriteData
var color: Color = Color(0.8, 1.0, 0.95)
var px: float = 56.0
## 글자: {"ch", "at"(쓰는 자리, 이 노드 기준), "shot"(WeakRef Projectile)}.
var letters: Array[Dictionary] = []
## 다 써지면 한 번 부른다 (탄을 놓아 준다).
var on_launch: Callable = Callable()
## 날아가는 시간(초): 이만큼 지나면 노드가 지워진다.
var fly_life: float = 0.7
var _age: float = 0.0
var _launched := false


func _process(delta: float) -> void:
	_age += delta
	var go := data.launch_at(letters.size())
	if not _launched and _age >= go:
		_launched = true
		if on_launch.is_valid():
			on_launch.call()
	if _age >= go + fly_life:
		queue_free()
		return
	queue_redraw()


## 글자 i가 써진 몫 (0~1).
func written(i: int) -> float:
	return clampf((_age - data.stagger * i) / maxf(data.write_time, 0.001), 0.0, 1.0)


func _draw() -> void:
	if data == null or data.dot_tex == null:
		return
	var go := data.launch_at(letters.size())
	var glow := clampf((_age - (go - data.glow_time)) / maxf(data.glow_time, 0.001), 0.0, 1.0)
	var fade := clampf((go + fly_life - _age) / maxf(data.fade_out, 0.001), 0.0, 1.0)
	var spots := PackedVector2Array()
	var shown := PackedFloat32Array()
	for i in letters.size():
		var at: Vector2 = letters[i]["at"]
		if _launched:
			var shot: Projectile = MetaRef.valid((letters[i]["shot"] as WeakRef).get_ref()) as Projectile if letters[i].get("shot") else null
			if shot == null:
				spots.append(Vector2.INF)
				shown.append(0.0)
				continue
			at = to_local(shot.global_position)
		spots.append(at)
		shown.append(written(i))
	var core := Color(data.ink).lerp(color, glow)
	core.a *= fade
	if data.wash.a > 0.0:  # 한지 물칠 맨 먼저 (어두운 바닥에서 읽히게)
		for i in letters.size():
			if spots[i] != Vector2.INF:
				draw_wash(self, letters[i]["ch"], spots[i], px, shown[i], Color(data.wash, data.wash.a * fade), data)
	for i in letters.size():  # 먹 밑칠 (모든 글자)
		if spots[i] != Vector2.INF:
			draw_letter(self, letters[i]["ch"], spots[i], px, shown[i], Color(data.ink, data.ink.a * fade), data, true)
	if glow > 0.0:  # 빛남: 글자 색 번짐 (옅게)
		for i in letters.size():
			if spots[i] != Vector2.INF:
				draw_glow(self, letters[i]["ch"], spots[i], px, Color(color, data.glow_alpha * glow * fade), data)
	for i in letters.size():
		if spots[i] != Vector2.INF:
			draw_letter(self, letters[i]["ch"], spots[i], px, shown[i], core, data, false)


## 글자 하나를 먹 방울로 (shown: 획순 앞쪽 몫만). under면 먹 밑칠 (크게, 띄엄띄엄).
static func draw_letter(c: CanvasItem, ch: String, at: Vector2, size_px: float, shown: float, col: Color,
		d: GlyphWriteData, under: bool) -> int:
	if shown <= 0.0 or col.a <= 0.0:
		return 0
	var pts := JamoStrokes.dots(ch, d.spacing, d.press, d.taper)
	var n := ceili(pts.size() * shown)
	var base := d.thick * size_px * (d.under_k if under else 1.0)
	var step := maxi(d.under_step, 1) if under else 1
	var drawn := 0
	for j in range(0, n, step):
		var v := pts[j]
		var s := base * v.z
		c.draw_texture_rect(d.dot_tex, Rect2(at + Vector2(v.x, v.y) * size_px - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
		drawn += 1
	return drawn


## 빛남 번짐: 획을 따라 크고 옅은 방울 몇 개.
static func draw_glow(c: CanvasItem, ch: String, at: Vector2, size_px: float, col: Color, d: GlyphWriteData) -> void:
	var pts := JamoStrokes.dots(ch, d.spacing, d.press, d.taper)
	var s := d.thick * size_px * d.glow_k
	for j in range(0, pts.size(), 4):
		var v := pts[j]
		c.draw_texture_rect(d.dot_tex, Rect2(at + Vector2(v.x, v.y) * size_px - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


## 한지 물칠: 획순 앞쪽 몫만, 크고 옅은 한지빛 방울 띄엄띄엄 (같은 먹 방울 그림 — 그리기 한 묶음 그대로).
static func draw_wash(c: CanvasItem, ch: String, at: Vector2, size_px: float, shown: float, col: Color, d: GlyphWriteData) -> int:
	if shown <= 0.0 or col.a <= 0.0:
		return 0
	var pts := JamoStrokes.dots(ch, d.spacing, d.press, d.taper)
	var n := ceili(pts.size() * shown)
	var s := d.thick * size_px * d.wash_k
	var drawn := 0
	for j in range(0, n, maxi(d.wash_step, 1)):
		var v := pts[j]
		c.draw_texture_rect(d.dot_tex, Rect2(at + Vector2(v.x, v.y) * size_px - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
		drawn += 1
	return drawn
