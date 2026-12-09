class_name BossIntroCard
extends Control
## 우두머리 등장 소개 컷 (사용자 12-08 "적장·중간장 나올 때 원화 넣고 소개 대사 한 번 딱 때리자").
## BossBanner의 자식: 띠가 뜨려는 적에게 EnemyData.intro가 있으면 띠 대신 이 카드가 뜬다.
##   먹 띠가 그어지고 → 한지 원화가 붓질처럼 왼쪽부터 펼쳐지고 → 이름은 크게, 칭호·대사는 작게 찍힌 뒤 → 위아래로 갈라져 사라진다.
##   그동안 게임은 느리게 (BossIntroFeel.slow_scale), 영웅은 맞지 않는다. 중간 우두머리 무리는 한 카드에 나란히.
##   만날 때마다 전체 카드 (다시 만나도 줄이지 않음, 사용자 12-08). 시뮬·headless는 건너뜀 (BossIntroPlan.live).
## 글 크기는 BossBanner와 같은 이름 크기·부제 32 (판 시작 예열 그대로). 붓 그림만 (네모·원 그리기 없음), 빨강 없음.

var spawner: EnemySpawner
var feel: BossIntroFeel
## 이번 카드의 적들 [EnemyData] (무리면 나오는 대로 더한다).
var entries: Array[EnemyData] = []
## 이번 카드의 객귀(다른 시대에서 끌려온 적장, 생성 때 meta &"stage_guest") id: 칭호 앞에 '객귀 · ' (사용자 12-08).
var guests := {}
const GUEST_MARK := "객귀"
var _start_ms: int = -1
## 카드가 흐른 실제 초 (멈춤 화면 동안은 안 흐름 — 19.0 Codex medium: 틱 시계로 세면 멈춤 중에도 흐르고 적 멈춤을 다시 채웠다).
var _elapsed: float = 0.0
## 이번 카드의 적들 (다 쓰러지면 카드를 접는다).
var _foes: Array = []
var _len: float = 0.0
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
	if joining:  # 같은 무리 (띠가 무리를 모으는 동안만 joining): 카드가 끝난 뒤 늦게 온 이웃은 새 카드 없이 조용히 (느려짐 두 번 없게)
		if showing() and entries.size() < 3 and not entries.has(e.data):
			entries.append(e.data)
			_foes.append(e)
			_note_guest(e)
			GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(e.data.id)))
			hold_attacks()  # 늦게 온 이웃도 남은 카드 동안 공격 시작 안 함
		return true
	entries = [e.data]
	_foes = [e]
	guests.clear()
	_note_guest(e)
	_len = feel.total()
	_start_ms = Time.get_ticks_msec()
	_elapsed = 0.0
	if apply_effects:
		GameTime.stop(get_tree(), _len, feel.slow_scale, minf(feel.ramp, _len * 0.5), true)
		var p := MetaRef.valid(spawner.target) as Player if spawner else null
		if p:
			p.grant_invulnerability(BossIntroPlan.invuln(_len, feel))
	hold_attacks()
	GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(e.data.id)))
	if Feedback.instance:
		Feedback.instance.add_trauma(0.5)
		Feedback.instance.haptic(90, 0.8)
	return true


## 카드가 떠 있는 동안 모든 적이 새 공격을 시작하지 않게 (이미 시작한 예고는 느린 시간 그대로 흐름).
## 카드가 뜬 매 틀마다 hold_pad(게임 초)로 다시 채운다 — 끝의 보통 속도 복귀 구간과 카드 동안 새로 나온 적까지 덮고,
## 카드가 접힌 뒤 hold_pad만큼만 남는다 (18.9 Codex medium).
func hold_attacks() -> void:
	if spawner == null:
		return
	var left := feel.hold_pad
	for c in spawner.get_children():
		var en := c as Enemy
		if en and en.attack:
			en.attack.hold(left)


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
	return clampf(_elapsed / maxf(_len, 0.05), 0.0, 1.0)


func _process(delta: float) -> void:
	if _start_ms < 0:
		return
	if not (is_inside_tree() and get_tree().paused):  # 멈춤 화면 동안은 카드도 적 멈춤도 그대로
		_elapsed += real_delta(delta)  # 틀 시간의 합 (멎거나 뒤로 갔다 온 실제 시간은 안 셈, 19.0 Codex)
	if not _foes.is_empty() and _foes.all(func(f) -> bool: return not is_instance_valid(f) or (f as Enemy).health == null or (f as Enemy).health.is_dead()):
		_elapsed = maxf(_elapsed, _len - feel.fold_time)  # 다 쓰러졌으면 바로 접는다
	if not (is_inside_tree() and get_tree().paused):
		hold_attacks()
	if progress() >= 1.0:
		_mark_all()
		_start_ms = -1
		if apply_effects:  # 본 기록 (시험은 설정 파일을 건드리지 않는다)
			GameSettings.save_settings()
	queue_redraw()


## 틀 시간을 실제 초로: 카드가 거는 느린 시간(GameTime → Engine.time_scale)이 delta를 줄이므로 되돌린다.
static func real_delta(delta: float) -> float:
	return delta / maxf(Engine.time_scale, 0.001)


func _draw() -> void:
	if not showing():
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var k := progress() * _len  # 카드가 열린 뒤 실제 초
	var out := clampf((k - (_len - feel.fold_time)) / maxf(feel.fold_time, 0.01), 0.0, 1.0)  # 접힘: 갈라지며 사라진다
	var a := 1.0 - out
	var cy := vp.y * (feel.solo_y if entries.size() == 1 else feel.group_y)
	var art_w := vp.x * (feel.solo_width if entries.size() == 1 else feel.group_width)
	_band(vp, cy, art_w * 1.15, k, out)
	for i in entries.size():
		_art(vp, i, cy, art_w, k, a)
	_texts(vp, cy, art_w, k, a)


## 먹 띠: 붓 획 그림이 왼쪽에서 오른쪽으로 그어진다 (SkillCutin과 같은 붓 그림).
func _band(vp: Vector2, cy: float, h: float, k: float, out: float) -> void:
	var stroke := Feedback.feel_data().stroke_art
	if stroke == null:
		return
	var ease := 1.0 - pow(1.0 - clampf(k / maxf(feel.band_time, 0.01), 0.0, 1.0), 3.0)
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
	var unroll := 1.0 - pow(1.0 - clampf((k - feel.band_time * 0.5 - 0.1 * i) / maxf(feel.unroll_time, 0.01), 0.0, 1.0), 2.0)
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
	var t0 := feel.band_time + feel.unroll_time * 0.6  # 원화가 거의 펼쳐질 때 글자를 찍는다
	var stamp := clampf((k - t0) / 0.25, 0.0, 1.0)
	var typed := clampf((k - t0) / maxf(feel.line_type_time, 0.01), 0.0, 1.0)  # 대사 한 글자씩
	if stamp <= 0.0:
		return
	var grow := lerpf(1.45, 1.0, 1.0 - pow(1.0 - stamp, 3.0))
	var gold := Color(UiStyle.GOLD.lightened(0.25), a * stamp)
	var paper := Color(UiStyle.PAPER, a * stamp)
	var shade := Color(0, 0, 0, 0.85 * a * stamp)
	var d := WaveBannerData.default()
	if entries.size() == 1:
		var e := entries[0]
		var y := cy + art_w * 0.62
		var px := BossBanner.fit_px(e.display_name, BossBanner.NAME_PX, vp.x - d.group_side_margin * 2.0)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y - px * 0.75), title_of(e), feel.small_px, paper, vp.x, shade, 6)
		draw_set_transform(Vector2(vp.x * 0.5, y + px * 0.35), 0.0, Vector2.ONE * grow)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(-vp.x * 0.5, 0), e.display_name, px, gold, vp.x, shade, 10)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e.intro.line != "":
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y + px * 1.2), typed_text(Loc.t(e.intro.line), typed), feel.small_px, paper, vp.x, shade, 6)
		return
	var cell := vp.x / entries.size()
	var y0 := cy + art_w * 0.75
	for i in entries.size():
		var e := entries[i]
		var px := BossBanner.fit_px(e.display_name, mini(d.group_name_px, feel.group_name_px), cell - feel.group_name_margin)  # 셋이 나란히: 칸마다 여백 (이름이 옆 칸으로 넘치지 않게)
		var cx := _art_x(vp, i, art_w) + art_w * 0.5
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(cx - cell * 0.5, y0), e.display_name, px, gold, cell, shade, 10)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(cx - cell * 0.5, y0 + px * 0.9), title_of(e), feel.small_px, paper, cell, shade, 6)
	var intros: Array = entries.map(func(x: EnemyData) -> BossIntroData: return x.intro)
	var line := BossIntroPlan.group_line(intros)
	if line != "":
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y0 + d.group_name_px * 2.1), typed_text(Loc.t(line), typed), feel.small_px, paper, vp.x, shade, 6)


## 대사 한 글자씩: k(0~1)만큼 앞 글자 (0이면 빈 글).
static func typed_text(s: String, k: float) -> String:
	return s.left(ceili(s.length() * clampf(k, 0.0, 1.0)))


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
