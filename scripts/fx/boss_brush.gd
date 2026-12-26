class_name BossBrush
extends RefCounted
## 대장 원소 붓 (12-20 사용자 '바꿔'): 지금 그림(덩어리·깃발 터짐·갈고리)은 그대로 두고 나타나는 방식만 사임당식으로.
## 벌에 원소(EnemyFxSet.element)가 있을 때, 그림 조각을 StrokeReveal 칠함 값 "boss_brush"로 들여
## (0.24초 1-(1-k)², 먹 → 색 → 빛 차례) 그림 결(SkillVfxData.paint_sweep) 따라 앞끝이 달려가며 그어지게 한다.
## 띠(갈고리 줄)는 사임당 칼질 띠(SwingStripData: 붓끝 머리, 꼬리부터 마름). 그림만 — 판정·박자 그대로.

const KEY := "boss_brush"
## 결 부채 조각 수 (한 그림 = 삼각형 묶음 하나 = 그리기 호출 하나).
const SEGS := 40
## 부채 반지름: 정사각 그림의 모서리까지 덮게 (지름 × 0.5 × √2).
const REACH := 0.71
## 덜 칠해 둔 시작 끝이 메워지기 시작하는 진행 (1 = 다 그음).
const START_CLOSES := 0.7
## 바깥 결(터짐 고리)의 동심 고리 수.
const OUT_RINGS := 8

static var _pts := PackedVector2Array()
static var _uvs := PackedVector2Array()
static var _cols := PackedColorArray()
static var _idx := PackedInt32Array()
## 결마다 한 번만 만든 부채 (Vector4(바퀴, 섞기, 시작 몫, 조각 수) → Grain). 그림 자원 수만큼만 는다.
static var _grains: Dictionary = {}


## 부채 하나의 안 변하는 몫 (지름 1, 돌림 0): 꼭짓점·결 위 자리·세모. 틀마다 다시 셈하지 않는다 (12-23 세종 유성 끊김:
## 별 다섯이 겹치면 틀마다 꼭짓점 칠천 개를 새로 셈해 PC에서 8~10ms).
class Grain:
	var segs := 0
	var rings := 0
	var pts := PackedVector2Array()  # 고리 q마다 segs + 1개
	var u := PackedFloat32Array()  # 꼭짓점마다 결 위 자리 (_u)
	var idx := PackedInt32Array()  # 네모 (q × segs + j)마다 세모 둘
	var by_ring := false  # 바깥 결: u가 고리마다 하나

	func _init(p_segs: int, p_rings: int, span: float, mix: float, inner: float) -> void:
		segs = p_segs
		rings = p_rings
		by_ring = mix >= 1.0
		for q in rings + 1:
			var r := REACH * q / rings
			for j in segs + 1:
				var f := float(j) / segs
				pts.append(Vector2.from_angle(span * f) * r)
				u.append(BossBrush._u(mix, f, r, inner))
		var w := segs + 1
		for q in rings:
			for j in segs:
				var v := q * w + j
				idx.append_array(PackedInt32Array([v, v + w, v + w + 1, v, v + w + 1, v + 1]))

	## 앞끝이 아직 안 닿은 네모는 뺀 세모들.
	func reached(front: float) -> PackedInt32Array:
		var w := segs + 1
		if by_ring:
			var n := 0
			while n < rings and u[n * w] < front:
				n += 1
			return idx if n == rings else idx.slice(0, n * segs * 6)
		var out := PackedInt32Array()
		for q in rings:
			var n := 0
			while n < segs and u[q * w + n] < front:  # 한 고리에서 u는 둘레를 따라 커지기만 한다
				n += 1
			out.append_array(idx.slice(q * segs * 6, (q * segs + n) * 6))
		return out

	## 꼭짓점마다 색 (알파 = 앞끝이 지난 만큼). start > 0이면 둘레 결의 시작 쪽 이만큼은 덜 칠해 둔다 (ease 0 → 1로 다 칠해짐).
	func paint(out: PackedColorArray, col: Color, front: float, band: float, start: float = 0.0, ease: float = 1.0) -> void:
		if by_ring:
			var row := PackedColorArray()
			row.resize(segs + 1)
			for q in rings + 1:
				row.fill(Color(col.r, col.g, col.b, clampf((front - u[q * (segs + 1)]) / band, 0.0, 1.0)))
				out.append_array(row)
			return
		if start > 0.0 and ease < 1.0:
			for v in u:
				out.append(Color(col.r, col.g, col.b, clampf((front - v) / band, 0.0, 1.0) * lerpf(clampf(v / start, 0.0, 1.0), 1.0, ease)))
			return
		for v in u:
			out.append(Color(col.r, col.g, col.b, clampf((front - v) / band, 0.0, 1.0)))


static func _grain(segs: int, rings: int, span: float, mix: float, inner: float) -> Grain:
	var key := Vector4(span, mix, inner, segs)
	var g: Grain = _grains.get(key)
	if g == null:
		g = Grain.new(segs, rings, span, mix, inner)
		_grains[key] = g
	return g


## 이 벌의 그림을 붓으로 그리는가.
static func on(fx: EnemyFxSet) -> bool:
	return fx != null and fx.element_set() != null


## v(와 뒤따르는 겹)를 붓 칠함으로 들인다. 그대로 돌려준다.
static func adopt(v: SkillVfxData, fx: EnemyFxSet) -> SkillVfxData:
	if v == null or not on(fx):
		return v
	if not v.at_once:
		StrokeReveal.adopt(v, KEY)
	if v.stack:
		for l in v.stack.layers:
			if not l.at_once:
				StrokeReveal.adopt(l, KEY)
	return v


## 사본(boosted 등)도 원본처럼 (원본이 붓이면).
static func like(copy: SkillVfxData, src: SkillVfxData) -> void:
	if StrokeReveal.hero_of(src) == KEY:
		StrokeReveal.adopt(copy, KEY)


## 결 따라 그어지는 그림인가.
static func sweeps(d: SkillVfxData) -> bool:
	return d != null and d.paint_sweep > 0.0 and StrokeReveal.owns(d)


## 칠함 차례 세기 (적 효과 층 재질).
static func rank() -> float:
	return float((StrokeReveal.data().paint.get(KEY, {}) as Dictionary).get("rank", 0.6))


## 커지기 (붓이면 1.0 → grow, 아니면 그대로; 그림을 그대로 둔 것은 원래 크기).
static func grow_of(d: SkillVfxData, base: float) -> float:
	if StrokeReveal.hero_of(d) != KEY or d.has_meta(BossElementSet.KEEP_SIZE) or d.fit_uncapped:
		return base
	return float(StrokeReveal.paint_of(d).get("grow", base))


## 띠: 붓이면 사임당 칼질 띠로 그리고 true.
static func swing(dec: VfxDecals, v: SkillVfxData, a: Vector2, b: Vector2, w: float) -> bool:
	var fx_sw := _swing_of(v)
	if fx_sw == null or dec == null:
		return false
	dec.swing(v.strip_at(0.0), a, b, w, v.bright_for(0), fx_sw, v)
	return true


static var _swing: SwingStripData


static func _swing_of(v: SkillVfxData) -> SwingStripData:
	if v == null or StrokeReveal.hero_of(v) != KEY or (v.strip == null and v.strip_sheet == null):
		return null
	if _swing == null:
		_swing = load("res://data/vfx/element/boss_brush_swing.tres") as SwingStripData
	return _swing


## 띠 한 장을 이어진 그물로 (SwingStripData.joined): 토막 경계의 굵기·남음을 꼭짓점에 두어 사이가 이어진다. 남음은 셰이더에서
## 갉는 문턱이라 끝이 붓결로 풀린다. 원점 = 띠 시작, +x = 띠 방향. 꼬리는 뾰족하게 시작 (profile(0)).
static func ribbon(ci: RID, tex: Texture2D, length: float, k: float, w: float, sw: SwingStripData, t: float, seed: int, col: Color) -> void:
	var n := maxi(sw.slices, 1)
	var on := art_uv(tex)
	var pts := PackedVector2Array()  # _idx를 비워 쓰면 부채가 돌려준 간직한 세모(Grain.idx)까지 비워진다: 제 배열로
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n + 1:
		var u := float(i) / n
		var alpha := sw.slice_alpha(t, u, seed + i)
		var x := length * k * u
		var half := w * 0.5 * sw.profile(u * k) * lerpf(0.45, 1.0, alpha) * sw.head_cap(u)
		if StripTip.px > 0.0:  # 곁 모드: 띠 끝을 옅게
			alpha *= clampf((length - x) / StripTip.px, 0.0, 1.0)
		for s: float in [-1.0, 1.0]:
			pts.append(Vector2(x, half * s))
			uvs.append(on.position + on.size * Vector2(1.0 - k + k * u, 0.5 + 0.5 * s))
			cols.append(Color(col, alpha))
		if i < n:
			var q := i * 2
			idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	if k > 0.0:
		RenderingServer.canvas_item_add_triangle_array(ci, idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 그림이 텍스처에서 차지하는 자리 (0~1): 묶음 그림(AtlasTexture)은 제 칸만, 아니면 전부. RID로 바로 그릴 때.
static func art_uv(tex: Texture2D) -> Rect2:
	var at := tex as AtlasTexture
	if at == null or at.atlas == null or at.region.size.x <= 0.0 or at.region.size.y <= 0.0:
		return Rect2(0, 0, 1, 1)
	var whole := at.atlas.get_size()
	return Rect2(at.region.position / whole, at.region.size / whole)


## 결 부채로 그린다 (칠함 층 ci): 가운데 pos, 지름 size, 그림 돌림 rot, 진행 k(0~1, 칠함 곡선 지난 값).
## 결: 둘레(paint_sweep 바퀴, aim 또는 그림 +x에서 시작 — 초승달 한 끝 → 다른 끝) 또는 바깥(paint_out — 터짐 고리의 붓 튐은
## 가운데에서 바깥으로 그어진 것이라 끝이 밖으로 달려감, paint_from = 달리기 시작하는 반지름 몫). aim(라디안)이 있으면 둘레 결 시작.
## 앞끝(띠 band 몫)은 꼭짓점 알파가 낮아 먹만 보이고 (셰이더 reveal_paint 차례), 지난 자리는 색·빛까지 칠해진다.
static func fan(ci: RID, tex: Texture2D, d: SkillVfxData, pos: Vector2, size: float, rot: float, k: float, col: Color,
		aim: float = INF) -> void:
	if tex == null or size <= 0.0:
		return
	var band := float(StrokeReveal.paint_of(d).get("band", 0.15))
	var front := k * (1.0 + band)
	var out := d.paint_out
	# 덜 도는 대장 그림은 늘 그림의 각에 붙인다 (아무 각으로 돌려 놓은 조각은 겨눈 쪽에서 재면 그림 한가운데가 곧게 잘렸다)
	var by_art := out or aim == INF or (d.paint_sweep < 1.0 and StrokeReveal.hero_of(d) == KEY)
	var from := rot + deg_to_rad(d.decal_angle_deg) if by_art else aim
	if not out:
		from += d.paint_from * TAU
	var span := TAU if out else d.paint_sweep * TAU
	var mix := 1.0 if out else clampf(d.paint_spiral, 0.0, 1.0)  # 0 둘레, 1 바깥, 사이 = 나선
	var segs := SEGS if not out else 32
	var rings := OUT_RINGS if mix > 0.0 else 1
	var g := _grain(segs, rings, span, mix, d.paint_from)
	_idx = g.reached(front)
	if _idx.is_empty():
		return
	_pts = Transform2D(from, Vector2(size, size), 0.0, pos) * g.pts
	_uvs = Transform2D(from - rot, Vector2(0.5, 0.5)) * g.pts
	_cols.resize(0)
	# 한 바퀴 도는 고리의 시작 끝: 부채의 곧은 변이 그대로 보였다 (12-26 눈보라 고리) → 앞끝처럼 붓결로 풀고, 앞끝이 돌아와 닿을 때 다 칠한다.
	g.paint(_cols, col, front, band, float(StrokeReveal.paint_of(d).get("start", 0.0)), smoothstep(START_CLOSES, 1.0, k))
	RenderingServer.canvas_item_add_triangle_array(ci, _idx, _pts, _cols, _uvs,
		PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 결 위 자리 (0 = 먼저, 1 = 나중): 둘레면 각 몫 f, 바깥이면 반지름 몫 r(그림 지름 대비)이 inner → 0.5(그림 끝)로,
## 나선(mix 0~1)이면 둘을 섞음. 바깥(mix 1)에서 inner는 반지름 시작 몫, 둘레·나선에선 0부터.
static func _u(mix: float, f: float, r: float, inner: float) -> float:
	if mix >= 1.0:
		return clampf((r - inner) / maxf(0.5 - inner, 0.01), 0.0, 1.0)
	return lerpf(f, clampf(r / 0.5, 0.0, 1.0), mix)
