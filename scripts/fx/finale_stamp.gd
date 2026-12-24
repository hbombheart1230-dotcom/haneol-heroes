class_name FinaleStamp
extends Control
## 우두머리 격파 '승리' 찍힘 (FinaleStampData): 큰 북, 우두머리 자리에서 번지는 먹, 화면 가운데 붓글씨가 찍힌다.
## 느린 시간과 상관없이 실제 시간으로 흐른다. 끝나면 스스로 사라진다.

const DATA := preload("res://data/ui/finale_stamp.tres")

var data: FinaleStampData = DATA
var ink_at: Vector2 = Vector2(-1, -1)
var _t0_ms: int = 0
## 찍힐 높이 (화면 몫, 0 = 자료의 자리)와 늦게 찍히는 초: 쓰러진 대장과 영웅을 가리지 않게 (BossFinaleFx).
var y_at := 0.0
var late := 0.0
## 머무는 시간의 배 (늦게 찍히면 처치 연출 안에 빠지게 짧게).
var hold_k := 1.0
var _drummed := false


## fb 아래에 찍힘 층을 만든다. boss_screen = 우두머리의 화면 좌표 (없으면 먹 번짐 생략).
static func play(fb: Feedback, boss_screen: Vector2 = Vector2(-1, -1), d: FinaleStampData = null) -> FinaleStamp:
	if fb == null or not fb.is_inside_tree():
		return null
	var layer := CanvasLayer.new()
	layer.layer = 41  # 흰 번쩍(40) 위
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var s := FinaleStamp.new()
	if d:
		s.data = d
	s.ink_at = boss_screen
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(s)
	fb.add_child(layer)
	s._t0_ms = GameTime.now_ms()
	return s


func elapsed() -> float:
	return float(GameTime.now_ms() - _t0_ms) / 1000.0 - late


func total_time() -> float:
	return data.delay + data.stamp_time + data.hold_time * hold_k + data.fade_time


## 글자 진하기·배율 (t = 시작 뒤 초). 시험이 직접 부른다.
func stamp_state(t: float) -> Vector2:
	var u := t - data.delay
	if u < 0.0:
		return Vector2(0.0, data.stamp_scale)
	if u < data.stamp_time:
		var k := u / maxf(data.stamp_time, 0.001)
		return Vector2(k, lerpf(data.stamp_scale, 1.0, k * k))
	var v := u - data.stamp_time - data.hold_time * hold_k
	return Vector2(1.0 - clampf(v / maxf(data.fade_time, 0.001), 0.0, 1.0), 1.0)


func _process(_d: float) -> void:
	var t := elapsed()
	if t >= data.delay and not _drummed:
		_drummed = true
		if Feedback.instance and data.drum_sfx != &"":
			Feedback.instance.play(data.drum_sfx, 0.0, 0.8)  # 큰 북 한 번 (낮게)
	if t >= total_time():
		get_parent().queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var t := elapsed()
	var st := stamp_state(t)
	if ink_at.x >= 0.0:
		var k := clampf((t - data.delay * 0.4) / data.ink_time, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)
		for i in data.ink_count:
			var ang := TAU * float(i) / data.ink_count + HeroSelectFx.rnd(i, 50)
			var d := Vector2.from_angle(ang) * data.ink_reach * e * (0.35 + HeroSelectFx.rnd(i, 51) * 0.65)
			var rad := (14.0 + HeroSelectFx.rnd(i, 52) * 26.0) * (1.0 - k * 0.5)  # 먹 튐: 붓 튐 그림 한 장씩
			InkPaint.stamp(self, InkPaint.SPLAT, ink_at + d, ang, Vector2(rad, rad) * 2.6, Color(0.07, 0.06, 0.07, 0.8 * (1.0 - k)))
	if st.x <= 0.0:
		return
	var c := Vector2(vp.x * 0.5, vp.y * (y_at if y_at > 0.0 else data.y_at))
	draw_set_transform(c, 0.0, Vector2(st.y, st.y))
	var w := vp.x
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(-w * 0.5, data.font_px * 0.35), data.text, data.font_px, Color(data.color, st.x), w, Color(0.05, 0.04, 0.04, 0.85 * st.x), 18)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var line_w := vp.x * 0.5 * clampf((t - data.delay) / 0.4, 0.0, 1.0)  # 붓 획이 왼쪽에서 그어진다
	var y := c.y + data.font_px * 0.55  # '승리' 밑줄: 거친 붓 획
	InkPaint.along(self, InkPaint.EDGE, Vector2(vp.x * 0.5 - line_w, y), Vector2(vp.x * 0.5 + line_w, y), 13.0, Color(data.edge_color, st.x))
