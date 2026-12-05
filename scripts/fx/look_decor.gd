class_name LookDecor
extends RefCounted
## 기술 모습 성장(LookTier)의 그림 꾸밈: 기술 그림 밑 같은 모양 먹 그림자 층(VfxInkShadow)에 더 얹는다.
## 붓 번짐 (크게 깐 먹) → 먹 꼬리 (뒤로 민 먹) → 가장자리 금선 (조금 크게 깐 금) 순서로 (뒤에 넣은 것이 위).
## 영웅 색 띠(ramp)가 있는 기술 그림만. 크기·수·판정은 그대로, 같은 층이라 그리기 호출은 그 층 하나.
## 조각으로 모이는 그림(piece_count > 0)은 조각마다 같은 부채꼴을 단색으로 (piece): 나온 조각에만 붙어 혼자 남는 덩어리가 없다.

## 꾸밈 수명 = 그림 수명 × 이 값: 그림이 옅어지는 동안 꾸밈만 남아 먹·갈색 덩어리로 보이지 않게 (먼저 끝난다).
const LIFE_K := 0.6

static var _ni := PackedInt32Array()
static var _nf := PackedFloat32Array()
## 조각 꾸밈 모음: 겹(번짐·꼬리·금선·첫 금빛)마다 한 그림 묶음의 조각을 다 모았다가 flush에서 한 번에 그린다
## (조각마다 따로 그리면 조각 수 × 겹 수만큼 그리기 호출이 늘었다: 4단계 사임당 +13).
const LAYERS := 4
static var _bp: Array = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
static var _bc: Array = [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]
static var _bu: Array = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
static var _bi: Array = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
static var _fp := PackedVector2Array()
static var _fc := PackedColorArray()
static var _fu := PackedVector2Array()
static var _fi := PackedInt32Array()


## 그림 한 장 (VfxDecals.burst): size = 그림 지름, life·grow = 그림과 같이.
static func burst(shadow: VfxInkShadow, d: SkillVfxData, pos: Vector2, rot: float, size: float, dir: Vector2,
		life: float, grow: float) -> void:
	var g := LookTier.growth_for(d.ramp) if d else null
	var t := LookTier.tier_for(d.ramp) if d else 0
	if shadow == null or g == null or t <= 0:
		return
	if d.piece_count > 0:  # 조각으로 모이는 그림: 꾸밈은 조각마다 (piece). 첫 기술 금빛 테도 조각에 (fresh_rim_time 동안)
		if g.fresh_rim_time > 0.0 and LookTier.take_fresh(d.ramp):
			LookTier.fresh_pieces_until(d.ramp, g.fresh_rim_time)
		return
	var tex := d.decal_at(0.0)
	life *= LIFE_K
	var fi := maxf(d.decal_fade_in, 0.05)  # 그림이 나타나는 만큼 꾸밈도 옅게 시작
	if t >= LookTier.BLEED_FROM:
		shadow.add(tex, pos, rot, size * g.bleed_size, Color(g.bleed_color, g.bleed_alpha), life, grow, fi, true)
	if t >= LookTier.TAIL_FROM:  # 방향 없는 그림은 그림이 놓인 각도 쪽으로 (붓이 지나간 결)
		var back := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.from_angle(rot)
		shadow.add(tex, pos - back * size * g.tail_offset, rot, size * g.tail_size,
			Color(g.tail_color, g.tail_alpha), life * 0.8, grow, fi, true)
	if t >= LookTier.LAYER_FROM and g.rim_alpha > 0.0:
		shadow.add(tex, pos, rot, size * g.rim_size, Color(g.rim_color, g.rim_alpha), life, grow, fi, true)
	if g.fresh_rim_time > 0.0 and LookTier.take_fresh(d.ramp):
		shadow.add(tex, pos, rot, size * g.rim_size * 1.03, Color(g.rim_color, g.fresh_rim_alpha), g.fresh_rim_time, 1.0, fi, true)


## 띠 하나 a→b (VfxDecals.strip_for): w = 띠 폭.
static func strip(shadow: VfxInkShadow, d: SkillVfxData, a: Vector2, b: Vector2, w: float, life: float) -> void:
	var g := LookTier.growth_for(d.ramp) if d else null
	var t := LookTier.tier_for(d.ramp) if d else 0
	if shadow == null or g == null or t <= 0:
		return
	var tex := d.strip_at(0.0)
	life *= LIFE_K
	if t >= LookTier.BLEED_FROM:
		shadow.add_strip(tex, a, b, w * g.bleed_size, Color(g.bleed_color, g.bleed_alpha), life, true)
	if t >= LookTier.TAIL_FROM:
		var back := (b - a).normalized() * w * g.tail_offset * 2.0  # 띠는 나아가는 쪽이 a→b
		shadow.add_strip(tex, a - back, b - back, w * g.tail_size, Color(g.tail_color, g.tail_alpha), life * 0.8, true)
	if t >= LookTier.LAYER_FROM and g.rim_alpha > 0.0:
		shadow.add_strip(tex, a, b, w * g.rim_size, Color(g.rim_color, g.rim_alpha), life, true)
	if g.fresh_rim_time > 0.0 and LookTier.take_fresh(d.ramp):
		shadow.add_strip(tex, a, b, w * g.rim_size * 1.06, Color(g.rim_color, g.fresh_rim_alpha), g.fresh_rim_time, true)


## 조각 하나 (VfxPiecesDraw): 같은 부채꼴(fan·pts·uvs)을 조각 가운데 기준으로 키우거나(번짐·금선) 쓸어 가는 쪽 반대로 밀어(꼬리)
## 단색으로 모은다 (그리기는 flush). 진하기는 그 조각의 진하기(cols 알파 = 수명·나옴·가장자리)를 따른다. 반환: 모은 겹 수 (시험).
static func piece(d: SkillVfxData, fan: PackedInt32Array, pts: PackedVector2Array, cols: PackedColorArray,
		uvs: PackedVector2Array, center: Vector2, sweep: Vector2) -> int:
	var g := LookTier.growth_for(d.ramp) if d else null
	var t := LookTier.tier_for(d.ramp) if d else 0
	if g == null or t < LookTier.TAIL_FROM or pts.size() < 3:
		return 0
	var radius := center.distance_to(pts[1])
	var n := 1
	if t >= LookTier.BLEED_FROM:
		n += 1
		_add(0, fan, pts, cols, uvs, center, g.bleed_size, Vector2.ZERO, Color(g.bleed_color, g.bleed_alpha))
	_add(1, fan, pts, cols, uvs, center, 1.0, -sweep.normalized() * radius * g.tail_offset, Color(g.tail_color, g.tail_alpha))
	if t >= LookTier.LAYER_FROM and g.rim_alpha > 0.0:
		n += 1
		_add(2, fan, pts, cols, uvs, center, g.rim_size, Vector2.ZERO, Color(g.rim_color, g.rim_alpha))
	if LookTier.pieces_fresh(d.ramp):  # 단계가 오른 다음 판 첫 기술: 조각 둘레 금빛 테
		n += 1
		_add(3, fan, pts, cols, uvs, center, g.rim_size * 1.06, Vector2.ZERO, Color(g.rim_color, g.fresh_rim_alpha))
	return n


static func _add(layer: int, fan: PackedInt32Array, pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array,
		center: Vector2, scale: float, off: Vector2, col: Color) -> void:
	var bp: PackedVector2Array = _bp[layer]
	var bc: PackedColorArray = _bc[layer]
	var bu: PackedVector2Array = _bu[layer]
	var bi: PackedInt32Array = _bi[layer]
	var base := bp.size()
	for j in pts.size():
		bp.append(center + (pts[j] - center) * scale + off)
		bc.append(Color(col.r, col.g, col.b, col.a * cols[j].a))
		bu.append(uvs[j])
	for k in fan:
		bi.append(base + k)
	_bp[layer] = bp
	_bc[layer] = bc
	_bu[layer] = bu
	_bi[layer] = bi


## 모은 조각 꾸밈을 item(VfxPieces.decor, 조각 뒤)에 한 번에 (번짐 → 꼬리 → 금선 → 첫 금빛 순서). 반환: 그린 삼각형 수.
static func flush(item: RID, tex: Texture2D) -> int:
	_fp.resize(0)
	_fc.resize(0)
	_fu.resize(0)
	_fi.resize(0)
	for layer in LAYERS:
		var base := _fp.size()
		_fp.append_array(_bp[layer])
		_fc.append_array(_bc[layer])
		_fu.append_array(_bu[layer])
		for k in (_bi[layer] as PackedInt32Array):
			_fi.append(base + k)
		_bp[layer] = PackedVector2Array()  # 묶음 배열은 값 복사라 새로 비운 것을 넣는다
		_bc[layer] = PackedColorArray()
		_bu[layer] = PackedVector2Array()
		_bi[layer] = PackedInt32Array()
	if _fi.is_empty() or tex == null:
		return 0
	RenderingServer.canvas_item_add_triangle_array(item, _fi, _fp, _fc, _fu, _ni, _nf, tex.get_rid())
	return _fi.size() / 3


## 번개 줄기 (SkillContext.impact·bolt → FxLayer.add_bolt): 단계마다 [줄기 색, 먹 그림자 색, 그림자 굵기 배율].
## 1 물듦: 줄기 색을 짙은 띠 쪽으로 · 2 먹 꼬리: 영웅 먹 그림자 (원래 그림자가 더 짙으면 그대로) · 3 붓 번짐: 그림자 굵게.
static func bolt_style(v: SkillVfxData) -> Array:
	var col := v.bolt_color
	var sh := v.ink_shadow
	var shw := v.ink_shadow_width
	var g := LookTier.growth_for(v.ramp)
	var t := LookTier.tier_for(v.ramp)
	if g == null or t <= 0:
		return [col, sh, shw]
	if v.ramp.deep:
		col = Color(col.lerp(v.ramp.deep.sample(0.85), 0.35), col.a)
	if t >= LookTier.TAIL_FROM and sh.a < g.tail_alpha:
		sh = Color(g.tail_color, g.tail_alpha)
	if t >= LookTier.BLEED_FROM:
		shw *= g.bleed_size + 0.4
	return [col, sh, shw]
