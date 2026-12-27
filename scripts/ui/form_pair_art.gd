class_name FormPairArt
extends RefCounted
## 변형 패(쓸어버리기 · 몰아치기)와 짝패의 그림: 제 그림(FormPairUiData.art)이 있으면 그것, 없으면 기술 그림에 붓 획만 얹는다. UpgradeCards·RushWorn이 부른다.
##   쓸어버리기 = 그림 전체 + 넓게 퍼지는 획 · 몰아치기 = 바싹 당긴 그림 + 곧은 한 획 · 짝 = 두 그림이 물결로 맞물림

const ROUND := 0.09
const CUT_STEPS := 28
## brush_arrow.png의 아래 팔 (굵게 시작해 끝이 갈라지는 한 획): 그림 속 시작점, 끝점, 폭 (px).
const SLASH_FROM := Vector2(178, 133)
const SLASH_TO := Vector2(2, 218)
const SLASH_WIDE := 60.0


static func is_form(u: UpgradeDef) -> bool:
	return u != null and u.side != &""


static func is_pair(u: UpgradeDef) -> bool:
	return u != null and u.pair.size() == 2


## 고른 뒤 붓글씨로 뜨는 이름이 있는 패인가.
static func special(u: UpgradeDef) -> bool:
	return is_form(u) or is_pair(u)


## 변형 이름의 뒷부분 ("해룡참 · 검기 폭풍" → "검기 폭풍"), 짝패는 이름 그대로.
static func name_of(u: UpgradeDef) -> String:
	return Loc.t(u.title).split(" · ")[-1]


static func skill_at(b: RunBuild, slot: StringName) -> SkillDef:
	return b.target_of(slot) as SkillDef if b and slot != &"" else null


## 변형이 있는 손은 늘 쓸어버리기 · 몰아치기 · 평소 패 차례. 다른 손은 그대로.
static func ordered(list: Array[UpgradeDef]) -> Array[UpgradeDef]:
	if not list.any(is_form):
		return list
	var out: Array[UpgradeDef] = []
	out.append_array(list.filter(func(u: UpgradeDef) -> bool: return is_form(u) and u.side == FormPairUiData.SWEEP))
	out.append_array(list.filter(func(u: UpgradeDef) -> bool: return is_form(u) and u.side != FormPairUiData.SWEEP))
	out.append_array(list.filter(func(u: UpgradeDef) -> bool: return not is_form(u)))
	return out


## 패 그림. 그릴 것이 없으면 false (부르는 쪽이 평소대로).
static func draw(c: CanvasItem, b: RunBuild, u: UpgradeDef, r: Rect2, a: float) -> bool:
	var own := FormPairUiData.get_default().art.get(u.id) as Texture2D if special(u) else null
	if own:
		var clip := rounded(r)
		_piece(c, own, Transform2D(Vector2(r.size.x, 0), Vector2(0, r.size.y), r.position), clip, _shade(1.0, a))
		_edge(c, clip, Color(CardTierData.get_default().inner_edge(CardTier.Tier.MAJOR if is_form(u) else CardTier.Tier.PAIR), a))
		return true
	if is_form(u):
		var sk := skill_at(b, u.form_of)
		if sk == null or sk.icon == null:
			return false
		_form(c, sk.icon, u.side, r, a, FormPairUiData.get_default().tint(b.hero))
	elif is_pair(u):
		var one := skill_at(b, u.pair[0])
		var two := skill_at(b, u.pair[1])
		if one == null or two == null or one.icon == null or two.icon == null:
			return false
		_pair(c, one.icon, two.icon, r, a)
	else:
		return false
	return true


## 평소 패 그림: 그림에 새겨진 금테를 잘라 내고 edge 테를 두른다. badge = 오른쪽 아래 동그란 표시가 있는 그림 (금 고리를 벗겨 그림 안쪽으로 들여 다시 얹는다, 밑자리는 왼쪽 아래 그림을 뒤집어 메운다).
static func plain(c: CanvasItem, tex: Texture2D, r: Rect2, a: float, edge: Color, badge: bool) -> void:
	var d := CardTierData.get_default()
	var size := r.size / (1.0 - d.art_trim * 2.0)
	var at := r.position - size * d.art_trim
	var xf := Transform2D(Vector2(size.x, 0), Vector2(0, size.y), at)
	var clip := rounded(r)
	_piece(c, tex, xf, clip, _shade(1.0, a))
	_edge(c, clip, Color(edge, a))
	if badge:
		var move := badge_center(r) - (at + size * d.badge_at)
		var ring := PackedVector2Array()
		var under := PackedVector2Array()
		for i in CUT_STEPS:
			var dir := Vector2.from_angle(TAU * i / CUT_STEPS)
			ring.append(at + size * (d.badge_at + dir * d.badge_r) + move)
			under.append(at + size * (d.badge_at + dir * d.badge_cover))
		var flip := Transform2D(Vector2(-size.x, 0), Vector2(0, size.y), at + Vector2(size.x, 0))
		for poly in Geometry2D.intersect_polygons(under, clip):
			_piece(c, tex, flip, poly, _shade(1.0, a))
		_piece(c, tex, xf.translated(move), ring, _shade(1.0, a))
		_edge(c, ring, Color(edge, a))


## 고르는 화면의 평소 패 그림에 동그란 표시가 있나: 기술 패는 기술 단추 그림이라 없고, 채움 패(약초 · 방패)의 그림에도 없다.
static func has_mark(u: UpgradeDef) -> bool:
	return u.row == &"" and not u is FillerCard


## 동그란 표시의 가운데: 가장자리가 그림의 오른쪽·아래 테에서 badge_inset만큼 안쪽.
static func badge_center(r: Rect2) -> Vector2:
	var d := CardTierData.get_default()
	return r.end - r.size * (d.badge_inset + d.badge_r / (1.0 - d.art_trim * 2.0))


static func _form(c: CanvasItem, icon: Texture2D, side: StringName, r: Rect2, a: float, tint: Color) -> void:
	var d := FormPairUiData.get_default()
	var clip := rounded(r)
	var inner := Rect2(Vector2.ONE * d.icon_trim, Vector2.ONE * (1.0 - d.icon_trim * 2.0))
	var full := Transform2D(Vector2(r.size.x, 0), Vector2(0, r.size.y), r.position)
	if side == FormPairUiData.SWEEP:
		_piece(c, icon, full, clip, _shade(d.sweep_shade, a), _uv(inner))
		for s in d.sweep_strokes:
			_piece(c, InkPaint.CRESCENT, _placed(r, Vector2(0.5, s.x), Vector2(s.y * 0.42, s.y), 90.0), clip, Color(tint, s.z * a))
	else:
		var size := inner.size / d.focus_zoom
		var at := (d.focus_center - size * 0.5).clamp(inner.position, inner.end - size)
		_piece(c, icon, full, clip, _shade(d.focus_shade, a), _uv(Rect2(at, size)))
		var tex := InkPaint.ARROW_HEAD
		_piece(c, tex, _strip(r.position + r.size * d.focus_from, r.position + r.size * d.focus_to, d.focus_width * r.size.x), clip,
			Color(tint, d.focus_alpha * a), Transform2D().scaled(Vector2.ONE / tex.get_size()) * _strip(SLASH_FROM, SLASH_TO, SLASH_WIDE))
	_edge(c, clip, Color(CardTierData.get_default().inner_edge(CardTier.Tier.MAJOR), a))


static func _pair(c: CanvasItem, one: Texture2D, two: Texture2D, r: Rect2, a: float) -> void:
	var d := FormPairUiData.get_default()
	var clip := rounded(r)
	var inner := Rect2(Vector2.ONE * d.icon_trim, Vector2.ONE * (1.0 - d.icon_trim * 2.0))
	var cut := cut_line(r)
	var left := PackedVector2Array([r.position])
	left.append_array(cut)
	left.append(Vector2(r.position.x, r.end.y))
	var right := cut.duplicate()
	right.append(r.end)
	right.append(Vector2(r.end.x, r.position.y))
	for half: Array in [[one, left, d.pair_first], [two, right, d.pair_second]]:
		var xf := Transform2D(Vector2(r.size.x * d.pair_scale, 0), Vector2(0, r.size.y * d.pair_scale), r.position + r.size * (half[2] as Vector2))
		for part in Geometry2D.intersect_polygons(half[1], clip):
			_piece(c, half[0], xf, part, Color(1, 1, 1, a), _uv(inner))
	var col := CardTierData.get_default().color_of(CardTier.Tier.PAIR)
	var lines := InkBatch.new()
	_ribbon(lines, cut, d.cut_px * 2.2, Color(UiStyle.INK, a))
	_ribbon(lines, cut, d.cut_px, Color(col, a))
	lines.flush(c)
	_edge(c, clip, Color(CardTierData.get_default().inner_edge(CardTier.Tier.PAIR), a))


## 두 그림이 맞물리는 물결 (위 → 아래).
static func cut_line(r: Rect2) -> PackedVector2Array:
	var d := FormPairUiData.get_default()
	var out := PackedVector2Array()
	for i in CUT_STEPS + 1:
		var t := float(i) / CUT_STEPS
		out.append(r.position + r.size * Vector2(lerpf(d.cut_top, d.cut_bottom, t) + d.cut_bend * sin(t * TAU), t))
	return out


## 모서리가 둥근 그림 자리.
static func rounded(r: Rect2) -> PackedVector2Array:
	var q := r.size.x * ROUND
	var out := PackedVector2Array()
	var corners := [Vector2(r.end.x - q, r.position.y + q), r.end - Vector2(q, q), Vector2(r.position.x + q, r.end.y - q), r.position + Vector2(q, q)]
	for i in 4:
		for j in 5:
			out.append(corners[i] + Vector2.from_angle(-PI * 0.5 + (i + j / 4.0) * PI * 0.5) * q)
	return out


static func _uv(part: Rect2) -> Transform2D:
	return Transform2D(Vector2(part.size.x, 0), Vector2(0, part.size.y), part.position)


## from → to로 뻗는 폭 wide의 띠 (화면과 그림 양쪽에 같은 꼴로 쓴다).
static func _strip(from: Vector2, to: Vector2, wide: float) -> Transform2D:
	var side := (to - from).normalized().orthogonal() * -wide
	return Transform2D(to - from, side, from - side * 0.5)


## 그림 tex(칸 uv)를 xf 자리에 놓되 clip 안만.
static func _piece(c: CanvasItem, tex: Texture2D, xf: Transform2D, clip: PackedVector2Array, col: Color, uv: Transform2D = Transform2D.IDENTITY) -> void:
	var inv := xf.affine_inverse()
	var quad := xf * PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	for poly in Geometry2D.intersect_polygons(quad, clip):
		var uvs := PackedVector2Array()
		for p in poly:
			uvs.append(uv * (inv * p))
		c.draw_colored_polygon(poly, col, uvs, tex)


## r 안의 at(몫)을 가운데로, size(몫) 크기를 deg만큼 돌려 놓는 자리.
static func _placed(r: Rect2, at: Vector2, size: Vector2, deg: float) -> Transform2D:
	var x := Vector2.from_angle(deg_to_rad(deg)) * size.x * r.size.x
	var y := Vector2.from_angle(deg_to_rad(deg + 90.0)) * size.y * r.size.x
	return Transform2D(x, y, r.position + r.size * at - (x + y) * 0.5)


static func _shade(v: float, a: float) -> Color:
	return Color(v, v, v, a)


## 가운데가 굵고 끝이 가는 붓 줄.
static func _ribbon(b: InkBatch, pts: PackedVector2Array, px: float, col: Color) -> void:
	var n := pts.size() - 1
	for i in n:
		var w := px * (0.55 + 0.45 * sin(PI * (i + 0.5) / n))
		var ext := (pts[i + 1] - pts[i]) * 0.15
		b.line(pts[i] - ext, pts[i + 1] + ext, w, col)


static func _edge(c: CanvasItem, clip: PackedVector2Array, col: Color) -> void:
	var b := InkBatch.new()
	for i in clip.size():
		b.line(clip[i], clip[(i + 1) % clip.size()], 3.0, col)
	b.flush(c)
