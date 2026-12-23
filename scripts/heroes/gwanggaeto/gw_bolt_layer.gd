class_name GwBoltLayer
extends Node2D
## 광개토 낙뢰 하늘 줄기 (12-21 사용자 '너무 네모나고 위아래 끝이 퀄이 떨어짐'): FxLayer의 꺾인 번개(마디마다 네모 붓 그림)와
## 같은 네 겹(먹 그림자·번진 빛·붓 몸·흰 심)·같은 색·같은 굵기 값으로, 마디를 둥글게 이은 붓 획 하나로 그린다.
## 위아래 끝은 붓끝처럼 가늘게 빠진다. 위 → 아래로 그어지고 (draw초), 뒤로 꼬리(위)부터 마르며 부푼다.
## 낙뢰 줄기 전부를 겹마다 삼각형 묶음 하나로 (그리기 호출 = 겹 수, 줄기 수와 무관). FxLayer의 자식 (같은 좌표).
## 번개 = 갈라지는 획 (사임당 해부 12-21 점검표): 꺾일 때마다 굵기가 바뀌고 (변동 ≥ 0.5), 위가 굵고 아래로 가늘며,
## 잔가지 1~2 (앞머리가 그 마디에 닿을 때 갈라져 나온다), 흰 빛 심은 가늘게 (명도 3단: 먹 뼈대 · 노랑 · 빛 조금).

const NAME := &"GwBoltLayer"
const INK := Color(0.05, 0.04, 0.03, 1.0)
## 마르며 꼬리(위)에서 갉아 먹는 몫.
const DRY_SHARE := 0.6
## 붓끝: 위 끝은 이 몫 길이 동안 TIP_TOP → 1, 아래 끝은 TIP_LEN 동안 1 → TIP_BOTTOM.
const TIP_LEN := 0.1
const TIP_TOP := 0.15
const TIP_BOTTOM := 0.3
## 꺾인 마디 모서리만 조금 깎는다 (Chaikin 한 번, 깎는 몫 CUT — 번개 지그재그는 남게).
const SMOOTH := 0
const CUT := 0.18
## 꺾이는 점마다 굵기 배율 범위, 위 → 아래로 가늘어지는 끝 배율.
const KINK_MIN := 0.45
const DOWN_K := 0.5
## 날카롭게 (12-21 사용자 '다듬어 날카롭게 진짜 번개처럼'): 큰 꺾임 수, 꺾임 폭 배율, 굵기 강약 (굵은 마디 · 가는 마디 번갈아).
const BENDS := Vector2i(4, 6)
const BEND_AMP := 2.4
## 굵기 1.2배 (12-21 사용자 21 폰 '굵기 1.2배', 먹 줄무늬 GRAIN_W는 굵기 비율이라 같이 굵어짐). 꺾임은 더 많고 크게 (각지게).
const WIDTH_K := 1.2
const THICK := Vector2(0.85, 1.0)
const THIN := Vector2(0.3, 0.42)
## 먹 뼈대 진하기 하한 (줄기 진하기가 낮아도 먹은 남는다), 흰 심은 꺾이는 점 둘레 이 몫만.
const INK_FLOOR := 0.85
## 금빛 붓 몸 진하기 하한 (4단계 모습이 줄기를 옅게 해도 먹만 남아 그림자 띠로 보이지 않게, 빛 번짐은 그대로 옅다).
const BODY_FLOOR := 0.75
const CORE_SPAN := 0.035
## 잔가지: 수, 길이(줄기 길이 몫), 굵기 배율, 벌어지는 각(도), 그어지는 시간 몫.
const BRANCHES := Vector2i(1, 2)
const BRANCH_LEN := Vector2(0.15, 0.25)
const BRANCH_W := Vector2(0.2, 0.35)
const BRANCH_DEG := Vector2(28.0, 50.0)
const BRANCH_DRAW := 0.5
## 흰 빛 심: 굵기·진하기 배율 (FxLayer 번개보다 가늘고 옅게 — 빛은 조금만).
## 흰 심 대신 먹 줄무늬 (12-21 사용자 '흰 줄보다 검은 줄무늬'): 금 획 안쪽에 짙은 먹 결 한 줄. false면 흰 심(꺾임에만).
const INK_GRAIN := true
const GRAIN_W := 0.8
const GRAIN_A := 0.8
const GRAIN_SPAN := Vector2(0.06, 0.94)
const CORE_W := 0.55
const CORE_A := 0.7

var _items: Array[Dictionary] = []
var _drawn := false


## fx(FxLayer)에 붙은 줄기 층 (없으면 만든다).
static func of(fx: Node) -> GwBoltLayer:
	if fx == null:
		return null
	var l := fx.get_node_or_null(NodePath(NAME)) as GwBoltLayer
	if l == null:
		l = GwBoltLayer.new()
		l.name = NAME
		fx.add_child(l)
	return l


## 줄기 하나: pts = 위 → 아래 꺾은선, w·color·a·sh·shw = FxLayer.add_bolt 값, draw = 그어지는 초, life = 마르는 초, grow = 마를 때 부풂.
func add(pts: PackedVector2Array, w: float, color: Color, a: float, sh: Color, shw: float, draw: float, life: float,
		grow: float) -> Dictionary:
	pts = bends(pts)
	w *= WIDTH_K
	var kinks := PackedFloat32Array()
	var thick := VfxRng.f() < 0.7  # 굵은 마디 · 가는 마디 번갈아 (1.0 → 0.4 → 0.85 → 0.3 식)
	for i in pts.size():
		kinks.append(VfxRng.range_f(THICK.x, THICK.y) if thick else VfxRng.range_f(THIN.x, THIN.y))
		thick = not thick
	var rec := _rec(pts, kinks, w, color, a, sh, shw, draw, life, grow, 0.0)
	var n := VfxRng.range_i(BRANCHES.x, BRANCHES.y) if pts.size() > 3 else 0
	var lens: PackedFloat32Array = rec["len"]
	var total := lens[lens.size() - 1]
	for b in n:  # 잔가지: 꺾인 점에서 짧고 가늘게, 한 번 꺾여 뻗는다
		var k := VfxRng.range_i(1, pts.size() - 2)
		var down := (pts[k + 1] - pts[k]).normalized()
		var sgn := 1.0 if VfxRng.f() < 0.5 else -1.0
		var dir := down.rotated(deg_to_rad(VfxRng.range_f(BRANCH_DEG.x, BRANCH_DEG.y)) * sgn)
		var length := total * VfxRng.range_f(BRANCH_LEN.x, BRANCH_LEN.y)
		var mid := pts[k] + dir * length * 0.5
		var bp := PackedVector2Array([pts[k], mid, mid + dir.rotated(-0.5 * sgn) * length * 0.5])
		var sk := lens[k] / total if total > 0.0 else 0.0
		var at := draw * (1.0 - sqrt(maxf(1.0 - sk, 0.0)))  # 줄기 앞머리(1-(1-k)²)가 그 점에 닿는 때
		_rec(bp, PackedFloat32Array([1.0, 0.7, 0.4]), w * VfxRng.range_f(BRANCH_W.x, BRANCH_W.y), color, a, sh, shw,
			draw * BRANCH_DRAW, maxf(life - at, 0.05), grow, -at)
	queue_redraw()
	return rec


func _rec(pts: PackedVector2Array, kinks: PackedFloat32Array, w: float, color: Color, a: float, sh: Color, shw: float,
		draw: float, life: float, grow: float, t: float) -> Dictionary:
	var sm := smooth(pts, SMOOTH)
	var lens := _lengths(sm)
	var ks := PackedFloat32Array()
	for i in sm.size():
		ks.append(lens[i] / lens[lens.size() - 1] if lens[lens.size() - 1] > 0.0 else 0.0)
	var rec := {"pts": sm, "len": lens, "at": ks, "kinks": kinks, "ks": ks if ks.size() == kinks.size() else PackedFloat32Array(), "w": w, "color": color, "a": a, "sh": sh, "shw": shw,
		"draw": maxf(draw, 0.001), "life": maxf(life, 0.01), "grow": grow, "t": t}
	var thick := PackedFloat32Array()  # 마디마다 굵기 배율: 안 변하니 한 번만 (12-23 틀마다 네 겹 × 마디로 다시 셈하던 것)
	for v in ks:
		thick.append(tip(v) * profile(rec, v))
	rec["thick"] = thick
	_items.append(rec)
	return rec


func count() -> int:
	return _items.size()


func _process(delta: float) -> void:
	step(delta)
	if not _items.is_empty() or _drawn:
		queue_redraw()


func step(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		var it := _items[i]
		it["t"] = float(it["t"]) + delta
		if float(it["t"]) >= float(it["draw"]) + float(it["life"]):
			_items.remove_at(i)


## 지금 모습: [보이는 시작 몫, 끝 몫, 색, 진하기, 굵기 배율].
static func look(it: Dictionary) -> Array:
	var t := float(it["t"])
	var draw := float(it["draw"])
	var base: Color = it["color"]
	var a := float(it["a"])
	if t < 0.0:  # 잔가지: 아직 줄기 앞머리가 닿지 않음
		return [0.0, 0.0, base, 0.0, 1.0]
	if t < draw:  # 그어짐: 먹 → 제 색, 닿을 때 가장 진하게
		var e := StrokeReveal.ease_out(t / draw)
		return [0.0, e, Color(INK.lerp(base, e), base.a), a * lerpf(0.6, 1.0, e), 1.0]
	var q := clampf((t - draw) / float(it["life"]), 0.0, 1.0)  # 마름: 꼬리부터 갉아지며 부풀고 옅어진다
	var thin := Feedback.feel_data().bolt_thin if Feedback.feel_data() else 0.0
	return [DRY_SHARE * q * q, 1.0, base, a * (1.0 - q),
		lerpf(1.0, float(it["grow"]), StrokeReveal.ease_out(q)) * (1.0 - q * thin)]


func _draw() -> void:
	_drawn = not _items.is_empty()
	if _items.is_empty():
		return
	var st := Feedback.feel_data()
	var body_w := st.bolt_body_width if st else 0.5
	var glow_w := st.bolt_glow_width if st else 1.0
	var glow_a := st.bolt_glow_alpha if st else 0.4
	var core_w := st.bolt_core_width if st else 0.2
	# 겹마다 모든 줄기를 한 묶음으로: 먹 그림자 · 번진 빛 · 붓 몸 · 흰 붓 심 (FxLayer "bolt"와 같은 차례·폭).
	# 앞의 세 겹은 굵기·색만 다르므로 줄기의 자리(_spine)는 한 번만 셈한다.
	for b in _bufs:
		b.clear()
	for it in _items:
		var lk := look(it)
		var w := float(it["w"]) * float(lk[4])
		var c: Color = lk[2]
		var ba := float(lk[3])
		var base_a := float(it["a"])
		var s0 := float(lk[0])
		var s1 := float(lk[1])
		if _spine(it, s0, s1):
			var sh: Color = it["sh"]
			if sh.a > 0.0:  # 먹 뼈대는 줄기 진하기가 낮아도 남는다 (마르는 몫만 따른다)
				_emit(_bufs[0], w * body_w * 2.2 * float(it["shw"]),
					Color(sh, sh.a * (ba / base_a * maxf(base_a, INK_FLOOR) if base_a > 0.0 else 0.0)), false)
			_emit(_bufs[1], w * glow_w * 1.6, Color(c, ba * glow_a), true)
			_emit(_bufs[2], w * body_w * 2.2, Color(c, ba / base_a * maxf(base_a, BODY_FLOOR) if base_a > 0.0 else 0.0), false)
		var width := w * core_w * 2.4 * (GRAIN_W if INK_GRAIN else CORE_W)
		if INK_GRAIN:  # 먹 줄무늬: 금 획 안쪽으로 줄기 끝까지 (붓끝에서는 빠진다)
			if _spine(it, maxf(s0, GRAIN_SPAN.x), minf(s1, GRAIN_SPAN.y)):
				_emit(_bufs[3], width, Color(INK, ba * GRAIN_A), true)
			continue
		var ks: PackedFloat32Array = it["ks"]
		for j in range(1, ks.size() - 1):  # 흰 심은 꺾이는 점에만 끊어서
			if _spine(it, maxf(s0, ks[j] - CORE_SPAN), minf(s1, ks[j] + CORE_SPAN)):
				_emit(_bufs[3], width, Color(1, 1, 1, ba * CORE_A), true)
	for i in _bufs.size():
		var b := _bufs[i]
		if not b.idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), b.idx, b.pts, b.cols, b.uvs, PackedInt32Array(),
				PackedFloat32Array(), (InkPaint.EDGE if i % 2 == 0 else InkPaint.STREAK).get_rid())


## 한 겹에 모으는 띠 (마디마다 왼·오른 두 점).
class Buf:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()

	func clear() -> void:
		pts.clear()
		cols.clear()
		uvs.clear()
		idx.clear()


var _bufs: Array[Buf] = [Buf.new(), Buf.new(), Buf.new(), Buf.new()]
var _sp := PackedVector2Array()  # 보이는 마디 자리
var _sn := PackedVector2Array()  # 그 자리의 옆 방향 × 굵기 배율 × 0.5
var _ss := PackedFloat32Array()  # 그 자리의 전체 몫


## 줄기 it의 s0~s1 몫의 자리를 _sp·_sn·_ss에 채운다. 반환: 보이는 것이 있는지.
func _spine(it: Dictionary, s0: float, s1: float) -> bool:
	if s1 - s0 <= 0.0005:
		return false
	var src: PackedVector2Array = it["pts"]
	var lens: PackedFloat32Array = it["len"]
	var total := lens[lens.size() - 1]
	if total <= 0.0:
		return false
	var at: PackedFloat32Array = it["at"]
	var thick: PackedFloat32Array = it["thick"]
	_sp.clear()
	_sn.clear()
	_ss.clear()
	var a := s0 * total
	var b := s1 * total
	var tk := PackedFloat32Array([tip(s0) * profile(it, s0)])
	_sp.append(_at(src, lens, a))
	_ss.append(s0)
	for i in range(1, src.size() - 1):
		if lens[i] > a and lens[i] < b:
			_sp.append(src[i])
			_ss.append(at[i])
			tk.append(thick[i])
	_sp.append(_at(src, lens, b))
	_ss.append(s1)
	tk.append(tip(s1) * profile(it, s1))
	var last := _sp.size() - 1
	for i in last + 1:
		_sn.append((_sp[mini(i + 1, last)] - _sp[maxi(i - 1, 0)]).normalized().orthogonal() * (-0.5 * tk[i]))
	return true


## _spine의 자리를 굵기 width·색 col인 띠로 b에 넣는다. streak = 빛·심 그림(가운데 몸 부분만 u로).
func _emit(b: Buf, width: float, col: Color, streak: bool) -> void:
	if col.a <= 0.0 or width <= 0.0:
		return
	var v := b.pts.size()
	for i in _sp.size():
		var p := _sp[i]
		var n := _sn[i] * width
		var u := lerpf(0.12, 0.45, _ss[i]) if streak else _ss[i]
		b.pts.append(p + n)
		b.pts.append(p - n)
		b.uvs.append(Vector2(u, 0))
		b.uvs.append(Vector2(u, 1))
		b.cols.append(col)
		b.cols.append(col)
		if i > 0:
			b.idx.append_array(InkBatch.ribbon_idx(v))
			v += 2


## 붓끝 굵기 배율 (s = 위 0 → 아래 1). 순수 (시험).
static func tip(s: float) -> float:
	var top := lerpf(TIP_TOP, 1.0, smoothstep(0.0, TIP_LEN, s))
	var bottom := lerpf(TIP_BOTTOM, 1.0, smoothstep(1.0, 1.0 - TIP_LEN, s))
	return top * bottom


## 굵기 배율 (s = 위 0 → 아래 1): 꺾이는 점마다 바뀐 굵기를 잇고, 위가 굵고 아래로 가늘다. 순수 (시험).
static func profile(it: Dictionary, s: float) -> float:
	var k: PackedFloat32Array = it.get("kinks", PackedFloat32Array())
	var ks: PackedFloat32Array = it.get("ks", PackedFloat32Array())
	var v := 1.0
	if k.size() >= 2 and ks.size() == k.size():  # 꺾이는 점 자리(길이 몫)에 맞춰
		for j in range(1, ks.size()):
			if s <= ks[j] or j == ks.size() - 1:
				var span := ks[j] - ks[j - 1]
				v = lerpf(k[j - 1], k[j], clampf((s - ks[j - 1]) / span, 0.0, 1.0) if span > 0.0 else 0.0)
				break
	elif k.size() >= 2:
		var x := clampf(s, 0.0, 1.0) * (k.size() - 1)
		var i := mini(floori(x), k.size() - 2)
		v = lerpf(k[i], k[i + 1], x - i)
	return v * lerpf(1.0, DOWN_K, s)


## 큰 꺾임 3~5개로 다시 꺾는다: 양 끝 그대로, 꺾임은 좌우 번갈아·간격 들쭉날쭉, 폭은 받은 꺾은선의 가장 큰 벗어남 × BEND_AMP.
static func bends(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 4:
		return pts
	var a := pts[0]
	var b := pts[pts.size() - 1]
	var side := (b - a).orthogonal().normalized()
	var amp := 0.0
	for i in range(1, pts.size() - 1):
		amp = maxf(amp, absf((pts[i] - a).dot(side)))
	amp = maxf(amp, a.distance_to(b) * 0.03) * BEND_AMP
	var n := VfxRng.range_i(BENDS.x, BENDS.y)
	var sgn := 1.0 if VfxRng.f() < 0.5 else -1.0
	var out := PackedVector2Array([a])
	for j in range(1, n + 1):
		var t := (j + VfxRng.range_f(-0.3, 0.3)) / (n + 1.0)
		out.append(a.lerp(b, t) + side * sgn * amp * VfxRng.range_f(0.55, 1.0))
		sgn = -sgn
	out.append(b)
	return out


## 꺾은선을 Chaikin으로 둥글게 (끝점은 그대로). 순수 (시험).
static func smooth(pts: PackedVector2Array, times: int) -> PackedVector2Array:
	var p := pts
	for _k in times:
		if p.size() < 3:
			return p
		var q := PackedVector2Array([p[0]])
		for i in range(p.size() - 1):
			q.append(p[i].lerp(p[i + 1], CUT))
			q.append(p[i].lerp(p[i + 1], 1.0 - CUT))
		q.append(p[p.size() - 1])
		p = q
	return p


static func _lengths(p: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		out.append(out[i - 1] + p[i].distance_to(p[i - 1]))
	return out


static func _at(p: PackedVector2Array, lens: PackedFloat32Array, d: float) -> Vector2:
	for i in range(1, p.size()):
		if lens[i] >= d:
			var l := lens[i] - lens[i - 1]
			return p[i - 1].lerp(p[i], (d - lens[i - 1]) / l if l > 0.0 else 0.0)
	return p[p.size() - 1]
