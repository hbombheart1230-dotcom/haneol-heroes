class_name OrbitGlyphs
extends Node2D
## 몸 주위를 도는 글자 고리 (세종 정음진). 글자에 닿은 적은 같은 적마다 hit_interval초에 한 번 피해.
## 플레이어를 따라다닌다 (부모가 아니라 follow를 매 프레임 따라감: 월드에 붙여 히트스톱·정지와 같이 움직임).

## 글자 글꼴 크기(px). 써지는 동안 크게 찍히는 것은 늘려 그린다.
const GLYPH_PX := 46
## 글자 하나를 가운데 맞춰 그리는 칸 폭(px). 글자보다 좁으면 글자가 통째로 잘려 안 그려진다 (예전 0.96칸, 12-15).
const GLYPH_BOX := GLYPH_PX * 2
## 겹침 상한을 셀 때 쓰는 무리 (JeongeumSkill.max_rings).
const GROUP := &"hero_glyph_rings"

var ctx: SkillContext
## 부른 영웅 (겹침 상한을 영웅마다 센다).
var owner_node: Node
## 켜면 우두머리급(우두머리·중간 우두머리)은 글자에 맞아도 멈칫·경직 없이 피해만 (4타가 연타마다 나와 우두머리를 묶지 않게).
var boss_soft: bool = false
var follow: Node2D
var glyphs: String = "ㄱㄴㄷㅁㅅㅇ"
var radius: float = 110.0
var duration: float = 4.0
var damage: int = 10
var hit_interval: float = 0.5
var spin_speed: float = 3.2
## 글자 하나의 판정 반경(px).
var glyph_radius: float = 30.0
## 고리 밑에 깔리는 그림 (정음 자모 고리, 함께 돈다)과 크기 배율(반지름 대비)·투명도.
var art: Texture2D
var art_scale: float = 2.4
var art_alpha: float = 0.55
## 글자 색과 그림 없을 때 붓 고리 색 (기본 금빛; 세종 정음진도 금빛 — 사용자 12-16 예외, 12-15 청록 되돌림).
var glyph_color: Color = UiStyle.GOLD
var ring_color: Color = Color(UiStyle.GOLD, 0.25)
## 붓으로 써지듯 등장: 글자마다 이 간격(초)으로 차례로, 한 글자가 써지는 시간(초). 고리 그림은 draw_in초에 펼쳐진다.
var glyph_stagger: float = 0.07
var glyph_write: float = 0.16
var draw_in: float = 0.3

## 숏폼 A (사용자 2026-12-04 "정음진 고리가 적 밑에 깔려 안 보인다"): 0 이상이면 이 절대 z로 적 위에 그린다,
## 글자 크기 배율, 글자가 하나씩 박힐 때 소리 (비면 없음, 글자마다 write_pitch_step씩 오른다).
var over_z: int = -1
var glyph_scale: float = 1.0
var write_sfx: StringName = &""
var write_pitch_step: float = 0.06
var _written: int = 0
## 있으면 글자를 바른 획순 먹 방울로 써 간다 (세종 붓 연출 12-16, GlyphWriter와 같은 그림 — 글꼴 대신, 한 묶음).
var stroke_write: GlyphWriteData
var _ink: Array[GlyphInk] = []

## 보이기만 하는 고리 (12-17 '새로' 단계 고리 2·3겹): 맞히지 않는다. 가운데 고리(echo_of)가 끝나면 같이 지운다.
var show_only: bool = false
## 같이 지울 보이기만 하는 고리들.
var echoes: Array[OrbitGlyphs] = []
## 금빛 번짐 (알파 0이면 없음, GlyphBloom): 색, 크기(글자 px 배율), 잔잔한 세기, 번쩍 시간, 차례 불빛 빠르기·세기.
var bloom: Color = Color(1, 0.8, 0.35, 0.0)
var bloom_k: float = 1.7
var bloom_rest: float = 0.45
var bloom_flash: float = 0.25
var bloom_chase: float = 6.0
var bloom_boost: float = 0.6
var _bloom: GlyphBloom
## 작은 글자 줄을 붓 그물로 (세종 28, SjBand). 비면 예전 그림 (GlyphInk·GlyphBloom).
var band_look: SjLetterData
## 작은 글자 줄: 몇 번째 줄인가 / 줄 수 (박자마다 한 줄씩 진해진다), 가운데 줄보다 늦게 태어난 초.
var row := 0
var rows := 1
var row_late := 0.0
var _band: SjBand
var wave_r := 0.0  ## 0보다 크면 칠 때마다 가운데에서 여기까지 퍼지는 물결 줄 (GlyphRows)
## 글자 띠 (사용자 12-18 "글자 크기 확 줄이고 띠를 늘려줘"): 판정 점 수 (0 = 글자 수). 그림 글자를 촘촘히 늘려도 판정은 예전 자리·수 그대로.
var hit_count: int = 0
## 그림 글자만 고리에서 바깥(+)·안(-)으로 이만큼(px) 옮겨 그린다 (판정 점은 radius 그대로, 띠의 한 줄).
var draw_offset: float = 0.0
## 이 줄 밑 가는 먹 고리선 (알파 0이면 없음): 글자 밑(가운데 쪽)에 깔리는 밑줄.
var row_line: Color = Color(0, 0, 0, 0)
## 호 조각 (메인 12-20 '고리를 따라 쓰인 문장'): 0보다 크면 글자를 이 수의 조각으로 나눠 조각 안에서 arc_step(라디안) 간격으로 촘촘히,
## 조각 사이는 비움. arc_phase = 조각 시작 각 밀기. tangent = 글자를 고리 접선으로 세움 (윗쪽이 바깥).
var arcs: int = 0
var arc_step: float = 0.0
var arc_phase: float = 0.0
var tangent: bool = false
## 따라가는 적(가운데)도 hit_interval마다 친다. 두 겹 고리의 바깥 고리는 끈다 (피해가 두 배가 되지 않게).
var hit_core: bool = true
## 큰 변형 되울림 (GlyphEcho): 맞힌 자리와 그 글자를 알려 준다. 비면 없음.
var echo: GlyphEcho
## 겹치지 않는 고리 (GlyphSingle, 세종 정음진): 켜면 다른 고리와 적을 나눠 치고, 새 고리와 가까워지면 스러진다.
var single: bool = false
## 두 겹 고리의 짝과, 이것이 바깥 고리인가. 짝끼리는 서로 지우지 않는다.
var partner: OrbitGlyphs
var outer: bool = false
## 켜면 두 겹 고리의 짝끼리는 적을 따로 친다 (한 번 쓴 패의 두 고리, 메인 12-24). 끄면 짝도 한 고리로 센다.
var pair_free: bool = false
var born := 0
var fading := false
var _lit := -INF  # 다시 이어진 나이 (글자가 한 번 또렷해진다)

## 펼치는 때 안쪽 적을 한 번 (GlyphOpen, 정음진 넓게 30): 이 초에 걸쳐 가운데서 고리까지 (0 = 끔), 시작한 나이 (음수 = 끝남), 이미 지나간 적.
var open_time := 0.0
var open_at := 0.0
var opened: Dictionary = {}
var open_paid := false

var hits: int = 0
## 고리가 끝나는 순간 한 번 부른다 (끝난 자리, Vector2) — 세종 글자 갈래 간판 '스물여덟 자'. 비면 없음.
var finale: Callable = Callable()
## 우두머리급이 떨쳐 깰 때 finale 대신 on_shaken.call(떨친 적) (찍히는 글자, 32).
var on_shaken: Callable = Callable()
var _age: float = 0.0
var _last_hit: Dictionary = {}


## 한 번 맞힘 (마지막 한 바퀴는 크게). 우두머리급이고 boss_soft면 피해만 (멈칫·경직·큰 멈춤 없음).
func _hit(en: Enemy, now: float) -> bool:
	if BossShake.spent(self, en): _last_hit.erase(en.get_instance_id()); return false  # 옆 고리는 대장급을 shake_delay초까지만 (친 때를 지워 다른 고리를 안 막는다)
	var soft := boss_soft and CritterSwat.is_boss_tier(en)
	if soft: en.soft_hit = true
	var ok := ctx.tick_hit(en, damage, not soft and now + hit_interval > duration)
	if soft: en.soft_hit = false
	if ok: SjBand.struck(self, en)  # 닿은 쪽 글자가 밝고 커진다 (37)
	return ok


func _note_echo(en: Enemy, i: int) -> void:
	if echo and is_instance_valid(echo) and glyphs != "":
		echo.note(en, glyphs[i % glyphs.length()])


## 작은 글자 줄을 붓 그물로 그리나 (SjBand): 자리·크기·빠르기는 이 고리의 것 그대로.
func band_on() -> bool:
	return band_look != null


func _show_band() -> void:
	var n := glyphs.length()
	if n == 0:
		return
	if _band == null:
		_band = SjBand.make(self, band_look, glyphs, GLYPH_PX * glyph_scale, glyph_stagger * band_look.band_quick, glyph_write * 0.6, glyph_color.a)
	var pts := PackedVector2Array()
	var rot := PackedFloat32Array()
	for i in n:
		pts.append(_glyph_at(i, n))
		if tangent:
			rot.append(_glyph_angle(i, n) + PI * 0.5)
	var beat := SjBand.since(_age + row_late, hit_interval, row, rows)
	var lit := _age - _lit  # 이어진 순간엔 모든 줄이 같이 진해진다
	_band.show_at(pts, rot, _age, lit if beat < 0.0 and lit < hit_interval else minf(beat, lit), duration - _age)


## 마지막으로 쓴 뒤 지난 초 (이어 주면 다시 0부터 — 대장이 떨쳐 내는 때도 여기서 센다).
func age() -> float:
	return _age - maxf(_lit, 0.0)


## 다시 이어 준다: 도는 자리·친 때는 그대로, 지속만 지금부터 p_duration초.
func renew(p_duration: float) -> void:
	born = GlyphSingle.next_born()
	for o in [self] + echoes:
		if is_instance_valid(o):
			o._lit = o._age
			o.duration = maxf(o.duration, o._age + p_duration)
			o.hit_interval = hit_interval


## t초 안에 스러진다 (더 치지 않는다). 끝마무리는 지금 나간다.
func fade_out(t: float) -> void:
	fading = true
	for o in [self] + echoes:
		if is_instance_valid(o):
			o.duration = minf(o.duration, o._age + t)
	fire_finale()


func fire_finale(once: bool = true) -> void:
	if not finale.is_valid():
		return
	var f := finale
	if once:
		finale = Callable()
	f.call(global_position)


## 글자 i가 써진 정도 (0 = 아직, 1 = 다 씀). 순수 계산.
static func write_progress(age: float, i: int, stagger: float, write: float) -> float:
	return clampf((age - stagger * i) / maxf(write, 0.01), 0.0, 1.0)


func glyph_positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := hit_count if hit_count > 0 else maxi(glyphs.length(), 1)
	for i in n:
		out.append(global_position + Vector2.from_angle(_age * spin_speed + TAU * i / n) * radius)
	return out


func _ready() -> void:
	if over_z >= 0:
		z_as_relative = false
		z_index = over_z
	if bloom.a > 0.0 and band_look == null:  # 글자 조각(GlyphInk)보다 먼저 붙여 그 밑에
		_bloom = GlyphBloom.new()
		_bloom.color = bloom
		_bloom.size_px = GLYPH_PX * glyph_scale * bloom_k
		_bloom.rest = bloom_rest
		_bloom.flash_time = bloom_flash
		_bloom.chase_speed = bloom_chase
		_bloom.chase_boost = bloom_boost
		add_child(_bloom)


func _physics_process(delta: float) -> void:
	if is_instance_valid(follow) and follow is Enemy and ctx:
		HeroCues.note_attach(MetaRef.valid(follow) as Enemy, ctx.skill)  # 붙은 고리 (대마도 녹슨 낭인)
	_age += delta
	_write_sounds()
	if follow and is_instance_valid(follow):
		global_position = follow.global_position
	if single and not fading:
		GlyphSingle.settle(self)
	if ctx and not show_only and not fading:
		GlyphOpen.tick(self)
		var now := _age
		var spots := glyph_positions()
		for gi in spots.size():
			for en in ctx.enemies_in_radius(spots[gi], glyph_radius):
				if not en.health.is_alive():
					continue
				var id := en.get_instance_id()
				if now - float(_last_hit.get(id, -INF)) < hit_interval or (single and GlyphSingle.busy(self, id)):
					continue
				_last_hit[id] = now
				if _hit(en, now):
					hits += 1
					_note_echo(en, gi)
		var core: Enemy = follow as Enemy if follow and is_instance_valid(follow) else null  # 적에게 씌운 고리 (세종 SkillAim): 가운데 그 적도 같은 간격으로 맞는다
		if hit_core and core and core.health and core.health.is_alive():
			var cid := core.get_instance_id()
			if now - float(_last_hit.get(cid, -INF)) >= hit_interval and not (single and GlyphSingle.busy(self, cid)):
				_last_hit[cid] = now
				if _hit(core, now):  # 글자와 같은 연속 타격감 (마지막은 크게)
					hits += 1
					_note_echo(core, _last_hit.size())
	if _age >= duration:
		end_now()
	if band_on():
		_show_band()
		if wave_r > 0.0:
			GlyphRows.ripple(self)
		return
	if _strokes_on():
		_draw_strokes(glyphs.length(), clampf((duration - _age) / 0.4, 0.0, 1.0))
	_show_bloom()
	queue_redraw()


## 금빛 번짐 세기 (글자마다): 써진 몫 × 잔잔함 + 다 써진 순간 번쩍 + 차례 불빛. 반환: 그린 글자 수 (시험).
func _show_bloom() -> int:
	if _bloom == null:
		return 0
	var n := glyphs.length()
	var fade := clampf((duration - _age) / 0.4, 0.0, 1.0)
	var pts := PackedVector2Array()
	var al := PackedFloat32Array()
	var every := maxi(n / hit_count, 1) if hit_count > 0 else 1  # 촘촘한 띠: 빛은 판정 점 몫 글자에만 (다 빛나면 금 덩어리)
	for i in n:
		if i % every != 0:
			continue
		var w := write_progress(_age, i, glyph_stagger, glyph_write)
		pts.append(_glyph_at(i, n))
		al.append(GlyphBloom.strength(w, _age - glyph_stagger * i - glyph_write, i, n, _age * bloom_chase,
			bloom_rest, bloom_flash, bloom_boost) * fade)
	_bloom.show_letters(pts, al)
	return n


func _strokes_on() -> bool:
	return stroke_write != null and stroke_write.dot_tex != null and StrokeReveal.enabled and glyphs.length() > 0


## 글자가 써지기 시작할 때마다 '탁' (write_sfx). 반환: 지금까지 낸 수 (시험).
func _write_sounds() -> int:
	var n := maxi(glyphs.length(), 1)
	var every := maxi(n / hit_count, 1) if hit_count > 0 else 1  # 촘촘한 띠: '탁'은 판정 점 수만큼만
	var gap := glyph_stagger * (band_look.band_quick if band_look else 1.0)  # 붓 줄은 빨리 써진다: 소리도 같이
	while _written < n and write_progress(_age, _written, gap, glyph_write) > 0.0:
		if write_sfx != &"" and Feedback.instance and _written % every == 0:
			Feedback.instance.play(write_sfx, 0.0, 1.0 + write_pitch_step * (_written / every))
		_written += 1
	return _written


func _draw() -> void:
	if band_on():
		return
	var fade := clampf((duration - _age) / 0.4, 0.0, 1.0)
	var grow := 1.0 - pow(1.0 - clampf(_age / maxf(draw_in, 0.01), 0.0, 1.0), 3.0)
	if art:  # 고리 그림: 감겨 들며 펼쳐진다
		var s := radius * art_scale * lerpf(0.55, 1.0, grow)
		draw_set_transform(Vector2.ZERO, _age * spin_speed * 0.5 - (1.0 - grow) * 1.2, Vector2.ONE)
		draw_texture_rect(art, Rect2(-s * 0.5, -s * 0.5, s, s), false, Color(1, 1, 1, art_alpha * fade * grow))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif ring_color.a > 0.0:
		InkPaint.ring(self, Vector2.ZERO, radius, Color(ring_color, ring_color.a * fade))
	if row_line.a > 0.0:  # 띠 줄 먹 고리선: 글자보다 먼저 써지며 펼쳐진다
		var under := radius + draw_offset - GLYPH_PX * glyph_scale * 0.55
		InkPaint.ring(self, Vector2.ZERO, under * lerpf(0.85, 1.0, grow), Color(row_line, row_line.a * fade * grow))  # 그림 없을 때는 얇은 붓 고리만 (원판 없음)
	var n := glyphs.length()
	if n == 0:
		return
	if _strokes_on():  # 붓 글자는 조각(GlyphInk)이 그린다 (_physics_process에서 옮김)
		return
	var blot := Feedback.feel_data().splat_art
	var done: Array[int] = []
	for i in n:
		var w := write_progress(_age, i, glyph_stagger, glyph_write)
		if w <= 0.0:
			continue
		if w >= 1.0:
			done.append(i)
			continue
		var p := _glyph_at(i, n)
		if blot:  # 붓이 찍히는 먹 자국 (써지는 동안만)
			var bs := 70.0 * (0.5 + w) * glyph_scale
			draw_texture_rect(blot, Rect2(p - Vector2.ONE * bs * 0.5, Vector2.ONE * bs), false,
				Color(0.08, 0.06, 0.04, 0.7 * (1.0 - w)))
		# 써지며 줄어드는 크기는 늘려 그린다 (글꼴은 GLYPH_PX 하나: 프레임마다 새 크기 글자 그림을 만들지 않게, FxWarmup)
		draw_set_transform(p, 0.0, Vector2.ONE * lerpf(1.7, 1.0, 1.0 - pow(1.0 - w, 3.0)) * glyph_scale)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(-GLYPH_BOX * 0.5, GLYPH_PX * 0.35), glyphs[i], GLYPH_PX,
			Color(glyph_color, glyph_color.a * fade * minf(w * 1.6, 1.0)), GLYPH_BOX, Color(0, 0, 0, 0.7 * fade * w), 5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_written(done, n, fade)


## 다 써진 글자: 변환 하나 안에서 외곽선을 모두, 그다음 글자를 모두 (글자마다 변환·외곽선이 끼면 그리기가 글자마다 갈린다, 12-15 재기).
func _draw_written(done: Array[int], n: int, fade: float) -> void:
	if done.is_empty():
		return
	var k := maxf(glyph_scale, 0.01)
	var off := Vector2(-GLYPH_BOX * 0.5, GLYPH_PX * 0.35)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	for i in done:
		draw_string_outline(UiStyle.TITLE_FONT, _glyph_at(i, n) / k + off, glyphs[i], HORIZONTAL_ALIGNMENT_CENTER, GLYPH_BOX,
			GLYPH_PX, 5, Color(0, 0, 0, 0.7 * fade * glyph_color.a))
	var col := Color(glyph_color, glyph_color.a * fade)
	for i in done:
		draw_string(UiStyle.TITLE_FONT, _glyph_at(i, n) / k + off, glyphs[i], HORIZONTAL_ALIGNMENT_CENTER, GLYPH_BOX, GLYPH_PX, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 붓 획 글자: 먹 밑칠을 모두, 그다음 글자를 모두 (변환 없이 한 그림 — 한 묶음). 써지는 동안 먹빛 → 다 써지면 글자 색.
func _draw_strokes(n: int, fade: float) -> void:
	var d := stroke_write
	if _ink.is_empty():  # 글자 조각: 한지 물칠 → 먹 밑칠 → 글자 (방울은 써지는 동안만 다시 그린다, 12-17 S20)
		for k in [GlyphInk.Kind.WASH, GlyphInk.Kind.UNDER, GlyphInk.Kind.CORE]:
			for i in n:
				_ink.append(GlyphInk.make(self, glyphs[i], GLYPH_PX * glyph_scale, d, k))
	for i in n:
		var w := write_progress(_age, i, glyph_stagger, glyph_write)
		var at := _glyph_at(i, n)
		var col := Color(d.ink).lerp(Color(glyph_color, glyph_color.a), w * w)
		col.a *= fade
		_ink[i].show_at(at, w, Color(d.wash, d.wash.a * fade))
		_ink[n + i].show_at(at, w, Color(d.ink, d.ink.a * fade))
		_ink[2 * n + i].show_at(at, w, col)
		if tangent:
			var rot := _glyph_angle(i, n) + PI * 0.5
			for k in 3:
				_ink[k * n + i].rotation = rot


func _glyph_at(i: int, n: int) -> Vector2:
	return Vector2.from_angle(_glyph_angle(i, n)) * (radius + draw_offset)


## 글자 i의 각: 고르게 한 바퀴, 또는 호 조각(arcs) 안에서 arc_step 간격. 순수 계산 (_age·spin 포함).
func _glyph_angle(i: int, n: int) -> float:
	var base := _age * spin_speed
	if arcs <= 0 or arc_step <= 0.0:
		return base + TAU * i / n
	var m := ceili(float(n) / arcs)
	var s := i / m
	var mm := mini(m, n - s * m)
	return base + arc_phase + TAU * s / arcs + (i % m - (mm - 1) * 0.5) * arc_step


## 우두머리급이 떨쳐 깬다 (BossShake): 겹 줄까지 같이 지우고 끝마무리(finale)는 없다.
func shatter(by: Enemy = null) -> void:
	if by and on_shaken.is_valid():
		on_shaken.call(by)
	for e in echoes:
		if is_instance_valid(e):
			e.queue_free()
	echoes.clear()
	queue_free()


## 고리를 지금 끝낸다: 끝마무리(finale)가 있으면 이 자리에서 한 번 부르고 지운다 (다 돈 때·겹침 상한으로 지울 때 같은 길).
func end_now() -> void:
	fire_finale()
	shatter()
