class_name BossFlagGuide
extends Node2D
## 멀리 군기 안내 (12-17 사용자 "와키 깃발 멀리있는거 안보임 … 훨씬 더 멀어야지"): 멀리 꽂은 군기(BossFlagFar)마다
## 군기 → 와키 끊긴 붓 줄, 군기가 화면 밖이면 화면 가장자리에 그쪽을 가리키는 붓 화살촉. 우두머리마다 하나, 군기가 다 꺾이면 걷힌다.
## 겉모습만 (그리기: 줄 마디 + 화살 하나씩). 시뮬에서는 만들지 않는다.

const META := &"boss_flag_guide"

var boss: Enemy
var d: BossFlagData
var flags: Array[WeakRef] = []
var _t := 0.0


## 우두머리 e가 멀리 군기 w를 꽂았다 (BossFlag.on_plant).
static func track(e: Enemy, w: Enemy) -> void:
	var g := ensure(e) if w else null
	if g:
		g.flags.append(weakref(w))


## 우두머리 e의 안내 (없으면 만든다). 필살 답 창이 열릴 때도 (BossPilsalAnswer, 곁에 꽂힌 군기에도 고리를 그리게 12-18).
static func ensure(e: Enemy) -> BossFlagGuide:
	if GameTime.clock.is_valid() or e == null or e.get_parent() == null:
		return null
	var g := MetaRef.live(e, META) as BossFlagGuide
	if g == null:
		g = BossFlagGuide.new()
		g.boss = e
		var f := BossFrame.of(e)
		g.d = f.flag if f and f.flag else BossFlagData.new()
		g.z_as_relative = false
		g.z_index = ShotTrailData.default().shot_z - 2  # 땅·몸 위, 탄 아래
		e.get_parent().add_child(g)
		e.set_meta(META, g)
	return g


## 지금 화면에 보이는 세계 사각 (캔버스 변환으로 — 카메라를 Feedback이 못 쥔 판에서도, 12-18 영상: 화살이 안 나오던 것).
func screen_rect() -> Rect2:
	if not is_inside_tree():
		return Rect2()
	var vp := get_viewport()
	return vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()


## 순수: 사각 r 안 from에서 to 쪽으로 나아가 r 가장자리에 닿는 점 (to가 안이면 to).
static func edge_point(r: Rect2, from: Vector2, to: Vector2) -> Vector2:
	if r.has_point(to):
		return to
	var dir := to - from
	var t := INF
	if dir.x > 0.0:
		t = minf(t, (r.end.x - from.x) / dir.x)
	elif dir.x < 0.0:
		t = minf(t, (r.position.x - from.x) / dir.x)
	if dir.y > 0.0:
		t = minf(t, (r.end.y - from.y) / dir.y)
	elif dir.y < 0.0:
		t = minf(t, (r.position.y - from.y) / dir.y)
	return from + dir * clampf(t, 0.0, 1.0)


func _live() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for w in flags:
		var f := w.get_ref() as Enemy
		if f and is_instance_valid(f) and f.health and not f.health.is_dead():
			out.append(f)
	return out


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() \
			or (_live().is_empty() and not BossPilsalAnswer.answering(boss)):
		if is_instance_valid(boss):
			boss.remove_meta(META)
		queue_free()
		return
	z_index = d.answer_z if BossPilsalAnswer.answering(boss) and d.answer_z > 0 else ShotTrailData.default().shot_z - 2  # 답 창엔 맞음 섬광(20) 위 (12-18 Codex)
	queue_redraw()


func _draw() -> void:
	var view := screen_rect().grow(-d.guide_inset)
	var pulse := 0.75 + 0.25 * sin(_t * TAU * d.guide_pulse)
	var answer := d.answer_ring > 0.0 and BossPilsalAnswer.answering(boss)
	var near := _nearest() if answer else null
	if answer:  # 답 창: 곁에 꽂힌 것까지 산 군기 모두 (BossFlag.live)
		for f in _answer_live():
			if f.health and not f.health.is_dead():
				BossFlagGuideLook.answer_mark(self, d, f.global_position - global_position, _t, pulse, f == near)
				if view.has_area() and not view.has_point(f.global_position):
					var ae := edge_point(view, view.get_center(), f.global_position) - global_position
					BossFlagGuideLook.answer_arrow(self, d, ae, (f.global_position - view.get_center()).angle(), pulse)
	for f in _live():
		var fp := f.global_position - global_position
		if d.guide_style > 0:  # 고를 두 안 (BossFlagGuideLook)
			BossFlagGuideLook.ground(self, d, fp, pulse)
			BossFlagGuideLook.tether(self, d, fp, boss.global_position - global_position, _t)
			if not answer and view.has_area() and not view.has_point(f.global_position):  # 답 창엔 한지빛 화살 하나만
				var at2 := edge_point(view, view.get_center(), f.global_position) - global_position
				BossFlagGuideLook.pointer(self, d, at2, (f.global_position - view.get_center()).angle(), pulse)
			continue
		_dash(f.global_position, boss.global_position)
		if d.guide_ring > 0.0:  # 줄 끝 = 군기: 숨쉬는 붓 고리 (Codex 12-17)
			var rr := d.guide_ring * (0.9 + 0.15 * pulse)
			InkPaint.stamp(self, InkPaint.BRUSH_RING, f.global_position - global_position, _t * 0.6, Vector2.ONE * rr * 2.3, d.guide_shadow)
			InkPaint.stamp(self, InkPaint.BRUSH_RING, f.global_position - global_position, _t * 0.6, Vector2.ONE * rr * 2.0, Color(d.guide_color, d.guide_color.a * pulse))
		if view.has_area() and not view.has_point(f.global_position):
			var at := edge_point(view, view.get_center(), f.global_position)
			var ang := (f.global_position - view.get_center()).angle()
			var sz := Vector2(d.guide_arrow, d.guide_arrow * 0.8)
			InkPaint.stamp(self, InkPaint.DOT, at - global_position, 0.0, sz * 1.5, d.guide_shadow)  # 먹 방울 바탕 (밝은 판에서도 읽히게)
			InkPaint.stamp(self, InkPaint.ARROW_HEAD, at - global_position, ang, sz * 1.25, d.guide_shadow)
			InkPaint.stamp(self, InkPaint.ARROW_HEAD, at - global_position, ang, sz, Color(d.guide_color, d.guide_color.a * pulse))


## 영웅에게 가장 가까운 산 군기.
## 답 창에 표식을 받을 것: 산 군기 + (답 데이터 mark_targets면) 답 물체 (시마즈 북 신호수 12-18).
func _answer_live() -> Array[Enemy]:
	var out := BossFlag.live(boss)
	var pd := BossPilsalAnswer.data_of(boss)
	if pd and pd.mark_targets:
		for w: Variant in boss.get_meta(BossPilsalAnswer.TARGETS, []):
			if is_instance_valid(w) and not out.has(w):
				out.append(w as Enemy)
	return out


func _nearest() -> Enemy:
	var p := MetaRef.valid(boss.target) as Node2D  # 우두머리가 노리는 영웅
	if p == null:
		return null
	var best: Enemy = null
	for f in _answer_live():
		if f.health == null or f.health.is_dead():
			continue
		if best == null or f.global_position.distance_squared_to(p.global_position) < best.global_position.distance_squared_to(p.global_position):
			best = f
	return best


## 끊긴 붓 줄 (그림자 위 한지빛).
func _dash(a: Vector2, b: Vector2) -> void:
	var len := a.distance_to(b)
	if len < 1.0:
		return
	var dir := (b - a) / len
	var s := 0.0
	while s < len:
		var e := minf(s + d.guide_dash, len)
		var p0 := a + dir * s - global_position
		var p1 := a + dir * e - global_position
		InkPaint.along(self, InkPaint.STROKE, p0, p1, d.guide_thick * 1.7, d.guide_shadow)
		InkPaint.along(self, InkPaint.STROKE, p0, p1, d.guide_thick, d.guide_color)
		s += d.guide_dash + d.guide_gap
