class_name BossIntroDraw
extends RefCounted
## 등장 소개 그리기 (BossIntroCard._draw가 부름, 사용자 12-09 "카드만 덜렁 썰렁… 누끼따고 넓게 쓰자 화면을"):
##   화면을 가로지르는 넓은 먹 띠가 비스듬히 그어지고 → 누끼 인물(EnemyData.intro.art, 투명 바탕)이 화면 폭 가득 옆에서 밀려 들어오고 →
##   이름은 붓글씨로 크게, 칭호는 위·대사는 아래에 작게 → 접힐 때 인물은 반대쪽으로 빠지고 띠는 위아래로 갈라진다.
##   무리(중간 우두머리 둘~셋)는 인물을 겹쳐 세우고 가운데를 앞에, 이름은 아래 칸마다.
## 붓 그림만 (CombatFeelData.stroke_art·splat_art, 네모·원 그리기 없음), 빨강 없음, 인물은 불투명.


## k = 카드가 열린 뒤 실제 초, out = 접힘 0→1.
static func draw(c: BossIntroCard, vp: Vector2, k: float, out: float) -> void:
	var feel := c.feel
	var n := c.entries.size()
	var cy := vp.y * (feel.solo_y if n == 1 else feel.group_y)
	_band(c, vp, cy, k, out)
	var order: Array[int] = []  # 무리: 바깥부터 그리고 가운데를 맨 앞에
	for i in n:
		order.append(i)
	order.sort_custom(func(x: int, y: int) -> bool: return absf(x - (n - 1) * 0.5) > absf(y - (n - 1) * 0.5))
	for i in order:
		_figure(c, vp, i, cy, k, out)
	_texts(c, vp, k, 1.0 - out)


## 넓은 먹 띠: 화면을 비스듬히 가로질러 왼쪽부터 그어진다 + 이름 자리에 먹 번짐 한 번.
static func _band(c: BossIntroCard, vp: Vector2, cy: float, k: float, out: float) -> void:
	var feel := c.feel
	var ease := 1.0 - pow(1.0 - clampf(k / maxf(feel.band_time, 0.01), 0.0, 1.0), 3.0)
	ink_band(c, Vector2(vp.x * 0.5, cy), vp.x * 1.6, vp.y * feel.band_height, feel.band_tilt,
		Color(feel.band_tint, feel.band_alpha), ease, out, false)
	var splat := Feedback.feel_data().splat_art
	if splat:  # 이름 뒤 먹 번짐 (글자가 싸움 화면 위에서도 읽히게)
		var s := clampf((k - feel.band_time) / 0.2, 0.0, 1.0)
		var sw := vp.x * 1.1 * lerpf(0.7, 1.0, s)
		var sh := sw * 0.42
		c.draw_texture_rect(splat, Rect2(vp.x * 0.5 - sw * 0.5, vp.y * feel.name_y - sh * 0.55, sw, sh), false,
			Color(feel.band_tint, feel.band_alpha * 0.8 * s * (1.0 - out)))


## 띠 몸: 가장자리가 먹처럼 번진 넓은 바림 (붓 그림, 네모 그리기 아님) + 그 위에 붓 획 한 줄.
const WASH := preload("res://assets/vfx/ink_wash_rect.png")


## 먹 띠 하나 (적 등장·영웅 대사 컷인이 같이 씀): center 가운데, w×h, tilt 기울기, ease 0→1 그어짐(from_right면 오른쪽부터),
## out 0→1 위아래로 갈라지며 사라짐. 바림(WASH)이 띠 몸, 붓 획(CombatFeelData.stroke_art)이 위에서 기세를.
static func ink_band(c: CanvasItem, center: Vector2, w: float, h: float, tilt: float, col: Color, ease: float, out: float,
		from_right: bool) -> void:
	if ease <= 0.0:
		return
	var stroke := Feedback.feel_data().stroke_art
	c.draw_set_transform(center, tilt, Vector2(-1.0 if from_right else 1.0, 1.0))
	for half in 2:  # 사라질 때 위·아래 반쪽이 벌어진다
		var dy := out * h * 0.35 * (1.0 if half == 1 else -1.0)
		var ws := WASH.get_size()
		var src := Rect2(0, ws.y * 0.5 * half, ws.x * ease, ws.y * 0.5)
		c.draw_texture_rect_region(WASH, Rect2(-w * 0.5, -h * 0.5 + h * 0.5 * half + dy, w * ease, h * 0.5), src,
			Color(col.r, col.g, col.b, col.a * (1.0 - out)))
		if stroke:
			var ss := stroke.get_size()
			var sh := h * 0.75
			var ssrc := Rect2(ss.x * (1.0 - ease), ss.y * 0.5 * half, ss.x * ease, ss.y * 0.5)
			c.draw_texture_rect_region(stroke, Rect2(-w * 0.5, -sh * 0.5 + sh * 0.5 * half + dy - h * 0.05, w * ease, sh * 0.5), ssrc,
				Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, (1.0 - out)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 판 시작 예열: 이 판 우두머리들의 잘린 끝 그물을 미리 만든다 (등장하는 순간에 만들면 멈칫한다).
static func warm(intros: Array) -> void:
	for d: BossIntroData in intros:
		if d.art and not d.cut.is_empty():
			InkTornEdge.mesh_of(d.art.resource_path, d.cut, BossIntroFeel.get_default().torn_depth)


## 인물 i: 옆에서 밀려 들어와 자리 잡고, 접힐 때 반대쪽으로 빠진다.
static func _figure(c: BossIntroCard, vp: Vector2, i: int, cy: float, k: float, out: float) -> void:
	var tex := c.entries[i].intro.art
	if tex == null:
		return
	var feel := c.feel
	var n := c.entries.size()
	var front := n == 1 or absf(i - (n - 1) * 0.5) < 0.6
	var delay := 0.0 if front or n < 3 else feel.flank_delay  # 셋이면 가운데가 먼저 서고 양옆이 두 번째로
	var u := clampf((k - feel.band_time * 0.5 - delay) / maxf(feel.unroll_time, 0.01), 0.0, 1.0)
	if u <= 0.0:
		return
	var e := 1.0 - pow(1.0 - u, 3.0)
	var side := -1.0 if n > 1 and i < (n - 1) * 0.5 else 1.0  # 무리 왼쪽은 왼쪽에서, 나머지는 오른쪽에서
	var scale := 1.0 if n == 1 else (feel.front_scale if front and n >= 3 else (1.0 if front else feel.flank_scale))
	var w := vp.x * (feel.solo_width if n == 1 else feel.group_width) * scale
	w *= lerpf(1.08, 1.0, e)
	var ts := tex.get_size()
	var h := w * ts.y / ts.x
	var spread := feel.group_spread * (feel.flank_out if not front and n >= 3 else 1.0)
	var cx := vp.x * (0.5 + (i - (n - 1) * 0.5) * spread) if n > 1 else vp.x * 0.5
	var fy := cy + (vp.y * feel.flank_drop if not front and n >= 3 else 0.0)
	cx += side * (1.0 - e) * vp.x * feel.slide - side * out * vp.x * feel.slide * 1.5
	var a := e * (1.0 - out)
	var shade := 1.0 if front else feel.flank_shade  # 뒤에 선 것은 어둡게 (빨강 없이)
	var r := Rect2(cx - w * 0.5, fy - h * 0.5, w, h)
	var tint := Color(shade, shade, shade, a)
	var cut := c.entries[i].intro.cut
	if cut.is_empty():
		c.draw_texture_rect(tex, r, false, tint)
	else:  # 그림 끝에서 잘린 변은 붓 가닥처럼 끊는다 (12-28)
		c.draw_mesh(InkTornEdge.mesh_of(tex.resource_path, cut, feel.torn_depth), tex, Transform2D(Vector2(w, 0), Vector2(0, h), r.position), tint)


## 순수: 다 들어온 인물 그림들의 위 끝 y (폴드처럼 넓은 화면에서는 그림이 커서 위 체력 띠까지 올라간다).
static func top_y(entries: Array[EnemyData], feel: BossIntroFeel, vp: Vector2) -> float:
	var top := vp.y
	var n := entries.size()
	for i in n:
		var tex := entries[i].intro.art if entries[i].intro else null
		if tex == null:
			continue
		var front := n == 1 or absf(i - (n - 1) * 0.5) < 0.6
		var w := vp.x * (feel.solo_width if n == 1 else feel.group_width)
		w *= 1.0 if n == 1 else (feel.front_scale if front and n >= 3 else (1.0 if front else feel.flank_scale))
		var cy := vp.y * ((feel.solo_y if n == 1 else feel.group_y) + (feel.flank_drop if not front and n >= 3 else 0.0))
		top = minf(top, cy - w * tex.get_height() / tex.get_width() * 0.5)
	return top


## 이름은 붓글씨로 크게, 칭호는 이름 위·대사는 아래 (혼자), 무리는 칸마다 이름·칭호 + 대사 한 줄.
static func _texts(c: BossIntroCard, vp: Vector2, k: float, a: float) -> void:
	var feel := c.feel
	var t0 := feel.band_time + feel.unroll_time * 0.5
	var stamp := clampf((k - t0) / 0.25, 0.0, 1.0)
	if stamp <= 0.0:
		return
	var typed := clampf((k - t0) / maxf(feel.line_type_time, 0.01), 0.0, 1.0)
	var grow := lerpf(1.5, 1.0, 1.0 - pow(1.0 - stamp, 3.0))
	var gold := Color(UiStyle.GOLD.lightened(0.25), a * stamp)
	var paper := Color(UiStyle.PAPER, a * stamp)
	var shade := Color(0, 0, 0, 0.9 * a * stamp)
	var y := vp.y * feel.name_y
	if c.entries.size() == 1:
		var e := c.entries[0]
		var parts := split_name(e.display_name)
		var px := name_px(e.display_name, vp.x)
		# 칭호 · 이름 (이름 세션 12-09): 칭호는 이름 위 작게, 별호(intro.title)는 이름 아래로. 칭호가 없으면 별호가 이름 위.
		var above := parts[0] if parts[0] != "" else c.title_of(e)
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, y - px * 0.8), above, _sm(above, feel.small_px, vp.x), gold if parts[0] != "" else paper, vp.x, shade, 6)
		c.draw_set_transform(Vector2(vp.x * 0.5, y + px * 0.3), 0.0, Vector2.ONE * grow)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(-vp.x * 0.5, 0), parts[1], px, gold, vp.x, shade, 12)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var below := y + px * 1.05
		InkPlate.paint(c, line_plate(e, vp, below, c.title_of(e)), Color(InkPlate.INK, InkPlate.INK.a * a * stamp))  # 땅 그림·대장 몸 위에서도 대사가 읽히게 (12-28)
		if parts[0] != "" and c.title_of(e) != "":
			UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, below), c.title_of(e), _sm(c.title_of(e), feel.small_px, vp.x), paper, vp.x, shade, 6)
			below += feel.small_px * 1.3
		if e.intro.line != "":
			UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, below), BossIntroCard.typed_text(Loc.t(e.intro.line), typed),
				_sm(e.intro.line, feel.small_px, vp.x), paper, vp.x, shade, 6)
		return
	var n := c.entries.size()
	var cell := vp.x / n
	var d := WaveBannerData.default()
	var wash_h := d.group_name_px * 3.2 + (vp.y * feel.flank_drop if n >= 3 else 0.0) + feel.small_px * 1.6 + (_flank_extra(feel.small_px) if n >= 3 else 0.0)
	InkVeil.band(c, Rect2(0.0, y - d.group_name_px * 1.2, vp.x, wash_h).grow_individual(0.0, wash_h * 0.25, 0.0, wash_h * 0.25), Color(0.02, 0.02, 0.04, 0.74 * a * stamp))  # 아래 글 뒤 먹 번짐 (Codex 12-09 "보조 문구가 배경과 섞임")
	for i in n:
		var e := c.entries[i]
		var parts := split_name(e.display_name)
		var mid := absf(i - (n - 1) * 0.5) < 0.6
		var px := group_px(e.display_name, cell)
		if mid and n >= 3:
			px = int(px * feel.front_name_scale)  # 가운데 이름 먼저·크게
		var late := 1.0 if mid or n < 3 else clampf((k - t0 - feel.flank_delay) / 0.25, 0.0, 1.0)  # 양옆 이름은 늦게
		var x := cell * i
		var yy := y + (0.0 if mid or n < 3 else vp.y * feel.flank_drop + _flank_extra(feel.small_px))
		if not mid and n >= 3:  # 셋의 양옆: 이름만 작고 흐리게 (Codex 12-09 "가운데 하나만 강하게, 나머지는 보조")
			UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, yy), parts[1], _sm(parts[1], feel.small_px, cell), Color(paper, paper.a * late * 0.75), cell, Color(shade, shade.a * late), 6)
			continue
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(x, yy), parts[1], px, Color(gold, gold.a * late), cell, Color(shade, shade.a * late), 10)
		var sub := parts[0] if parts[0] != "" else c.title_of(e)  # 칭호가 있으면 칭호, 없으면 별호
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, yy + _sub_gap(px, feel.small_px)), sub, _sm(sub, feel.small_px, cell), Color(paper, paper.a * late), cell, Color(shade, shade.a * late), 6)
	var intros: Array = c.entries.map(func(x: EnemyData) -> BossIntroData: return x.intro)
	var line := BossIntroPlan.group_line(intros)
	if line != "":
		var ly := y + d.group_name_px * 2.0 + (vp.y * feel.flank_drop + _flank_extra(feel.small_px) if n >= 3 else 0.0)  # 셋이면 내려간 양옆 이름 아래로
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, ly), BossIntroCard.typed_text(Loc.t(line), typed),
			_sm(line, feel.small_px, vp.x), paper, vp.x, shade, 6)


## 순수: 혼자 나온 대장의 별호·대사 두 줄 뒤 먹 번짐 자리 (가장 긴 줄 너비에 맞춤, below = 첫 줄 밑줄).
static func line_plate(e: EnemyData, vp: Vector2, below: float, title: String) -> Rect2:
	var px := BossIntroFeel.get_default().small_px
	var lines := [Loc.t(e.intro.line)]
	if split_name(e.display_name)[0] != "":
		lines.push_front(Loc.t(title))
	lines = lines.filter(func(s: String) -> bool: return s != "")
	var wide := 0.0
	for s: String in lines:
		wide = maxf(wide, InkPlate.wide_of(s, _sm(s, px, vp.x), UiStyle.BODY_FONT))
	return InkPlate.around(vp.x * 0.5, below, px, lines.size(), wide, 1.3) if not lines.is_empty() else Rect2()


## 큰 이름 아래 작은 줄까지의 간격: 한국어는 그대로, 영어는 이름이 줄어 작아도 작은 줄이 이름에 붙지 않게 (작은 줄 높이만큼은 띄움).
static func _sub_gap(name_px_: int, small_px: int) -> float:
	var gap := name_px_ * 0.9
	return maxf(gap, name_px_ * 0.55 + small_px * 1.05) if Loc.english else gap


## 영어: 셋 양옆 이름을 가운데 작은 줄(칭호)보다 한 줄 아래로 (옆 칸 글과 맞닿지 않게). 한국어는 0.
static func _flank_extra(small_px: int) -> float:
	return small_px * 1.1 if Loc.english else 0.0


## 영어 작은 글이 칸을 넘으면 맞춰 줄인다 (한국어는 그대로). 아래 14가 최소.
static func _sm(s: String, px: int, width: float) -> int:
	return UiStyle.fit_px(UiStyle.BODY_FONT, s, px, width - 24.0, mini(px, UiStyle.NOTE_PX))


## "칭호 · 이름" → [칭호, 이름] (번역 뒤에 나눔: en도 같은 " · "). " · "가 없으면 ["", 통째].
static func split_name(display: String) -> PackedStringArray:
	var s := Loc.t(display)
	var at := s.find(NAME_SEP)
	if at < 0:
		return PackedStringArray(["", s])
	return PackedStringArray([s.left(at), s.substr(at + NAME_SEP.length())])


const NAME_SEP := " · "


## 칭호를 뗀 이름만 (번역된 글). 위 체력 띠·머리 위 이름표용 — 칭호는 소개 카드에만 (사용자 12-10 안 가: 긴 "칭호 · 이름"이 띠에서 26px로 줄고 이름표끼리 겹침).
static func name_only(display: String) -> String:
	var nm := split_name(display)[1].strip_edges()
	return nm if nm != "" else Loc.t(display)  # "칭호 · "처럼 이름 쪽이 비면 통째 (통합 19.1.1 Codex low)


## 혼자 나온 이름(큰 줄)의 크기 (화면 폭에 맞춤) — 판 시작 예열(BossIntroCard.warm_texts)과 같은 셈.
static func name_px(display: String, view_w: float) -> int:
	var feel := BossIntroFeel.get_default()
	var base := int(BossBanner.NAME_PX * feel.name_scale)
	var name := split_name(display)[1]
	return BossBanner.fit_px(name, base, view_w - WaveBannerData.default().group_side_margin * 2.0) if view_w > 0.0 else base


## 무리 칸 이름(큰 줄)의 크기 (칸 폭에 맞춤).
static func group_px(display: String, cell: float) -> int:
	var feel := BossIntroFeel.get_default()
	var base := mini(WaveBannerData.default().group_name_px, feel.group_name_px)
	return BossBanner.fit_px(split_name(display)[1], base, cell - feel.group_name_margin) if cell > 0.0 else base
