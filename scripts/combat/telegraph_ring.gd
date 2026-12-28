class_name TelegraphRing
extends RefCounted
## 속 빈 고리 예고 (충격파 EnemyAttackData.ring_inner > 0, 와키자카 칼바람 쓸기 — 메인 12-13 "고리는 안으로"):
## inner 안은 안전, inner~outer가 맞는 자리. 붓 그림만 (기본 도형 없음), 빨강은 적 예고 인주색 그대로 (TelegraphStyleData).
## 그리기 호출: 채움 1 (한지 밑칠 고리 + 안쪽 테에서 바깥으로 번지는 먹 고리를 삼각형 한 묶음, 번짐 결 그림 WASH),
## 테 1 (바깥·안쪽 붓 테를 한 묶음, 붓 획 그림 EDGE). 꽉 찬 원(TelegraphPaint.circle)은 채움 2 + 테 1.
## 모양(크기·번쩍임·바닥·적장 표시)이 같으면 묶음을 다시 쓴다 (TelegraphPaint와 같은 까닭: 매 프레임 만들면 스크립트 시간이 큼).
## 채움 번짐은 k(0~1)마다 달라 고리 점만 묶어 두고 색만 매 프레임 넣는다.

const SQUASH := TelegraphPaint.SQUASH  # 옛 눌림; 그리는 쪽은 TelegraphPaint.squash()
const CACHE_MAX := 64
static var _cache := {}


## center(적과 같은 좌표계)에 inner~outer 고리. k = 예고 진행 0~1.
static func ring(c: CanvasItem, center: Vector2, inner: float, outer: float, k: float, flash: bool, fill: bool, rim: bool, seed: float) -> void:
	if outer <= inner or outer <= 0.5:
		return
	var s := TelegraphStyleData.default()
	if fill:
		_fill(c, center, inner, outer, s, k, seed)
	if rim:
		_rim(c, center, inner, outer, s, flash, seed)


## 채움 한 묶음: 한지 밑칠 고리(inner~outer) 위에 먹 고리(inner~inner+(outer−inner)×번짐). 안쪽에서 바깥으로 번진다.
static func _fill(c: CanvasItem, center: Vector2, inner: float, outer: float, s: TelegraphStyleData, k: float, seed: float) -> void:
	var n := maxi(32, int(TAU * outer * 0.8 / s.seg_px))
	var mid := lerpf(inner, outer, clampf(TelegraphPaint._bleed(s, k), 0.0, 1.0))
	var paper := Color(Ink.PAPER, s.paper_under_alpha)
	var ink := Color(s.fill_color(), TelegraphPaint._ink_alpha(s, k))
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var w := Vector2(s.ring_wobble, s.ring_feather)
	_annulus(pts, cols, uvs, idx, inner, outer, outer, n, paper, w, seed)
	if mid > inner + 0.5:
		_annulus(pts, cols, uvs, idx, inner, mid, outer, n, ink, w, seed + 5.0)
	c.draw_set_transform(center, 0.0, Vector2.ONE)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), InkPaint.WASH_RECT.get_rid())
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 고리 한 겹 (r0~r1, 바닥 원근 납작) 삼각형을 묶음에 보탠다. 그림 좌표는 바깥 원(box) 상자를 번짐 결 가운데에 맞춤.
## w = (반지름 출렁임 비율, 번짐 폭 px): 바깥·안 가장자리를 붓 번짐처럼 들쭉날쭉하게, 끝은 투명으로 번져 사라진다 (같은 한 묶음).
## 마디마다 점 4개 (바깥 번짐 끝 · 바깥 · 안 · 안 번짐 끝), w가 0이면 예전 매끈한 타원과 같은 모양.
static func _annulus(pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array, idx: PackedInt32Array,
		r0: float, r1: float, box: float, n: int, col: Color, w := Vector2.ZERO, seed := 0.0) -> void:
	var base := pts.size()
	var g := TelegraphPaint.GRAIN_UV
	var clear := Color(col, 0.0)
	var band := r1 - r0
	var sq := TelegraphPaint.squash()
	for i in n + 1:
		var t := TAU * i / n
		var u := Vector2(cos(t), sin(t) * sq)
		var j := i % n  # 이음매가 맞게 처음과 끝 같은 값
		var ro := r1 * (1.0 - w.x * (0.55 * TelegraphPaint._wave(j, seed, 0.7) + 0.45 * TelegraphPaint._hash(j, seed)))  # 판정 밖으로 안 나가게 안쪽으로만 찢김
		var ri := maxf(r0 * (1.0 - w.x * 0.5 * (TelegraphPaint._wave(j, seed + 9.0, 1.3) - 0.5) * 2.0), 0.0)  # 대장 가까운 안쪽은 덜 찢김 (Codex 12-17: 영웅 테와 다투지 않게)
		var f := minf(w.y, band * 0.4) if band > 0.0 else 0.0
		for e in [[ro + f, clear], [ro - f * 0.5, col], [ri + f * 0.5, col], [maxf(ri - f, 0.0), clear]]:
			var p: Vector2 = u * float(e[0])
			pts.append(p)
			cols.append(e[1])
			uvs.append(g.position + (p / Vector2(box, box * sq) * 0.5 + Vector2(0.5, 0.5)) * g.size)
		if i > 0:
			var q := base + (i - 1) * 4  # 앞 마디 점 q..q+3 / 이 마디 q+4..q+7
			for m in 3:
				idx.append_array(PackedInt32Array([q + m, q + 4 + m, q + 5 + m, q + m, q + 5 + m, q + 1 + m]))


## 테 한 묶음: 바깥·안쪽 붓 테 (TelegraphPaint 붓 테와 같은 획·겹). 안쪽 테는 맞는 자리가 바깥이라 테 모양 그대로 (속심 = 판정 경계).
static func _rim(c: CanvasItem, center: Vector2, inner: float, outer: float, s: TelegraphStyleData, flash: bool, seed: float) -> void:
	var dark := s.dark_floor()
	var key := [roundi(inner), roundi(outer), int(flash), int(dark), roundi(seed), roundi(s.rim_tint * 1000.0), TelegraphPaint._owner, int(TelegraphPaint._big), TelegraphPaint.near, roundi(s.circle_squash * 100.0)]
	var e: Array = _cache.get(key, [])
	if e.is_empty():
		if _cache.size() >= CACHE_MAX:
			_cache.clear()
		var a: Array = TelegraphPaint._brush(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, outer, 0.0, s), s, flash, dark, seed,
			true, TelegraphPaint._big, TelegraphPaint._owner)
		var b: Array = TelegraphPaint._brush(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, inner, 0.0, s), s, flash, dark, seed + 2.0,
			true, TelegraphPaint._big, TelegraphPaint._owner, true)
		e = _join(a, b)
		_cache[key] = e
	c.draw_set_transform(center, 0.0, Vector2.ONE)
	if not (e[0] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), e[0], e[1], e[2], e[3], PackedInt32Array(),
			PackedFloat32Array(), InkPaint.EDGE.get_rid())
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓 테 묶음 둘을 하나로 ([삼각형 번호, 점, 색, 그림 좌표]): 둘째 번호를 첫째 점 수만큼 민다.
static func _join(a: Array, b: Array) -> Array:
	var off := (a[1] as PackedVector2Array).size()
	var bi := PackedInt32Array(a[0])
	for i: int in b[0]:
		bi.append(i + off)
	var bp := PackedVector2Array(a[1])
	bp.append_array(b[1])
	var bc := PackedColorArray(a[2])
	bc.append_array(b[2])
	var bu := PackedVector2Array(a[3])
	bu.append_array(b[3])
	return [bi, bp, bc, bu]


static func clear_cache() -> void:
	_cache.clear()
