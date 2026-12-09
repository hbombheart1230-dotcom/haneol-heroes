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
	var fd := Feedback.feel_data()
	var stroke := fd.stroke_art
	if stroke == null:
		return
	var feel := c.feel
	var ease := 1.0 - pow(1.0 - clampf(k / maxf(feel.band_time, 0.01), 0.0, 1.0), 3.0)
	var tw := float(stroke.get_width())
	var th := float(stroke.get_height())
	var h := vp.y * feel.band_height
	var col := Color(0.03, 0.03, 0.05, feel.band_alpha * (1.0 - out))
	c.draw_set_transform(Vector2(vp.x * 0.5, cy), feel.band_tilt, Vector2.ONE)
	for half in 2:  # 접힐 때 위아래로 갈라짐
		var dy := out * h * 0.35 * (1.0 if half == 1 else -1.0)
		var src := Rect2(tw * (1.0 - ease), th * 0.5 * half, tw * ease, th * 0.5)
		var w := vp.x * 1.6
		c.draw_texture_rect_region(stroke, Rect2(-w * 0.5, -h * 0.5 + h * 0.5 * half + dy, w * ease, h * 0.5), src, col)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var splat := fd.splat_art
	if splat:  # 이름 뒤 먹 번짐 (글자가 싸움 화면 위에서도 읽히게)
		var s := clampf((k - feel.band_time) / 0.2, 0.0, 1.0)
		var sw := vp.x * 1.1 * lerpf(0.7, 1.0, s)
		var sh := sw * 0.42
		c.draw_texture_rect(splat, Rect2(vp.x * 0.5 - sw * 0.5, vp.y * feel.name_y - sh * 0.55, sw, sh), false,
			Color(0.03, 0.03, 0.05, feel.band_alpha * 0.8 * s * (1.0 - out)))


## 인물 i: 옆에서 밀려 들어와 자리 잡고, 접힐 때 반대쪽으로 빠진다.
static func _figure(c: BossIntroCard, vp: Vector2, i: int, cy: float, k: float, out: float) -> void:
	var tex := c.entries[i].intro.art
	if tex == null:
		return
	var feel := c.feel
	var n := c.entries.size()
	var u := clampf((k - feel.band_time * 0.5 - 0.08 * i) / maxf(feel.unroll_time, 0.01), 0.0, 1.0)
	if u <= 0.0:
		return
	var e := 1.0 - pow(1.0 - u, 3.0)
	var side := -1.0 if n > 1 and i < (n - 1) * 0.5 else 1.0  # 무리 왼쪽은 왼쪽에서, 나머지는 오른쪽에서
	var front := n == 1 or absf(i - (n - 1) * 0.5) < 0.6
	var w := vp.x * (feel.solo_width if n == 1 else feel.group_width) * (1.0 if front else 0.86)
	w *= lerpf(1.08, 1.0, e)
	var ts := tex.get_size()
	var h := w * ts.y / ts.x
	var cx := vp.x * (0.5 + (i - (n - 1) * 0.5) * feel.group_spread) if n > 1 else vp.x * 0.5
	cx += side * (1.0 - e) * vp.x * feel.slide - side * out * vp.x * feel.slide * 1.5
	var a := e * (1.0 - out)
	var shade := 1.0 if front else 0.82  # 뒤에 선 것은 조금 어둡게 (빨강 없이)
	c.draw_texture_rect(tex, Rect2(cx - w * 0.5, cy - h * 0.5, w, h), false, Color(shade, shade, shade, a))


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
		var px := name_px(e.display_name, vp.x)
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, y - px * 0.8), c.title_of(e), feel.small_px, paper, vp.x, shade, 6)
		c.draw_set_transform(Vector2(vp.x * 0.5, y + px * 0.3), 0.0, Vector2.ONE * grow)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(-vp.x * 0.5, 0), e.display_name, px, gold, vp.x, shade, 12)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e.intro.line != "":
			UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, y + px * 1.05), BossIntroCard.typed_text(Loc.t(e.intro.line), typed),
				feel.small_px, paper, vp.x, shade, 6)
		return
	var n := c.entries.size()
	var cell := vp.x / n
	var d := WaveBannerData.default()
	for i in n:
		var e := c.entries[i]
		var px := BossBanner.fit_px(e.display_name, mini(d.group_name_px, feel.group_name_px), cell - feel.group_name_margin)
		var x := cell * i
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(x, y), e.display_name, px, gold, cell, shade, 10)
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, y + px * 0.9), c.title_of(e), feel.small_px, paper, cell, shade, 6)
	var intros: Array = c.entries.map(func(x: EnemyData) -> BossIntroData: return x.intro)
	var line := BossIntroPlan.group_line(intros)
	if line != "":
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, y + d.group_name_px * 2.0), BossIntroCard.typed_text(Loc.t(line), typed),
			feel.small_px, paper, vp.x, shade, 6)


## 혼자 나온 이름의 크기 (화면 폭에 맞춤) — 판 시작 예열(BossIntroCard.warm_texts)과 같은 셈.
static func name_px(name: String, view_w: float) -> int:
	var feel := BossIntroFeel.get_default()
	var base := int(BossBanner.NAME_PX * feel.name_scale)
	return BossBanner.fit_px(name, base, view_w - WaveBannerData.default().group_side_margin * 2.0) if view_w > 0.0 else base
