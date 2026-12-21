class_name GwBoltLayer
extends Node2D
## 광개토 낙뢰 하늘 줄기 (12-21 사용자 '너무 네모나고 위아래 끝이 퀄이 떨어짐'): FxLayer의 꺾인 번개(마디마다 네모 붓 그림)와
## 같은 네 겹(먹 그림자·번진 빛·붓 몸·흰 심)·같은 색·같은 굵기 값으로, 마디를 둥글게 이은 붓 획 하나로 그린다.
## 위아래 끝은 붓끝처럼 가늘게 빠진다. 위 → 아래로 그어지고 (draw초), 뒤로 꼬리(위)부터 마르며 부푼다.
## 낙뢰 줄기 전부를 겹마다 삼각형 묶음 하나로 (그리기 호출 = 겹 수, 줄기 수와 무관). FxLayer의 자식 (같은 좌표).

const NAME := &"GwBoltLayer"
const INK := Color(0.05, 0.04, 0.03, 1.0)
## 마르며 꼬리(위)에서 갉아 먹는 몫.
const DRY_SHARE := 0.6
## 붓끝: 위 끝은 이 몫 길이 동안 TIP_TOP → 1, 아래 끝은 TIP_LEN 동안 1 → TIP_BOTTOM.
const TIP_LEN := 0.1
const TIP_TOP := 0.15
const TIP_BOTTOM := 0.3
## 꺾인 마디 모서리만 조금 깎는다 (Chaikin 한 번, 깎는 몫 CUT — 번개 지그재그는 남게).
const SMOOTH := 1
const CUT := 0.18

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
	var sm := smooth(pts, SMOOTH)
	var rec := {"pts": sm, "len": _lengths(sm), "w": w, "color": color, "a": a, "sh": sh, "shw": shw,
		"draw": maxf(draw, 0.001), "life": maxf(life, 0.01), "grow": grow, "t": 0.0}
	_items.append(rec)
	queue_redraw()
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
	# 겹마다 모든 줄기를 한 묶음으로: 먹 그림자 · 번진 빛 · 붓 몸 · 흰 붓 심 (FxLayer "bolt"와 같은 차례·폭)
	var layers := [[InkPaint.EDGE, "sh"], [InkPaint.STREAK, "glow"], [InkPaint.EDGE, "body"], [InkPaint.STREAK, "core"]]
	for L in layers:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		for it in _items:
			var lk := look(it)
			var w := float(it["w"]) * float(lk[4])
			var c: Color = lk[2]
			var ba := float(lk[3])
			var width := 0.0
			var col := Color()
			match L[1]:
				"sh":
					var sh: Color = it["sh"]
					if sh.a <= 0.0:
						continue
					width = w * body_w * 2.2 * float(it["shw"])
					col = Color(sh, sh.a * ba)
				"glow":
					width = w * glow_w * 1.6
					col = Color(c, ba * glow_a)
				"body":
					width = w * body_w * 2.2
					col = Color(c, ba)
				"core":
					width = w * core_w * 2.4
					col = Color(1, 1, 1, ba)
			_strip(pts, cols, uvs, it, float(lk[0]), float(lk[1]), width, col, L[0] == InkPaint.STREAK)
		if pts.is_empty():
			continue
		var idx := PackedInt32Array()
		idx.resize(pts.size())
		for i in idx.size():
			idx[i] = i
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
			PackedFloat32Array(), (L[0] as Texture2D).get_rid())


## 줄기 it의 s0~s1 몫을 붓끝 굵기로 삼각형 띠로 넣는다. streak = 빛·심 그림(가운데 몸 부분만 u로).
static func _strip(pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array, it: Dictionary,
		s0: float, s1: float, width: float, col: Color, streak: bool) -> void:
	if col.a <= 0.0 or width <= 0.0 or s1 - s0 <= 0.0005:
		return
	var src: PackedVector2Array = it["pts"]
	var lens: PackedFloat32Array = it["len"]
	var total := lens[lens.size() - 1]
	if total <= 0.0:
		return
	# 보이는 마디 점과 그 점의 전체 몫
	var vp := PackedVector2Array()
	var vs := PackedFloat32Array()
	var a := s0 * total
	var b := s1 * total
	vp.append(_at(src, lens, a))
	vs.append(s0)
	for i in range(1, src.size() - 1):
		if lens[i] > a and lens[i] < b:
			vp.append(src[i])
			vs.append(lens[i] / total)
	vp.append(_at(src, lens, b))
	vs.append(s1)
	var prev_l := Vector2.ZERO
	var prev_r := Vector2.ZERO
	var prev_u := 0.0
	for i in vp.size():
		var dir := (vp[mini(i + 1, vp.size() - 1)] - vp[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-dir.y, dir.x)
		var hw := width * 0.5 * tip(vs[i])
		var l := vp[i] + n * hw
		var r := vp[i] - n * hw
		var u := lerpf(0.12, 0.45, vs[i]) if streak else vs[i]
		if i > 0:
			pts.append_array(PackedVector2Array([prev_l, prev_r, r, prev_l, r, l]))
			uvs.append_array(PackedVector2Array([Vector2(prev_u, 0), Vector2(prev_u, 1), Vector2(u, 1),
				Vector2(prev_u, 0), Vector2(u, 1), Vector2(u, 0)]))
			for k in 6:
				cols.append(col)
		prev_l = l
		prev_r = r
		prev_u = u


## 붓끝 굵기 배율 (s = 위 0 → 아래 1). 순수 (시험).
static func tip(s: float) -> float:
	var top := lerpf(TIP_TOP, 1.0, smoothstep(0.0, TIP_LEN, s))
	var bottom := lerpf(TIP_BOTTOM, 1.0, smoothstep(1.0, 1.0 - TIP_LEN, s))
	return top * bottom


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
