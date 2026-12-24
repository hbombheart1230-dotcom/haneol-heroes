class_name BranchShow
extends RefCounted
## 패 화면 갈래 표시 (사용자 12-14 '추천' 가·나): UpgradeCards가 부른다. 모든 영웅 공용 — 갈래 이름·테두리 색은
## 영웅 데이터(BranchDef.title·frame), 모양·글은 BranchShowData. 붓 그림만 (InkPaint 방울·고리·번짐), 빨강·금은 쓰지 않는다.
##   가) 갈래 테두리 색 · 패 화면 위 갈래 칸 "물결 ●●●○○◎ / 칼 ●○○○○◎" (마지막 칸 = 간판) · 잠김 표시
##   나) 형 패 테두리 · '형' 도장 · 패 아래 큰 "고르면 ○○ 닫힘"


## 간판 칸 양옆 빈 자리 (칸 사이 배수, 둘로 나눠 앞뒤).
const LAST_ROOM := 1.2


## 패 테두리 색: 형 패는 형 색, 갈래 패는 그 갈래 색, 나머지는 등급 색(tier_col) 그대로.
static func edge(pool: UpgradePool, u: UpgradeDef, major: bool, tier_col: Color) -> Color:
	if u == null:
		return tier_col
	if major:  # 큰 변형도 갈래를 갖지만 (잠금용, 12-16) 테두리는 예전대로 형 색·등급 색
		return BranchShowData.get_default().form_frame if u.form_of != &"" else tier_col
	var br := pool.branch_of(u) if pool else null
	if br == null:
		return tier_col
	return br.frame if br.frame.a > 0.0 else br.color


## 갈래 칸을 그릴 갈래들 (갈래가 둘 이상인 영웅만).
static func track_branches(pool: UpgradePool) -> Array[BranchDef]:
	var out: Array[BranchDef] = []
	if pool == null:
		return out
	for br in pool.branches:
		if br:
			out.append(br)
	return out if out.size() >= 2 else ([] as Array[BranchDef])


## 칸 수 (간판 칸까지) — 갈래 변형이 없는 갈래도 lock_at보다 적지 않게.
static func slots(br: BranchDef) -> int:
	return maxi(br.reward_at if br.reward else UpgradeFormsData.get_default().lock_at, 1)


## 한 갈래 조각 [이름 글, 칸 수, 찬 칸 수, 잠김?, 닫힘?] — 그리기와 시험이 같이 쓴다.
static func track_parts(pool: UpgradePool, stacks: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var locked := BranchLock.locked(pool, stacks) if pool else &""
	for br in track_branches(pool):
		var n := slots(br)
		out.append({"branch": br, "title": Loc.t(br.title), "slots": n,
			"filled": mini(BranchReward.count(pool, br, stacks), n),
			"locked": locked == br.id, "shut": locked != &"" and locked != br.id})
	return out


## 패 화면 위 갈래 칸 한 줄 (가운데 정렬, base_y = 글 바닥선). 그린 게 없으면 false.
static func draw_track(c: CanvasItem, pool: UpgradePool, stacks: Dictionary, width: float, base_y: float, k: float) -> bool:
	var parts := track_parts(pool, stacks)
	if parts.is_empty():
		return false
	var d := BranchShowData.get_default()
	var f := UiStyle.BODY_FONT
	var total := 0.0
	for i in parts.size():
		var p := parts[i]
		var w := f.get_string_size(p["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, d.track_px).x + d.pip_gap * 0.6
		w += d.pip_gap * (int(p["slots"]) + (LAST_ROOM if (p["branch"] as BranchDef).reward else 0.0))
		if p["locked"]:
			w += d.pip_gap * 0.3 + f.get_string_size(Loc.t(d.locked_word), HORIZONTAL_ALIGNMENT_LEFT, -1, d.track_px).x
		total += w + (d.split_w if i > 0 else 0.0)
	var fit := minf(1.0, (width - 24.0) / maxf(total, 1.0))  # 영어 + "잠김"이면 줄이 화면보다 길다: 줄 전체를 폭에 맞춰 줄인다
	var px := int(d.track_px * fit)
	var gap := d.pip_gap * fit
	var pip := d.pip_r * fit
	var split := d.split_w * fit
	var x := (width - total * fit) * 0.5
	var mid_y := base_y - px * 0.36
	for i in parts.size():
		var p := parts[i]
		var br: BranchDef = p["branch"]
		if i > 0:
			UiStyle.text(c, f, Vector2(x, base_y), "/", px, Color(UiStyle.PAPER, 0.6 * k), split,
				Color(0, 0, 0, 0.8 * k), 5)
			x += split
		var a := (d.shut_alpha if p["shut"] else 1.0) * k
		var col := (br.frame if br.frame.a > 0.0 else br.color).lightened(0.3)  # 검은 판 위에서 밝게 (Codex 12-14)
		UiStyle.text(c, f, Vector2(x, base_y), p["title"], px, Color(col, a), -1.0, Color(0, 0, 0, 0.85 * a), 5)
		x += f.get_string_size(p["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap * 0.6
		for s in int(p["slots"]):
			var last := br.reward != null and s == int(p["slots"]) - 1  # 간판이 있는 갈래만
			if last:
				x += gap * LAST_ROOM * 0.5  # 간판 칸은 고리가 커서 양옆으로 비운다
			var ctr := Vector2(x + gap * 0.5, mid_y)
			var r := pip * (1.35 if last else 1.0)  # 마지막 칸 = 간판: 크게, 둘레 고리 하나 더
			if s < int(p["filled"]):
				InkPaint.wash(c, ctr, r * 1.25, Color(col, 0.95 * a))
			else:
				InkPaint.ring(c, ctr, r, Color(col, 0.95 * a))
			if last:  # 간판: 붓 고리 (가는 고리 대신 굵은 붓 획 둘레)
				InkPaint.stamp(c, InkPaint.BRUSH_RING, ctr, 0.0, Vector2.ONE * r * 3.4, Color(col, 0.9 * a))
			x += gap * (1.0 + (LAST_ROOM * 0.5 if last else 0.0))
		if p["locked"]:
			x += gap * 0.3
			UiStyle.text(c, f, Vector2(x, base_y), Loc.t(d.locked_word), px, Color(col, a), -1.0, Color(0, 0, 0, 0.85 * a), 5)
			x += f.get_string_size(Loc.t(d.locked_word), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return true


## 형 패의 '형' 도장 (패 오른쪽 위, 띠 아래 그림 옆). 형 패가 아니면 그리지 않는다.
static func draw_form_stamp(c: CanvasItem, r: Rect2, band_h: float, u: UpgradeDef, major: bool, k: float) -> void:
	if not major or u == null or u.form_of == &"":
		return
	var d := BranchShowData.get_default()
	var ctr := Vector2(r.end.x - d.stamp_r - 8.0, r.position.y + band_h * 0.5 + 6.0)  # 띠 오른쪽 끝 (그림을 가리지 않게)
	InkPaint.wash(c, ctr, d.stamp_r * 1.25, Color(d.form_frame.darkened(0.35), 0.95 * k))
	InkPaint.ring(c, ctr, d.stamp_r, Color(d.form_frame.lightened(0.3), 0.9 * k))
	var px := UiStyle.fit_px(UiStyle.TITLE_FONT, d.form_word, d.stamp_px, d.stamp_r * 2.0 - 8.0)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(ctr.x - d.stamp_r, ctr.y + px * 0.36), Loc.t(d.form_word), px,
		Color(UiStyle.PAPER, k), d.stamp_r * 2.0, Color(0, 0, 0, 0.6 * k), 3)


## 형 패 아래 "고르면 ○○ 닫힘" (패 바로 아래, 화면 안). 패 폭을 넘으면 글씨를 줄이지 않고 두 줄로. 글이 없으면 안 그림.
static func draw_close_line(c: CanvasItem, r: Rect2, vp_h: float, u: UpgradeDef, pool: UpgradePool, k: float) -> void:
	var d := BranchShowData.get_default()
	var fit := close_fit(u, pool, r.size.x)
	var lines: PackedStringArray = fit[0]
	var px: int = fit[1]
	var y := minf(r.end.y + 12.0, vp_h - 8.0 - lines.size() * (px + 6.0) + 6.0)  # 줄을 겹치지 않게 시작을 올린다
	for line in lines:
		y += px
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x, y), line, px,
			Color(d.form_frame.lightened(0.45), k), r.size.x, Color(0, 0, 0, 0.9 * k), 6)
		y += 6.0


## 닫힘 줄을 패 폭에 맞게 나눈 [줄들, 글씨 크기]: 한국어는 두 줄, 이름이 여럿인 영어는 세 줄까지, 그래도 넘치면 글씨를 줄인다 (이름을 빠뜨리지 않게).
static func close_fit(u: UpgradeDef, pool: UpgradePool, width: float) -> Array:
	var line := UpgradeCardHints.form_line(u, pool)
	var px := BranchShowData.get_default().close_px
	if line == "":
		return [PackedStringArray(), px]
	return UpgradeCards.wrap_fit(UiStyle.BODY_FONT, line, px, width - 8.0, 3 if Loc.english else 2)


static func close_lines(u: UpgradeDef, pool: UpgradePool, width: float) -> PackedStringArray:
	return close_fit(u, pool, width)[0]


## 글자 예열 (UpgradeCardWarm): [글꼴, 글, px, 테두리] — 갈래 칸·'형' 도장·닫힘 줄 (card_w = 패 폭).
static func warm_texts(hero: HeroData, card_w: float) -> Array:
	var out: Array = []
	if hero == null:
		return out
	var d := BranchShowData.get_default()
	var track := "/" + Loc.t(d.locked_word)
	for br in track_branches(hero.upgrade_pool):
		track += Loc.t(br.title)
	out.append([UiStyle.BODY_FONT, track, d.track_px, 5])
	out.append([UiStyle.TITLE_FONT, d.form_word, d.stamp_px, 3])
	for br in track_branches(hero.upgrade_pool):  # 잠김 띠는 판 중에 뜬다 — 글자도 미리
		out.append([UiStyle.TITLE_FONT, BranchLockBanner.text_for(br), d.lock_px, 8])
		if BranchLockBanner.rule_of(br) != "":
			out.append([UiStyle.BODY_FONT, BranchLockBanner.rule_of(br), d.rule_px, 6])
		for o in track_branches(hero.upgrade_pool):
			if o != br:
				out.append([UiStyle.BODY_FONT, Loc.t(d.sub_format()) % Loc.t(o.title), d.lock_sub_px, 6])
	if hero.major_pool:
		for u in hero.major_pool.upgrades:
			out.append([UiStyle.BODY_FONT, "".join(close_lines(u, hero.major_pool, card_w)), d.close_px, 6])
	return out
