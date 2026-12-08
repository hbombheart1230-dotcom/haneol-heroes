class_name BossIntroCard
extends Control
## 우두머리 등장 소개 컷 (사용자 12-08 "적장·중간장 나올 때 원화 넣고 소개 대사 한 번 딱 때리자").
## BossBanner의 자식: 띠가 뜨려는 적에게 EnemyData.intro가 있으면 띠 대신 이 카드가 뜬다.
##   먹 띠가 그어지고 → 한지 원화가 붓질처럼 왼쪽부터 펼쳐지고 → 이름은 크게, 칭호·대사는 작게 찍힌 뒤 → 위아래로 갈라져 사라진다.
##   그동안 게임은 느리게 (BossIntroFeel.slow_scale), 영웅은 맞지 않는다. 중간 우두머리 무리는 한 카드에 나란히.
##   본 적 있는 적은 이름·칭호만 짧게 (seen_time). 시뮬·headless는 건너뜀 (BossIntroPlan.live).
## 글 크기는 BossBanner와 같은 이름 크기·부제 32 (판 시작 예열 그대로). 붓 그림만 (네모·원 그리기 없음), 빨강 없음.

var spawner: EnemySpawner
var feel: BossIntroFeel
## 이번 카드의 적들 [EnemyData] (무리면 나오는 대로 더한다).
var entries: Array[EnemyData] = []
var full := true
## 이번 카드의 객귀(다른 시대에서 끌려온 적장, 생성 때 meta &"stage_guest") id: 칭호 앞에 '객귀 · ' (사용자 12-08).
var guests := {}
const GUEST_MARK := "객귀"
var _start_ms: int = -1
var _len: float = 0.0
## 이번 무리 카드를 연 실제 시각(ms): 짧은 카드(본 적 있음 0.6초)가 무리 모으는 시간(0.8초)보다 먼저 끝나도 늦게 온 이웃이 새 카드를 열지 않게.
var _group_ms: int = -1000000
const JOIN_MS := 1200
## 테스트가 느림·무적 걸기를 끈다.
var apply_effects := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if feel == null:
		feel = BossIntroFeel.get_default()


func showing() -> bool:
	return _start_ms >= 0 and progress() < 1.0


## 띠가 뜨려는 적 e: 소개가 있으면 카드를 열고(joining이면 지금 카드에 더하고) true. 아니면 false (띠가 뜬다).
func offer(e: Enemy, joining: bool = false) -> bool:
	if e == null or not BossIntroPlan.has_intro(e.data) or not (BossIntroPlan.live() or not apply_effects):
		return false
	if joining and (showing() or Time.get_ticks_msec() - _group_ms < JOIN_MS):
		if entries.size() < 3 and not entries.has(e.data):
			entries.append(e.data)
			_note_guest(e)
			GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(e.data.id)))
		return true
	entries = [e.data]
	guests.clear()
	_note_guest(e)
	var ids := [e.data.id]
	_len = BossIntroPlan.length(ids, GameSettings.tips_seen, feel)
	full = _len >= feel.first_time
	_start_ms = Time.get_ticks_msec()
	_group_ms = _start_ms
	if apply_effects:
		GameTime.stop(get_tree(), _len, feel.slow_scale, minf(feel.ramp, _len * 0.5), true)
		var p := spawner.target as Player if spawner else null
		if p:
			p.grant_invulnerability(BossIntroPlan.invuln(_len, feel))
	GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(e.data.id)))
	if Feedback.instance:
		Feedback.instance.add_trauma(0.5)
		Feedback.instance.haptic(90, 0.8)
	return true


func _note_guest(e: Enemy) -> void:
	if e.has_meta(&"stage_guest"):
		guests[e.data.id] = true


## 칭호 줄: 객귀면 앞에 '객귀 · ' (번역은 둘을 따로: "Wandering Wraith · <칭호>").
func title_of(d: EnemyData) -> String:
	var t := Loc.t(d.intro.title)
	if guests.has(d.id):
		return Loc.t(GUEST_MARK) + (" · " + t if t != "" else "")
	return t


## 무리에 더해진 적도 본 것으로 (카드에 나온 뒤).
func _mark_all() -> void:
	for d in entries:
		GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(d.id)))


func progress() -> float:
	if _start_ms < 0:
		return 1.0
	return clampf((Time.get_ticks_msec() - _start_ms) / 1000.0 / maxf(_len, 0.05), 0.0, 1.0)


func _process(_delta: float) -> void:
	if _start_ms < 0:
		return
	if progress() >= 1.0:
		_mark_all()
		_start_ms = -1
		if apply_effects:  # 본 기록 (시험은 설정 파일을 건드리지 않는다)
			GameSettings.save_settings()
	queue_redraw()


func _draw() -> void:
	if not showing():
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var k := progress()
	var out := clampf((k - 0.8) / 0.2, 0.0, 1.0)  # 끝 20%: 갈라지며 사라진다
	var a := 1.0 - out
	var cy := vp.y * (feel.solo_y if entries.size() == 1 else feel.group_y)
	var art_w := vp.x * (feel.solo_width if entries.size() == 1 else feel.group_width)
	if full:
		_band(vp, cy, art_w * 1.15, k, out)
		for i in entries.size():
			_art(vp, i, cy, art_w, k, a)
	_texts(vp, cy, art_w, k, a)


## 먹 띠: 붓 획 그림이 왼쪽에서 오른쪽으로 그어진다 (SkillCutin과 같은 붓 그림).
func _band(vp: Vector2, cy: float, h: float, k: float, out: float) -> void:
	var stroke := Feedback.feel_data().stroke_art
	if stroke == null:
		return
	var ease := 1.0 - pow(1.0 - clampf(k / 0.15, 0.0, 1.0), 3.0)
	var tw := float(stroke.get_width())
	var th := float(stroke.get_height())
	for half in 2:
		var dy := out * h * 0.3 * (1.0 if half == 1 else -1.0)
		var src := Rect2(tw * (1.0 - ease), th * 0.5 * half, tw * ease, th * 0.5)
		var dst := Rect2(-vp.x * 0.1, cy - h * 0.5 + h * 0.5 * half + dy, vp.x * 1.2 * ease, h * 0.5)
		draw_texture_rect_region(stroke, dst, src, Color(0.04, 0.04, 0.06, feel.band_alpha * (1.0 - out)))


## 원화 i: 왼쪽부터 붓질처럼 펼쳐진다 (그림 영역을 넓혀 가며). 무리는 0.08씩 늦게.
func _art(vp: Vector2, i: int, cy: float, w: float, k: float, a: float) -> void:
	var tex := entries[i].intro.art
	if tex == null:
		return
	var unroll := 1.0 - pow(1.0 - clampf((k - 0.06 - 0.08 * i) / 0.22, 0.0, 1.0), 2.0)
	if unroll <= 0.0:
		return
	var ts := tex.get_size()
	var h := w * ts.y / ts.x
	var x := _art_x(vp, i, w)
	var src := Rect2(0, 0, ts.x * unroll, ts.y)
	draw_texture_rect_region(tex, Rect2(x, cy - h * 0.5, w * unroll, h), src, Color(1, 1, 1, a))


func _art_x(vp: Vector2, i: int, w: float) -> float:
	if entries.size() == 1:
		return vp.x * 0.05
	var gap := (vp.x - w * entries.size()) / (entries.size() + 1)
	return gap + i * (w + gap)


## 이름은 크게(BossBanner 이름 크기), 칭호는 이름 위·대사는 아래에 작게. 혼자면 원화 오른쪽 아래, 무리면 원화마다 아래.
func _texts(vp: Vector2, cy: float, art_w: float, k: float, a: float) -> void:
	var stamp := clampf((k - (0.18 if full else 0.0)) / 0.14, 0.0, 1.0)
	if stamp <= 0.0:
		return
	var grow := lerpf(1.45, 1.0, 1.0 - pow(1.0 - stamp, 3.0))
	var gold := Color(UiStyle.GOLD.lightened(0.25), a * stamp)
	var paper := Color(UiStyle.PAPER, a * stamp)
	var shade := Color(0, 0, 0, 0.85 * a * stamp)
	var d := WaveBannerData.default()
	if entries.size() == 1:
		var e := entries[0]
		var y := cy + (art_w * 0.62 if full else 0.0)
		var px := BossBanner.fit_px(e.display_name, BossBanner.NAME_PX, vp.x - d.group_side_margin * 2.0)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y - px * 0.75), title_of(e), feel.small_px, paper, vp.x, shade, 6)
		draw_set_transform(Vector2(vp.x * 0.5, y + px * 0.35), 0.0, Vector2.ONE * grow)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(-vp.x * 0.5, 0), e.display_name, px, gold, vp.x, shade, 10)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if full and e.intro.line != "":
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y + px * 1.2), e.intro.line, feel.small_px, paper, vp.x, shade, 6)
		return
	var cell := vp.x / entries.size()
	var y0 := cy + (art_w * 0.75 if full else 0.0)
	for i in entries.size():
		var e := entries[i]
		var px := BossBanner.fit_px(e.display_name, mini(d.group_name_px, feel.group_name_px), cell - feel.group_name_margin)  # 셋이 나란히: 칸마다 여백 (이름이 옆 칸으로 넘치지 않게)
		var cx := _art_x(vp, i, art_w) + art_w * 0.5 if full else cell * (i + 0.5)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(cx - cell * 0.5, y0), e.display_name, px, gold, cell, shade, 10)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(cx - cell * 0.5, y0 + px * 0.9), title_of(e), feel.small_px, paper, cell, shade, 6)
	var intros: Array = entries.map(func(x: EnemyData) -> BossIntroData: return x.intro)
	var line := BossIntroPlan.group_line(intros)
	if full and line != "":
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y0 + d.group_name_px * 2.1), line, feel.small_px, paper, vp.x, shade, 6)


## 판 시작 예열 글자: 칭호·대사 (부제와 같은 BODY 32·테두리 6), 무리 카드 이름 (칸 폭에 맞춘 크기 — view_w 0이면 상한 크기).
## 혼자 나온 이름은 BossBanner.warm_texts가 이미 그린다.
static func warm_texts(bosses: Array[EnemyData], view_w: float = 0.0) -> Array:
	var feel := BossIntroFeel.get_default()
	var parts := PackedStringArray([GUEST_MARK + " · "])
	var out: Array = []
	var cell := view_w / 3.0 - feel.group_name_margin
	var base := mini(WaveBannerData.default().group_name_px, feel.group_name_px)
	for b in bosses:
		if b.intro:
			parts.append(b.intro.title)
			parts.append(b.intro.line)
			if not b.is_boss:
				out.append([UiStyle.TITLE_FONT, b.display_name, BossBanner.fit_px(b.display_name, base, cell) if view_w > 0.0 else base, 10])
	if parts.size() > 1:
		out.append([UiStyle.BODY_FONT, " ".join(parts), feel.small_px, 6])
	return out
