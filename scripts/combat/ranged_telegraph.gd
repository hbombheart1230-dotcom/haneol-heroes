class_name RangedTelegraph
extends RefCounted
## 원거리(사격) 예고 그리기 (EnemyArt가 부른다): 가늘고 날렵한 인주 획(양 끝이 가늘어지는 Ink.stroke)은 그대로 두고
## 바닥에서 뜨게만 한다 — 불투명하게, 아주 얇은 먹 그림자와 밝은 속심, 쏘기 직전 팽팽해졌다 번쩍.
## 붓 획 그림(RangedTelegraphData.brush_art, 근접 예고 테와 같은 ink_edge)이 있으면 획마다 마른 붓 토막 띠: 굵기가 출렁이고
## 군데군데 끊긴다 (근접 예고 붓 테와 같은 값 TelegraphStyleData, 곧은 도형 선 대신 — 그림 검사 12-02). 모두 한 그림이라 묶음 하나 그대로.
## 모양(RangedTelegraphData.style): 0 또렷한 획 / 1 쏘는 쪽에서 과녁으로 그어지는 획 / 2 또렷한 획 + 맞는 폭을 끝에만.
## 수치는 RangedTelegraphData. c는 적과 같은 좌표계. 화면 밖 사수는 획이 화면 가장자리에서 들어오는 것으로 충분하다.


static var _one := InkBatch.new()
const MAX_SEGS := 24


## 적 하나의 예고를 c에 (InkBatch 하나 = 그리기 호출 하나). 전장 층(RangedTelegraphLayer)이 맡으면 그쪽이 모아 그린다.
static func draw(e: Enemy, c: CanvasItem, k: float, flash: bool) -> void:
	paint(e, _one, Vector2.ZERO, k, flash, 1)
	_one.flush(c, art())


## 묶음을 그릴 그림 (flush(canvas, art())). 비면 도형 획.
static func art() -> Texture2D:
	return RangedTelegraphData.default().brush_art


## 예고 획을 b에 모은다. at = 그릴 층에서 사수 자리, crowd = 지금 한꺼번에 예고 중인 사수 수 (VolleyFeelData 붐빔 모양).
static func paint(e: Enemy, b: InkBatch, at: Vector2, k: float, flash: bool, crowd: int) -> void:
	var busy := crowd >= VolleyFeelData.default().crowd_from
	for dir in SmartMoves.shot_dirs(e.attack):  # 부채 화살: 발마다 한 줄 (한 묶음이라 그리기 호출 그대로)
		_paint_one(e, b, at, k, flash, busy, dir)


static func _paint_one(e: Enemy, b: InkBatch, at: Vector2, k: float, flash: bool, busy: bool, dir: Vector2) -> void:
	var a := e.attack
	var d := RangedTelegraphData.default()
	var v := VolleyFeelData.default()
	var wm := v.crowd_width_mult if busy else 1.0
	var am := v.crowd_alpha_mult if busy else 1.0
	var sm := v.crowd_shadow_mult if busy else 1.0
	var full := a.data.projectile_range
	var len := full
	if d.style == 1:  # 처음 draw_part 동안 쏘는 쪽에서 과녁 쪽으로 그어진다 (예고 시간은 그대로)
		len = full * (1.0 - pow(1.0 - clampf(k / d.draw_part, 0.0, 1.0), 2.0))
	var w := lerpf(d.width_from, d.width_to, k)
	if d.style == 1 and k >= d.tense_from:  # 팽팽: 더 가늘고 곧게
		w = d.tense_width
	wm *= TelegraphStyleData.stage_line_mult  # 가는 획이 묻히는 전장
	w *= wm
	var end := dir * len
	var fm := RangedTelegraphData.floor_shadow_mult  # 밝은 바닥(초충도)은 먹 그림자를 진하게 (라)
	var shadow := Color(Ink.INK, minf(d.shadow_alpha * sm * fm, 1.0))
	var seal := TelegraphStyleData.default().seal()  # 그림새에 따라 쨍한/탁한 인주 (근접 예고와 한 식구)
	var main := Color(seal.lightened(0.45), 1.0) if flash else Color(seal, lerpf(d.alpha_from, d.alpha_to, k) * am)
	var seed := float(e.get_instance_id() % 997)  # 사수마다 끊김 자리가 다르게, 프레임마다는 같게
	var gaps := TelegraphStyleData.default().gap_rate * d.brush_gap_mult * (0.3 if flash else 1.0)
	if d.style == 2:  # 실제 맞는 폭: 과녁 쪽 끝 가까이에만 옅게 (끝이 가늘어지는 획 모양 그대로)
		_line(b, d, seed, gaps, at + dir * full * (1.0 - d.hit_tail), at + dir * full, a.data.projectile_radius * 2.0,
			Color(seal, d.hit_alpha * k * am))
	if d.band_alpha > 0.0:  # 실제 맞는 폭 띠 (가는 선 옆도 맞는다 — 같은 묶음이라 그리기 호출 그대로)
		_line(b, d, seed, 0.0, at, at + end, (a.data.projectile_radius + d.band_hero_radius) * 2.0, Color(seal, d.band_alpha * k * am), true)
	_line(b, d, seed, gaps, at + dir * 4.0, at + end + dir * 4.0, w + d.shadow_extra * sm * fm, shadow)
	_line(b, d, seed, gaps, at, at + end, w, main)
	_line(b, d, seed, 0.0, at, at + end, d.core_width * wm, Color(Ink.PAPER, d.core_alpha * am * (1.5 if flash else 1.0)))


## 획 하나: 그림이 있으면 a→z 마른 붓 토막 띠 (근접 붓 테 TelegraphPaint._ribbon과 같은 출렁임·끝 가늘어짐, gaps 비율만큼 끊김),
## 없으면 예전 도형 획. 토막은 사수 쪽에서 brush_seg_px 간격으로 고정 (그어지며 길어져도 끊김 자리가 그대로, 검토 2bab6fbd),
## 많아야 MAX_SEGS개 (사수 여럿이 함께 겨눠도 스크립트 시간이 작게). 그림 가로 좌표는 사수에서의 거리 / (간격 × MAX_SEGS).
static func _line(b: InkBatch, d: RangedTelegraphData, seed: float, gaps: float, a: Vector2, z: Vector2, w: float, col: Color, steady := false) -> void:
	if d.brush_art == null:
		b.stroke(a, z, w, col)
		return
	var len := a.distance_to(z)
	if len < 0.1:  # 그어지기 시작 (모양 1의 처음)
		return
	var st := TelegraphStyleData.default()
	var pitch := maxf(d.brush_seg_px, 1.0)
	var n := mini(ceili(len / pitch), MAX_SEGS)
	var span := pitch * MAX_SEGS
	var dir := (z - a) / len
	var nrm := dir.orthogonal()
	# 사수 여럿이면 여기가 프레임당 수 ms: 마디마다 배열을 새로 만들지 않고 획 하나치를 한 번에 채우고,
	# 이어지는 마디의 굵기는 앞 마디 끝 것을 그대로 쓴다 (그림은 같다).
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	pts.resize(n * 4)
	uvs.resize(n * 4)
	idx.resize(n * 6)
	var wide := w * d.brush_width_mult
	var base := b.points.size()
	var q := 0
	var h1 := 0.0
	var h1_of := -1  # h1이 어느 마디 끝(번호)의 값인지
	for j in n:
		if gaps > 0.0 and TelegraphPaint._wave(j, seed + 31.0, 0.33) < gaps:
			continue
		var s0 := j * pitch
		var s1 := minf((j + 1) * pitch, len)
		var h0 := wide * 0.5 if steady else (h1 if h1_of == j else _half(wide, s0 / len, j, seed, st))  # steady: 출렁·끝 가늘어짐 없이 (맞는 폭 띠)
		h1 = wide * 0.5 if steady else _half(wide, s1 / len, j + 1, seed, st)
		h1_of = j + 1
		var p0 := a + dir * s0
		var p1 := a + dir * s1
		var u0 := s0 / span
		var u1 := s1 / span
		var v := q * 4
		pts[v] = p0 - nrm * h0
		pts[v + 1] = p1 - nrm * h1
		pts[v + 2] = p1 + nrm * h1
		pts[v + 3] = p0 + nrm * h0
		uvs[v] = Vector2(u0, 0)
		uvs[v + 1] = Vector2(u1, 0)
		uvs[v + 2] = Vector2(u1, 1)
		uvs[v + 3] = Vector2(u0, 1)
		var t := q * 6
		var f := base + v
		idx[t] = f
		idx[t + 1] = f + 1
		idx[t + 2] = f + 2
		idx[t + 3] = f
		idx[t + 4] = f + 2
		idx[t + 5] = f + 3
		q += 1
	pts.resize(q * 4)
	uvs.resize(q * 4)
	idx.resize(q * 6)
	var cols := PackedColorArray()
	cols.resize(q * 4)
	cols.fill(col)
	b.points.append_array(pts)
	b.uvs.append_array(uvs)
	b.colors.append_array(cols)
	b.indices.append_array(idx)


## 마디 굵기의 반: 붓을 대고 떼는 끝은 가늘게, 가운데는 출렁 (TelegraphPaint._ribbon과 같은 식).
static func _half(w: float, t: float, i: int, seed: float, st: TelegraphStyleData) -> float:
	var taper := minf(1.0, minf(t, 1.0 - t) * 4.0 + 0.25)
	return w * taper * (1.0 - st.brush_jitter * 0.5 + st.brush_jitter * TelegraphPaint._wave(i, seed, 0.5)) * 0.5
