class_name PilsalBlowFx
extends Node2D
## 필살 마지막 타 겉 (12-17 사용자 "필살기인 만큼 시각적으로 멋있게"): 대장마다 제 그림 한 장 (BossFrameData.pilsal_blow_art, Codex image_gen)을
## 굳은 범위 (PilsalRange) 위에 앞에서부터 펼쳐 쓸고 무겁게 걷는다. 빛보다 먹 무게 — 바탕 먹 번짐 한 겹 + 그림 한 장 (그리기 2장, 0.7초).
## 원 범위면 둥근 그림 한 장을 범위 가운데에 0.6→1.05배로 터뜨린다 (그리기 2장) — 걸어 나가도 거기 떨어져 맞는 것이 보이게.
## 빛 (12-17 사용자 "먹의 무게는 한계가 있어 … 빛도 써야 돼"): 더하기 섞기 자식 한 겹이 같은 그림을 대장 빛 색(pilsal_blow_light)으로
## 한 번 더 + 앞머리 밝은 속 번쩍 (그리기 +2장). 빨강(예고)·금(기꺾)·보라 아님.

const LIFE := 0.7
const SPREAD := 0.22  # 펼쳐지는 시간
const INK := Color(0.03, 0.03, 0.05, 0.5)

var tex: Texture2D
var kind := 0
var center := Vector2.ZERO
var along := Vector2.RIGHT
var exit := 280.0
var light := Color(0, 0, 0, 0)
var _t := 0.0
var _glow: Node2D


## 반드시 맞는 타가 칠 때 (PilsalAnswerMiss.forced, 범위를 지우기 전).
static func play(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f and PilsalShape.made(f.pilsal_range_kind):
		PilsalShapeFx.play(e, f)
		return
	if f == null or f.pilsal_blow_art == null or not PilsalRange.active(e) or e.get_parent() == null:
		return
	var v := PilsalBlowFx.new()
	v.tex = f.pilsal_blow_art
	v.kind = f.pilsal_range_kind
	v.center = e.get_meta(PilsalRange.CENTER)
	var dir: Vector2 = e.get_meta(PilsalRange.DIR)
	v.along = dir.orthogonal() if v.kind == PilsalRange.Kind.SWEEP else dir
	v.exit = f.pilsal_range_exit
	v.light = f.pilsal_blow_light
	v.z_index = -1  # 몸 아래 (12-17 검토: 물보라가 영웅을 덮어 맞는 순간이 안 보임)
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	if Feedback.instance:
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.4)


func _ready() -> void:
	if light.a <= 0.0:
		return
	_glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.draw.connect(_draw_light)
	add_child(_glow)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()
	if _glow:
		_glow.queue_redraw()


## 빛 한 겹: 같은 그림을 빛 색으로 (번쩍 뒤 식음) + 앞머리 밝은 속.
func _draw_light() -> void:
	var k := clampf(_t / SPREAD, 0.0, 1.0)
	var flash := clampf(1.0 - absf(_t - SPREAD) / (LIFE * 0.6), 0.0, 1.0)
	var c := Color(light, light.a * flash)
	var h := exit * 2.2
	var w := h * float(tex.get_width()) / float(tex.get_height())
	var tw := float(tex.get_width())
	if kind == PilsalRange.Kind.CIRCLE:
		var r := exit * (0.6 + 0.45 * k)
		_glow.draw_set_transform(center, along.angle(), Vector2.ONE)
		_glow.draw_texture_rect(tex, Rect2(-r, -r, r * 2.0, r * 2.0), false, c)
		_glow.draw_set_transform(Vector2.ZERO)
		InkPaint.wash(_glow, center, exit * 0.4, Color(1.0, 1.0, 1.0, 0.7 * flash))  # 가운데 속 번쩍
		return
	_glow.draw_set_transform(center, along.angle(), Vector2.ONE)
	_glow.draw_texture_rect_region(tex, Rect2(w * 0.5 - w * k, -h * 0.5, w * k, h), Rect2(tw * (1.0 - k), 0.0, tw * k, float(tex.get_height())), c)
	_glow.draw_set_transform(Vector2.ZERO)
	InkPaint.wash(_glow, center + along * (w * 0.5 - w * k * 0.15), h * 0.35, Color(1.0, 1.0, 1.0, 0.8 * flash))  # 앞머리 속 번쩍


func _draw() -> void:
	var k := clampf(_t / SPREAD, 0.0, 1.0)
	var fade := clampf((LIFE - _t) / (LIFE - SPREAD), 0.0, 1.0)
	var h := exit * 2.2
	var w := h * float(tex.get_width()) / float(tex.get_height())
	if kind == PilsalRange.Kind.CIRCLE:
		InkPaint.wash(self, center, exit * 1.1, Color(INK, INK.a * fade))
		var r := exit * (0.6 + 0.45 * k)
		draw_set_transform(center, along.angle(), Vector2.ONE)
		draw_texture_rect(tex, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(center, along.angle(), Vector2.ONE)
	InkPaint.wash_rect(self, Rect2(-w * 0.5, -h * 0.5, w, h), Color(INK, INK.a * fade))
	draw_set_transform(Vector2.ZERO)
	_sheet(center, along.angle(), w, h, k, fade)


## 앞(오른쪽)부터 펼쳐지는 한 장: 그림의 오른쪽 k만큼을 보인다.
func _sheet(at: Vector2, ang: float, w: float, h: float, k: float, fade: float) -> void:
	var tw := float(tex.get_width())
	var src := Rect2(tw * (1.0 - k), 0.0, tw * k, float(tex.get_height()))
	draw_set_transform(at, ang, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(w * 0.5 - w * k, -h * 0.5, w * k, h), src, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)
