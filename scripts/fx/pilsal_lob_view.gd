class_name PilsalLobView
extends Node2D
## 오이당 침 그림 (12-22, PilsalLobAnswer): 바닥 = 떨어질 자리 먹 그림자 + 공용 답 표식(한지빛 붓 고리)과
## 자리에서 입 쪽으로 내달을 붓 길 (12-23 "어떻게 받아쳐?": 옅게 → 자리에 서면 진하게 → 받을 때 환하게) · 화살,
## 위 = 높은 포물선으로 느리게 나는 큰 침 (Codex image_gen 제 그림). 받으면 입으로 되날고, 놓치면 바닥에 퍼진다. 빨강·보라·금 없음.

enum Mode { FLY, BACK, SPLAT, FADE }

var data: PilsalAnswerData
var from := Vector2.ZERO
var to := Vector2.ZERO
var secs := 1.0
var mode := Mode.FLY
var _t := 0.0
var _top: Node2D
var _mark: Node2D  # 내달을 쪽 화살 (어둠·범위 고리 위, 침 아래)
var _was := Vector2.ZERO
var _lead := false  # 가장 먼저 떨어질 침 (길은 이것만)
var _stood := false  # 영웅이 자리에 섰다
var _path_in := 0.0  # 길이 그어진 몫
var _dark := 0.0  # 짙어진 몫
var _lit := 0.0  # 환해진 몫
var _brush := BrushRibbons.new()
## 붓 길의 털 가닥: 가로 자리 · 굵기 몫 · 늦게 시작하는 몫.
const HAIRS: Array[Vector3] = [Vector3(-0.36, 0.28, 0.12), Vector3(-0.08, 0.36, 0.0), Vector3(0.20, 0.30, 0.06), Vector3(0.42, 0.18, 0.2)]
const PATH_WIDE := 74.0
const GOLD := Color(1.0, 0.78, 0.26)
const PATH_LONG := 290.0  ## 길이 (px): 입까지는 화면 밖이라 내달을 쪽만큼만
const PATH_INK := Color(0.02, 0.03, 0.02)


static func make(e: Enemy, p_from: Vector2, p_to: Vector2, d: PilsalAnswerData) -> PilsalLobView:
	var host := e.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var v := PilsalLobView.new()
	v.data = d
	v.from = p_from
	v.to = p_to
	v.secs = d.lob_flight
	host.add_child(v)
	host.move_child(v, 0)  # 바닥 층 (적 몸 아래)
	v.global_position = Vector2.ZERO
	return v


func _ready() -> void:
	_mark = Node2D.new()
	_mark.z_as_relative = false
	_mark.z_index = 17
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
	_top = Node2D.new()
	_top.z_as_relative = false
	_top.z_index = 18  # 몸 위, 맞음 섬광(20) 아래
	_top.draw.connect(_draw_top)
	add_child(_top)


## 매 틱 답이 알려 준다: 이 침이 다음 차례인가 · 영웅이 자리에 섰나.
func guide(lead: bool, stood: bool) -> void:
	_lead = lead
	_stood = stood


func back(p_to: Vector2, p_secs: float) -> void:
	from = to
	to = p_to
	_go(Mode.BACK, p_secs)


## 옆바람이 떠밀었다: 침 뒤로 마른 붓 바람결 셋 + 소리.
func gust(way: Vector2) -> void:
	var at := arc(from, to, data.lob_height, clampf(_t / maxf(secs, 0.01), 0.0, 1.0))
	for i in 3:
		var a := at - way * (150.0 - 25.0 * i) + way.orthogonal() * (i - 1) * 42.0
		Feedback.vfx_stroke(a, a + way * (190.0 + 30.0 * (i % 2)), 13.0 - 3.0 * i, 0.45, Color(0.93, 0.94, 0.88, 0.85))
	if Feedback.instance:
		Feedback.instance.play(&"e_swing", 0.0, 0.6)


func splat() -> void:
	_go(Mode.SPLAT, 0.55)


func fade() -> void:
	_go(Mode.FADE, 0.25)


func _go(m: Mode, s: float) -> void:
	if not is_inside_tree():
		call_deferred("free")  # 그림 없는 판의 빈 것 (free.call_deferred()는 S20 내보내기에서 파싱 오류 "Identifier free not declared")
		return
	mode = m
	secs = s
	_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	if mode != Mode.FLY and _t >= secs:
		queue_free()
		return
	var near := mode == Mode.FLY and _t >= secs - data.lob_early
	_path_in = move_toward(_path_in, 1.0 if _lead else 0.0, delta / 0.3)
	_dark = move_toward(_dark, 1.0 if _stood else 0.0, delta / 0.12)
	_lit = move_toward(_lit, 1.0 if near else 0.0, delta / 0.07)
	queue_redraw()
	_mark.queue_redraw()
	_top.queue_redraw()


## 순수: 포물선 위 자리 (k 0~1, 높이 h).
static func arc(a: Vector2, b: Vector2, h: float, k: float) -> Vector2:
	return a.lerp(b, k) - Vector2(0, 4.0 * h * k * (1.0 - k))


func _draw() -> void:
	var k := clampf(_t / maxf(secs, 0.01), 0.0, 1.0)
	match mode:
		Mode.FLY:
			InkPaint.wash(self, to, data.lob_radius * lerpf(0.6, 1.25, k), Color(0.03, 0.05, 0.03, lerpf(0.35, 0.85, k)))  # 떨어지는 그림자
			var m := AnswerMark.DEFAULT  # 받을 자리 고리 (바닥 — 올라선 영웅이 늘 보이게)
			var near := _t >= secs - data.lob_early
			var r := data.lob_radius * (1.12 if near else 1.0)
			InkPaint.stamp(self, InkPaint.BRUSH_RING, to, _t * 0.5, Vector2.ONE * r * 2.35, Color(0.02, 0.03, 0.02, 0.9))
			InkPaint.stamp(self, InkPaint.BRUSH_RING, to, _t * 0.5, Vector2.ONE * r * 2.1, Color(m.color.lerp(Color.WHITE, _lit), (1.0 if near else 0.85) * (0.85 + 0.15 * sin(_t * TAU * (4.0 if near else 1.6)))))
		Mode.SPLAT:
			var s := data.lob_radius * 2.6 * lerpf(0.7, 1.1, ease(k, 0.3))
			if data.blast_art:
				draw_texture_rect(data.blast_art, Rect2(to - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 1.0 - k * k))


## 길·화살 빛: 한지빛 → 자리에 서면 금빛 → 받을 때 흰빛 (메인 12-24: 회색이 큰 몸 앞에서 묻힘).
func _tone() -> Color:
	return AnswerMark.DEFAULT.color.lerp(GOLD, _dark).lerp(Color.WHITE, _lit)


## 자리 끝 → 입 쪽: 꼬리가 가늘고 앞이 부푼 뒤 뾰족한 마른 붓 획 하나 (그리기 한 번). 바닥에 깔면 개구리 몸·범위 그늘에 묻혀 안 보여 그 위에.
func _path() -> void:
	if _path_in <= 0.0:
		return
	_brush.clear()
	var way := to.direction_to(from)
	var a := to + way * data.lob_radius * 0.85
	var tip := a + way * minf(PATH_LONG, a.distance_to(from))
	var side := way.orthogonal()
	var pulse := 1.0 + 0.10 * _lit * sin(_t * TAU * 5.0)
	for h in HAIRS.size() + 1:
		var under := h == 0
		var hair := Vector3(0.0, 1.0, 0.0) if under else HAIRS[h - 1]
		var at := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in 14:
			var u := lerpf(hair.z, 1.0, i / 13.0)
			if u > _path_in:
				break
			var thick := PATH_WIDE * (1.0 + 0.35 * _lit) * pulse * (0.35 + 0.65 * smoothstep(0.0, 0.72, u)) * (1.0 - clampf((u - 0.78) / 0.22, 0.0, 1.0))
			at.append(a.lerp(tip, u) + side * (hair.x * thick + 7.0 * sin(u * 5.0)))
			wide.append(maxf(thick * hair.y, 0.6) + (9.0 if under else 0.0))
			if under:
				col.append(Color(PATH_INK, lerpf(0.4, 0.95, maxf(_dark, _lit))))
			else:
				col.append(Color(_tone(), lerpf(lerpf(0.6, 0.98, _dark), 1.0, _lit)))
		_brush.ribbon(at, wide, col, h * 130.0)
	_brush.flush(_mark)


func _draw_mark() -> void:
	if mode != Mode.FLY:
		return
	_path()
	var m := AnswerMark.DEFAULT
	var near := _t >= secs - data.lob_early  # 받을 때: 고리가 또렷해지고 화살이 커진다
	var pulse := 0.8 + 0.2 * sin(_t * TAU * (4.0 if near else 1.6))
	var dir := (from - to).normalized()
	if not _lead:
		return
	var at := to + dir * (data.lob_radius * 0.85 + PATH_LONG * _path_in * 0.92 + 14.0 * pulse)  # 길 끝
	var px := m.near_arrow * (1.35 if near else 0.95)
	InkPaint.stamp(_mark, InkPaint.ARROW_HEAD, at, dir.angle(), Vector2.ONE * px * 1.25, Color(0.02, 0.03, 0.02, 0.8))
	InkPaint.stamp(_mark, InkPaint.ARROW_HEAD, at, dir.angle(), Vector2.ONE * px, Color(_tone(), (1.0 if near else 0.75) * pulse))


func _draw_top() -> void:
	if mode == Mode.SPLAT or data.lob_art == null:
		return
	var k := clampf(_t / maxf(secs, 0.01), 0.0, 1.0)
	var h := data.lob_height if mode != Mode.BACK else data.lob_height * 0.22
	if mode == Mode.FADE:
		k = 1.0
	var at := arc(from, to, h, k)
	var ahead := arc(from, to, h, minf(k + 0.02, 1.0)) - arc(from, to, h, minf(k + 0.02, 1.0) - 0.02)
	var grow := lerpf(0.75, 1.2, k) if mode != Mode.BACK else lerpf(1.2, 0.7, k)  # 다가올수록 크게, 입으로 갈수록 작게
	var w := data.lob_art_px * grow
	var hh := w * data.lob_art.get_height() / data.lob_art.get_width()
	_top.draw_set_transform(at, ahead.angle(), Vector2.ONE)
	_top.draw_texture_rect(data.lob_art, Rect2(-w * 0.78, -hh * 0.5, w, hh), false, Color(1, 1, 1, 1.0 - k if mode == Mode.FADE else 1.0))
	_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
