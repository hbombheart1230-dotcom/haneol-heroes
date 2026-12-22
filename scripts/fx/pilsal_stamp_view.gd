class_name PilsalStampView
extends Node2D
## 묵포공 두루마리·낙관 그림 (12-22, PilsalStampAnswer): 닫힌 두루마리 → 밟으면 큰 먹 낙관이 찍히며 펴짐 (Codex image_gen 제 그림 둘),
## 공용 답 표식(한지빛 붓 고리·화살), 도토리 예고(붉은 원 = 적 예고 그대로)와 떨어지는 도토리(있던 제 그림),
## 셋을 다 찍으면 두루마리마다 먹 덩굴이 우두머리로 뻗어 감김. 보라·금 없음.

const ACORN := preload("res://assets/vfx/enemy/mukpo_hero/acorn.png")
const SCROLL_PX := 150.0
const SLAM := 0.16  # 쾅 떨어지는 시간

var a: PilsalStampAnswer
var data: PilsalAnswerData
var spots := PackedVector2Array()
var _open: Array[float] = []  # 찍힌 뒤 지난 시간 (-1 = 닫힘)
var _drops: Array[Dictionary] = []
var _t := 0.0
var _bind_from := INF
var _bind_secs := 1.0
var _boss: WeakRef
var _end := -1.0
var _top: Node2D


static func make(ans: PilsalStampAnswer) -> PilsalStampView:
	var host := ans.boss.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var v := PilsalStampView.new()
	v.a = ans
	v.data = ans.data
	v.spots = ans.spots
	for i in ans.spots.size():
		v._open.append(-1.0)
	host.add_child(v)
	host.move_child(v, 0)
	v.global_position = Vector2.ZERO
	return v


func _ready() -> void:
	_top = Node2D.new()
	_top.z_as_relative = false
	_top.z_index = 17  # 어둠·범위 고리 위
	_top.draw.connect(_draw_top)
	add_child(_top)


func stamp(i: int) -> void:
	_open[i] = 0.0


func acorn(at: Vector2, secs: float, from: Vector2) -> void:
	_drops.append({"at": at, "secs": secs, "t": 0.0, "from": from})


func bind(e: Enemy, wait: float, secs: float) -> void:
	_boss = weakref(e)
	_bind_from = _t + wait
	_bind_secs = secs


func finish(won: bool) -> void:
	_end = 0.35 if won else 0.3  # 기꺾 글이 뜨기 전에 덩굴·두루마리를 먼저 걷는다 (12-22 메인: 글·덩굴·대장이 겹침)


func _process(delta: float) -> void:
	_t += delta
	for i in _open.size():
		if _open[i] >= 0.0:
			_open[i] += delta
	for d in _drops.duplicate():
		d["t"] += delta
		if d["t"] >= float(d["secs"]) + 0.2:
			_drops.erase(d)
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0:
			queue_free()
			return
	queue_redraw()
	_top.queue_redraw()


func _fade() -> float:
	return 1.0 if _end < 0.0 else clampf(_end / 0.3, 0.0, 1.0)


func _nearest() -> int:
	var p := MetaRef.valid(a.boss.target) as Player if a and is_instance_valid(a.boss) else null
	var best := -1
	for i in spots.size():
		if _open[i] < 0.0 and (best < 0 or p == null or p.global_position.distance_to(spots[i]) < p.global_position.distance_to(spots[best])):
			best = i
	return best


## 바닥 (영웅·적 몸 아래): 그늘·답 표식 고리·두루마리·도토리 예고 — 올라선 영웅이 늘 보이게.
func _draw() -> void:
	var f := _fade()
	var m := AnswerMark.DEFAULT
	var next := _nearest()
	for i in spots.size():
		var t := _open[i]
		InkPaint.wash(self, spots[i] + Vector2(0, 10), SCROLL_PX * 0.75, Color(0.03, 0.04, 0.03, 0.75 * f))
		if t < 0.0:
			var near := i == next
			var pulse := 0.85 + 0.15 * sin(_t * TAU * (2.6 if near else 1.5))
			var r := data.stamp_px * (1.45 if near else 1.2)
			InkPaint.stamp(self, InkPaint.BRUSH_RING, spots[i], _t * 0.4, Vector2.ONE * r * 2.5, Color(0.02, 0.03, 0.02, f))
			InkPaint.stamp(self, InkPaint.BRUSH_RING, spots[i], _t * 0.4, Vector2.ONE * r * 2.1, Color(m.color, (1.0 if near else 0.75) * pulse * f))
			_art(self, data.stamp_shut, spots[i], SCROLL_PX, f)
		elif t >= SLAM:
			_art(self, data.stamp_open, spots[i], SCROLL_PX * 1.25, f)
	for d in _drops:
		var k := clampf(float(d["t"]) / float(d["secs"]), 0.0, 1.0)
		if k < 1.0:
			TelegraphPaint.circle(self, d["at"], data.stamp_acorn_px, k, k > 0.85, true, true, 1.7, false)


## 몸 위: 다음 두루마리 화살 · 쾅 찍히는 순간(SLAM초)만 큰 낙관 · 떨어지는 도토리 · 옭는 덩굴.
func _draw_top() -> void:
	var f := _fade()
	var m := AnswerMark.DEFAULT
	var next := _nearest()
	for i in spots.size():
		var t := _open[i]
		if i == next:
			var pulse := 0.8 + 0.2 * sin(_t * TAU * 2.6)
			var at := spots[i] + Vector2(0, -SCROLL_PX * 0.62 - 26.0 - 12.0 * pulse)
			InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, PI * 0.5, Vector2.ONE * m.near_arrow * 1.2, Color(0.02, 0.03, 0.02, 0.8 * f))
			InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, PI * 0.5, Vector2.ONE * m.near_arrow, Color(m.color, pulse * f))
		elif t >= 0.0 and t < SLAM:  # 쾅: 크게 떨어져 눌리며 펴짐 (떨어지는 동안 옅어 영웅이 비침)
			var k := t / SLAM
			_art(_top, data.stamp_open, spots[i], SCROLL_PX * 1.25 * lerpf(2.0, 1.0, ease(k, 0.35)), f * lerpf(0.55, 0.25, k))
	for d in _drops:
		var k := clampf(float(d["t"]) / float(d["secs"]), 0.0, 1.0)
		if k < 1.0:
			var at := PilsalLobView.arc(d["from"], d["at"], 190.0, k)
			_top.draw_set_transform(at, float(d["t"]) * 9.0, Vector2.ONE)
			_top.draw_texture_rect(ACORN, Rect2(-24, -24, 48, 48), false)
			_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_bind(f)


func _art(c: CanvasItem, tex: Texture2D, at: Vector2, w: float, alpha: float) -> void:
	if tex:
		var h := w * tex.get_height() / tex.get_width()
		c.draw_texture_rect(tex, Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h)), false, Color(1, 1, 1, alpha))


## 먹 덩굴: 펴진 두루마리마다 한 획이 휘며 우두머리까지 뻗고, 닿으면 몸을 두 바퀴 감는다 (있던 붓 획 그림).
func _draw_bind(f: float) -> void:
	var e := _boss.get_ref() as Enemy if _boss else null
	if e == null or _t < _bind_from:
		return
	var k := clampf((_t - _bind_from) / maxf(_bind_secs, 0.01), 0.0, 1.0)
	var to := e.global_position + Vector2(0, -80)
	var ink := Color(0.04, 0.1, 0.05, 0.95 * f)
	for i in spots.size():
		var reach := clampf(k / 0.6, 0.0, 1.0)
		var bow := (to - spots[i]).orthogonal() * (0.22 if i % 2 == 0 else -0.22)
		var was := spots[i]
		for n in range(1, int(ceilf(12.0 * reach)) + 1):
			var u := minf(n / 12.0, reach)
			var at := spots[i].lerp(to, u) + bow * sin(u * PI)
			InkPaint.along(_top, InkPaint.STROKE, was, at, lerpf(26.0, 14.0, u), ink, 0.25)
			was = at
	var wrap := clampf((k - 0.6) / 0.4, 0.0, 1.0)
	for ring in 3:  # 몸을 감는 세 바퀴 (앞쪽 반만, 눌린 호)
		var part := clampf(wrap * 3.0 - ring, 0.0, 1.0)
		if part > 0.0:
			_top.draw_set_transform(Vector2(to.x, to.y + 40.0 - ring * 40.0), -0.12 + 0.12 * ring, Vector2(1.0, 0.34))
			InkPaint.arc(_top, Vector2.ZERO, 84.0 - ring * 8.0, PI, PI - PI * 1.12 * part, 24.0, ink, 8)
			_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
