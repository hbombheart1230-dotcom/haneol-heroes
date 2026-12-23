class_name BossBarDrawer
extends RefCounted
## 화면 위 보스 체력 막대 (Hud가 부른다): 이름, 막대, 방금 깎인 만큼 옅게 남는 자국, 단계 문턱 눈금,
## 지금 단계 점 (●●○), 단계 전환 무적 동안은 막대가 금빛으로 바래 "지금은 안 들어간다"를 보인다.
## 줌 1.09 · 어두운 달빛 바닥에서 읽히게 막대를 두껍게, 테두리와 글자 그림자를 진하게.

const FILL := Color(0.86, 0.2, 0.12)
const CHIP := Color(0.98, 0.9, 0.7, 0.85)
const INVULN := Color(1.0, 0.82, 0.28)  # 무적: 붉은 획과 확실히 다른 금빛
const TICK := Color(0.98, 0.84, 0.45)
const BAR_H := 30.0
const PIP_R := 6.0
const PAD := 9.0  # InkPaint.bar 먹 획 바탕·밑칠 여백
static func bar_rect(width: float, top: float, left: float, right: float) -> Rect2:
	return Rect2(left, top, width - left - right, BAR_H)


## 그려지는 띠 전체(밑칠 번짐·먹 획·금 마름모·단계 점)의 오른쪽 끝 x. 가장 멀리 나가는 것은 밑칠 번짐.
static func drawn_right(r: Rect2) -> float:
	return r.end.x + maxf(PAD * InkPaint.UNDER_GROW, maxf(PAD * 2.0, 11.0))


## 위쪽 가운데 우두머리 띠 자리 (왼쪽 위 영웅 묶음 오른쪽, 톱니 단추 왼쪽): x = 왼쪽 끝, y = 막대 윗변.
const TOP_FREE := Vector2(200.0, 72.0)


## chip = 자국이 남은 비율 (Hud가 천천히 줄인다). top = 막대 윗변 y (HUD 배치에 따라).
## right = 오른쪽 여백 (Hud.boss_bar_right: 톱니 단추와 안 겹치게).
static func draw(c: CanvasItem, b: Enemy, chip: float, width: float, top: float = 178.0,
		left: float = 70.0, right: float = 70.0) -> void:
	var r := bar_rect(width, top, left, right)
	var pct := b.health.percent()
	var guard := b.phase_invuln > 0.0
	var fill := INVULN if guard else FILL
	if guard:  # 전환 무적: 금빛으로 맥박
		fill = fill.lerp(Color.WHITE, 0.15 + 0.15 * sin(Time.get_ticks_msec() / 90.0))
	var st := InkUiStyle.default()
	InkPaint.bar(c, r, 0.0, fill, Color(1, 1, 1, 1.0), PAD, Color(st.bar_under, 0.5))  # 한지 밑칠 + 먹 획 바탕
	_gold_trim(c, r)
	if chip > pct:
		InkPaint.fill_part(c, r, chip, CHIP)
	InkPaint.fill_part(c, r, pct, fill)
	_frenzy(c, r, b, pct, fill)
	BossBreakBar.draw(c, r, b)  # 무력화 게이지 (막대 아래 왼쪽)
	BossHpLines.draw(c, r, b, (b.data.phases.size() + 1) * PIP_R * 2.6 if b.data else 0.0)  # 체력 줄 눈금·남은 줄 ×N
	var phases: Array = b.data.phases if b.data else []
	for ph in phases:
		var x := r.position.x + r.size.x * (ph as BossPhaseData).hp_frac
		var passed := pct <= (ph as BossPhaseData).hp_frac
		var col := Color(TICK, 0.45 if passed else 1.0)
		c.draw_line(Vector2(x, r.position.y - 8), Vector2(x, r.end.y + 8), Color(0, 0, 0, 0.85), 9.0)
		c.draw_line(Vector2(x, r.position.y - 8), Vector2(x, r.end.y + 8), col, 4.5)
	var n := phases.size() + 1
	for i in n:  # 단계 점: 오른쪽 아래, 들어간 단계까지 채움
		var p := Vector2(r.end.x - (n - 1 - i) * (PIP_R * 2.6), r.end.y + 20)
		c.draw_circle(p, PIP_R + 2.0, Color(0, 0, 0, 0.75))
		if i <= b.phase_index:
			c.draw_circle(p, PIP_R, TICK)
		else:
			c.draw_arc(p, PIP_R - 1.0, 0.0, TAU, 16, Color(TICK, 0.7), 2.0)
	var name_w := r.size.x - (130.0 if BossFrenzy.on(b) and not b.has_meta(BossFrenzy.PENDING) else 0.0)  # 광폭 중엔 오른쪽에 '광폭' 자리를 비운다
	var name_text := BossIntroDraw.name_only(b.data.display_name) if b.data and b.data.display_name != "" else "우두머리"  # 칭호는 소개 카드에만
	var more := _others_alive(b)
	if more > 0:  # 같이 나온 중간 우두머리가 더 있다: "이름 외 2"
		name_text = Loc.t(WaveBannerData.default().more_format) % [Loc.t(name_text), more]
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y - 16), name_text, BossBanner.fit_px(name_text, 46, name_w), EnemyNameTag.BOSS_COLOR, name_w,
		Color(0, 0, 0, 0.95), 10)


## 막대 주인 말고 아직 살아 있는 우두머리 수.
static func _others_alive(b: Enemy) -> int:
	if not b.is_inside_tree():
		return 0
	var n := 0
	for o in b.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		if o != b and is_instance_valid(o) and (o as Enemy).health != null and not (o as Enemy).health.is_dead():
			n += 1
	return n


## 영웅 체력 띠(옻칠·금)와 한 벌: 막대 아래 얇은 금선과 양 끝의 작은 금 마름모.
static func _gold_trim(c: CanvasItem, r: Rect2) -> void:
	var y := r.end.y + 8.0
	c.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(TICK, 0.75), 2.0)
	for x in [r.position.x - 4.0, r.end.x + 4.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, r.get_center().y - 9.0), Vector2(x + 7.0, r.get_center().y),
			Vector2(x, r.get_center().y + 9.0), Vector2(x - 7.0, r.get_center().y)]), TICK)


## 광폭 (BossFrenzyData 또렷이, 사용자 시험판 11 "보스 피통에도 표시를 확실하게"): 문턱 눈금(금빛, 켜지면 옅게),
## 광폭 중엔 막대 테두리 금빛 맥박 + 이름 오른쪽 '광폭', 채우기 직후엔 채워진 몫을 밝게. 빨강 없음.
static func _frenzy(c: CanvasItem, r: Rect2, b: Enemy, pct: float, fill: Color) -> void:
	var d := BossFrenzy.data_of(b)
	if d == null:
		return
	var on := BossFrenzy.on(b) and not b.has_meta(BossFrenzy.PENDING)  # 외침과 같이
	if not FrenzyRoll.applies(b):  # 뽑기 광폭 (12-20): 문턱 눈금 없음 — 예측 못하게
		var x := r.position.x + r.size.x * d.hp_frac
		var mark := Color(d.bar_mark_color, 0.4 if on else 1.0)
		var top := Vector2(x, r.position.y - 12)
		var bot := Vector2(x, r.end.y + 12)
		InkPaint.along(c, InkPaint.EDGE, top, bot, 17.0, Color(0, 0, 0, 0.85), 0.04)  # 눈금: 붓 획
		InkPaint.along(c, InkPaint.EDGE, top, bot, 9.0, mark, 0.04)
		Ink.blob(c, Vector2(x, r.position.y - 14), 9.0, mark, 3.0, 0.14)  # 눈금 위 먹점 (단계 눈금과 다르게)
	if not on:
		return
	var now := EnemyAttack.now_sec()
	var k := 0.5 + 0.5 * sin(now * TAU * d.bar_glow_hz)
	var fr := BossFrame.of(b)
	var gc := fr.frenzy_bar_color if fr else d.bar_glow_color  # 보스 틀: 금빛은 무력화만, 광폭은 한지빛
	var glow := r.grow(PAD + 3.0)
	_brush_frame(c, glow.grow(d.bar_glow_width), Color(gc, 0.25 * k), d.bar_glow_width * 3.0)  # 번지는 빛
	for pass_i in 2:  # 붓 획 그림은 속이 반쯤 비쳐 두 번 겹쳐야 전과 같이 밝다
		_brush_frame(c, glow, Color(gc, 0.55 + 0.45 * k), d.bar_glow_width * (1.9 - 0.4 * pass_i))
	if d.label != "":
		var word := "무적" if b.phase_invuln > 0.0 or BossFrenzyRoar.roaring(b) else d.label  # 안 박히는 동안은 까닭을 막대에 내내 (사용자 12-23)
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.end.x - 120.0, r.position.y - 16), word, 46,
			Color(gc, 0.75 + 0.25 * k), 120.0, Color(0, 0, 0, 0.95), 10)
	if b.has_meta(BossFrenzyRoar.REFILL):
		var rf: Dictionary = b.get_meta(BossFrenzyRoar.REFILL)
		var age := float(rf["age"])
		var from := float(rf["from"])
		if age >= 0.0 and age < d.roar_banner_time and d.label != "":  # 큰 '광폭' 붓 글씨: 막대 아래 가운데, 튀어나왔다 옅어진다
			var t := age / d.roar_banner_time
			var px := int(d.roar_label_size * (1.0 + 0.25 * maxf(0.0, 1.0 - t * 5.0)))
			SteppedText.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x, r.end.y + 40.0 + px * 0.8), d.label, px,  # 튀어나오는 동안 크기마다 글자 그림을 새로 만들지 않게
				Color(gc, 1.0 - maxf(0.0, t - 0.6) / 0.4), r.size.x, Color(0, 0, 0, 0.95), 14)
		if age >= 0.0 and age < d.refill_show_time and pct > from:
			var a := 1.0 - age / d.refill_show_time
			InkPaint.fill_part(c, r, pct, Color(d.refill_color, 0.6 + 0.4 * a))  # 채워진 몫이 밝게 빛나다 가라앉는다
			InkPaint.fill_part(c, r, from, fill)


## 네 변을 붓 획으로 두른 테 (모서리는 획 두께의 절반만큼만 더 나간다: 긴 변에서 모서리를 크게 넘지 않게).
static func _brush_frame(c: CanvasItem, f: Rect2, color: Color, thick: float) -> void:
	var p := [f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)]
	for i in 4:
		var a: Vector2 = p[i]
		var b: Vector2 = p[(i + 1) % 4]
		InkPaint.along(c, InkPaint.EDGE, a, b, thick, color, thick * 0.5 / maxf(a.distance_to(b), 1.0))
