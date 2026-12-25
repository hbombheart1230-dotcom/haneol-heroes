class_name JeongeumSkill
extends SkillDef
## 세종 · 정음진(가칭): 겨눈 적(SkillAim, 다른 영웅은 몸) 주위에 자모 글자 고리가 돌며 닿는 적에게 계속 피해.

@export var glyphs: String = "ㄱㄴㄷㅁㅅㅇ"
@export var radius: float = 110.0
@export var duration: float = 4.0
@export var damage: int = 10
@export var hit_interval: float = 0.5
## 고리 회전 (rad/s, 가운데 판정 고리 기준). 바깥 고리·띠 줄은 같은 비율 (예전 고정 3.2). 12-21 사용자 '정음진 도는 게 빠르다' → 1.9:
## 적마다 hit_interval(0.5초)이 맞는 간격을 정해 늦춰도 맞는 수는 거의 같다 (글자 6개가 둘레 80%를 덮음, 계산 +1~2%).
@export var spin: float = 3.2
## 0보다 크면 펼쳐지는 순간 고리 안 적을 이만큼(px) 바깥으로 날린다 (큰 기술 = 크게 날림, EnemyLaunch).
@export var launch_px: float = 0.0
## 고리 밑에 깔리는 정음 자모 그림 (함께 돈다). 비우면 원판 없이 ring_color 얇은 붓 고리만 (세종 12-15 '나').
@export var ring_art: Texture2D
## 글자 색과 얇은 고리 색 (기본 금빛; 세종 정음진도 금빛 — 사용자 12-16 "정음진 색상은 이전이 나아", 금 = 무력화 규칙의 사용자 예외. 12-15 청록은 되돌림).
@export var glyph_color: Color = UiStyle.GOLD
@export var ring_color: Color = Color(UiStyle.GOLD, 0.25)
## 펼치는 순간 고리 안에 적이 있으면 짧은 멈춤(초, 0이면 없음; 세종 0.04 — 사용자 "펼칠 때 한 방" 2026-11-26).
@export var open_stop: float = 0.0
@export_group("적 위로 (사용자 2026-12-04 숏폼 A)")
## 0 이상이면 글자 고리를 이 절대 z(FxLayer와 같은 5 권장)로 적 위에 그린다. -1이면 예전처럼 무대 순서.
@export var over_z: int = -1
## 글자 크기 배율, 글자가 하나씩 박힐 때 소리와 글자마다 오르는 음높이.
@export var glyph_scale: float = 1.0
## 띠 줄 자리(band_offsets)를 잴 때 쓰는 글자 크기 배율 (0이면 glyph_scale). 그림 글자만 줄여도 띠 줄 수·자리가 안 바뀌게 따로 둔다 (12-21).
@export var band_glyph_scale: float = 0.0
@export var write_sfx: StringName = &""
@export var write_pitch_step: float = 0.06
@export_group("4타 마무리로 자주 (사용자 2026-12-06 안 가)")
## 글자 하나의 판정 반경(px, 성장 단계 크기 배율을 받음): 띠 폭 = 2 × (이 값 + 적 몸). 30 → 넓히면 띠에 머무는 적이 는다.
@export var glyph_hit_radius: float = 30.0
## 넓게를 고른 고리가 펼쳐질 때 안쪽 적을 한 번 치며 지나가는 초 (GlyphOpen, 대장이 떨쳐 내는 0.25초보다 짧게). 0이면 끔.
@export var open_time: float = 0.15
## 0보다 크면 이 영웅의 글자 고리가 한꺼번에 이만큼까지 (넘으면 오래된 것부터 지움): 4타가 연타 끝마다 나와도 겹쳐 쌓이지 않게.
@export var max_rings: int = 0
## 켜면 고리가 겹치지 않는다 (GlyphSingle, 사용자 12-24): 걸린 적에게 또 쓰면 있던 고리를 잇고, 가까운 앞 고리는 스러지고, 한 적은 한 고리에만.
@export var single: bool = false
@export var pair_free: bool = false
## 켜면 우두머리·중간 우두머리는 글자에 맞아도 멈칫·경직 없이 피해만 (사용자 2026-12-06 "몰아 패고 경직시키고").
@export var boss_soft: bool = false
@export_group("넓게 바깥 띠 (31, 메인 12-25)")
## 넓게 패가 쌓는 바깥 띠 폭(px). 고리는 밖으로 옮기지 않고 안쪽 자리는 그대로, 이만큼 바깥으로 맞는 띠가 두꺼워진다 (GlyphWideBand).
@export var wide_px: float = 0.0
@export_group("완성 (정음진, 메인 12-25)")
## 0보다 크면 이 경지(flair) 이상 완성에서 곧은 노란 부챗살을 뺀다: 시전 별 터짐(vfx_cast)과 맞는 자리 줄기(HitImpact 3줄). 판정·피해는 그대로. 0이면 끔.
@export var no_fans_from_flair: int = 0
@export_group("붓 글자 줄 (28)")
## 있으면 글자 줄을 붓 그물로 그린다 (SjBand): 크기·겹·빠르기는 이 자료 그대로, 써지는 법과 박자만. 비면 예전 그림.
@export var letters: SjLetterData
@export_group("큰 변형 · 두 겹 고리")
## 0보다 크면 이 반경으로 바깥 고리가 하나 더 (반대로 돈다).
@export var outer_radius: float = 0.0
@export_group("갈래 간판 · 스물여덟 자 (글자 갈래 6장, 메인 12-16)")
## 0보다 크면 안 고리가 끝날 때 그 자리에서 훈민정음 글자 이 수만큼이 사방으로 날아가 닿는 적을 꿰뚫어 친다.
@export var burst_glyphs: int = 0
@export var burst_letters: String = "ㄱㅋㆁㄷㅌㄴㅂㅍㅁㅈㅊㅅㆆㅎㅇㄹㅿㆍㅡㅣㅗㅏㅜㅓㅛㅑㅠㅕ"
@export var burst_speed: float = 560.0
@export var burst_life: float = 0.7
@export var burst_damage: int = 12
@export var burst_px: int = 56
## 있으면 스물여덟 자가 고리 자리에서 바른 획순으로 붓으로 써지고 옅게 빛난 뒤 날아간다 (GlyphWriter, 세종 붓 연출 12-16).
## 글자 그림은 GlyphWriter 한 노드가 한 묶음으로 (탄은 숨기고 판정만). 비우면 예전처럼 바로 날아가는 글꼴 글자.
@export var stroke_write: GlyphWriteData
@export_group("변형 (32, JeongForms·JeongFormData)")
## 0보다 크면 스물여덟 자 대신: 큰 글자들이 휘돌며 쓸고 나감 / 획이 가장 센 적에게 모여 한 글자로 찍힘. 피해 = damage × 이 비율.
@export var gale_ratio: float = 0.0
@export var stamp_ratio: float = 0.0
@export_group("큰 변형 · 되울림 (패 v4)")
## 0보다 크면 글자에 맞은 자리에 echo_wait초 뒤 같은 획이 이 수만큼 더 그어져 다시 친다 (GlyphEcho). 한 번의 피해 = damage × echo_frac.
## 같은 적은 echo_enemy_gap초마다 한 번, 졸병은 세종 반대쪽으로 echo_push px 밀림, 한꺼번에 기다리는 자리는 echo_max개까지.
@export var echo_hits: int = 0
@export var echo_wait: float = 0.6
@export var echo_frac: float = 0.3
@export var echo_enemy_gap: float = 0.8
@export var echo_push: float = 40.0
@export var echo_max: int = 10
@export_group("효과 손질 12-17 '새로' (세종 효과)")
## 글자 금빛 번짐 (알파 0이면 없음, GlyphBloom): 다 써지는 순간 번쩍 → 잔잔한 빛, 차례 불빛이 고리를 돈다. 그림만.
@export var bloom: Color = Color(1, 0.8, 0.35, 0.0)
@export var bloom_k: float = 1.7
@export var bloom_rest: float = 0.45
@export var bloom_chase: float = 6.0
@export var bloom_boost: float = 0.6
## 단계마다 보이기만 하는 고리 수 (0~4 단계, 판정·피해 없음): 고리 수 1/2/3 = [0, 0, 1, 2, 2]. 비면 없음.
@export var echo_rings_by_stage: PackedInt32Array = PackedInt32Array()
## 겹 고리마다 글자 (모자라면 마지막), 반경 배율 차이, 글자 크기 배율, 써지기 시작 늦춤(초, 겹마다).
@export var echo_glyphs: PackedStringArray = PackedStringArray(["ㅏㅓㅗㅜㅡㅣ", "ㅋㅌㅍㅎㅊㅈ"])
@export var echo_step: float = 0.42
@export var echo_scale: float = 0.85
@export var echo_delay: float = 0.18
@export_group("글자 띠 (사용자 12-18 '글자 크기 확 줄이고 띠를 늘려줘')")
## 0보다 크면 고리가 한 줄이 아니라 띠: 가운데 고리 + 겹 고리(echo_rings_by_stage)가 같은 반경 안팎으로 이 간격(px)씩 겹친 줄.
## 판정은 가운데 고리 그대로 (반경·글자 판정 점 수·glyph_hit_radius 같음) — 줄은 그림만.
@export var band_gap: float = 0.0
## 0보다 크면 줄마다 글자를 이 간격(px, 고리 둘레)으로 촘촘히 놓는다 (글자 줄을 되풀이). 판정 점 수는 그대로.
@export var band_spacing: float = 0.0
## 바깥 겹(판정 겹 밖)의 글자 간격(px, 0이면 band_spacing): 크게 잡으면 바깥 겹 글자가 준다 (사용자 12-20 "글자 빽빽한 거 좀 줄여").
@export var band_outer_spacing: float = 0.0
## 띠의 바깥 줄 글자 진하기 (가운데 줄 1.0). 띠 줄은 모두 가운데 고리와 같은 방향·빠르기로 돈다 (한 띠로 읽히게).
@export var band_alpha: float = 0.65
## 줄마다 밑에 까는 가는 먹 고리선 (알파 0이면 없음): 글자 줄이 '깔개'가 아니라 또렷한 원으로 읽히게 (메인 12-18 기준).
@export var band_line: Color = Color(0, 0, 0, 0)
## 띠가 들어갈 자리: 바깥 줄 글자 끝이 radius + band_reach(px)를 넘지 않고, 안쪽 줄 글자 끝이 가운데에서 band_clear(px) 안으로
## 들어오지 않는다 (가운데 적·영웅을 덮지 않게). 안 들어가는 줄은 뺀다 (4줄이 안 들어가면 3줄).
@export var band_reach: float = 140.0
@export var band_clear: float = 45.0
## 호 조각 (메인 12-20): 줄마다 조각 수, 단계별 둘레 중 글자가 차지하는 몫(0~4단계, 비면 1 = 한 바퀴), 단계별 바깥 줄 진하기(비면 band_alpha).
## 글자는 band_spacing 간격으로 고리 접선에 세워 '고리를 따라 쓰인 문장'처럼.
@export var band_arcs: int = 0
@export var band_fill_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var band_alpha_by_stage: PackedFloat32Array = PackedFloat32Array()
## 켜면 띠 줄이 모두 가운데 고리와 같이 돈다. 끄면 20.15 겹 고리처럼 번갈아 반대로 (겹 경계가 보이게, 사용자 12-20 '비율 맞춰 겹쌓고').
@export var band_same_spin: bool = true


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	# 세종 (SkillAim): 고리가 겨눈 적에게 씌워져 그 적을 따라다닌다 (적이 없으면 앞쪽 기본 거리에 선다).
	var aimed := SkillAim.enabled(ctx)
	var foe := SkillAim.target(ctx) if aimed else null
	var center := SkillAim.point_for(ctx, foe) if aimed else ctx.player.global_position
	var follow: Node2D = foe if aimed and foe and center.distance_to(foe.global_position) < 1.0 else null
	if not aimed:
		follow = ctx.player
	if launch_px > 0.0:  # 글자 고리가 퍼지며 밀어낸다
		for en in ctx.enemies_in_radius(center, radius):
			if en != foe:
				ComboSteps.push_out(en, center, launch_px, 0.0)
	if single and ctx.player.is_inside_tree():
		var old := GlyphSingle.same(GlyphSingle.live(ctx.player.get_tree()), self, follow, center)
		if old:
			GlyphSingle.renew(old, self, ctx)
			GlyphWideBand.attach(old, wide_px)
			return _opened(ctx, center)
	var gone: Array[OrbitGlyphs] = []
	if max_rings > 0:
		gone = _trim(ctx, max_rings - (2 if outer_radius > 0.0 else 1))
	var inner := _ring(ctx, radius, spin, center, follow)
	if echo_hits > 0:
		inner.echo = GlyphEcho.make(ctx, self)
		inner.tree_exiting.connect(inner.echo.close)
	if JeongForms.has_finish(self):
		inner.finale = func(at: Vector2) -> void: JeongForms.finish(self, ctx, at)
	if outer_radius > 0.0:  # 바깥 고리는 가운데 적을 따로 치지 않는다 (두 겹이어도 가운데 적은 한 번씩)
		var wide := _ring(ctx, outer_radius, -spin * 0.75, center, follow)
		wide.hit_core = false
		wide.outer = true
		wide.partner = inner
		inner.partner = wide
	echo_rings(ctx, inner, center, follow)
	if single:
		for x in gone:
			GlyphSingle.inherit(inner, x)
		GlyphSingle.settle(inner)
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, radius, 0.3, fx_color)
	return _opened(ctx, center)


func no_fans() -> bool:
	return no_fans_from_flair > 0 and SkillRows.packed(vfx_level) and SkillRows.flair_of(vfx_level) >= no_fans_from_flair


## 완성: 맞는 자리의 곧은 노란 줄기(HitImpact 3줄)를 뺀다 (판정·피해는 그대로).
func effective_hit_style() -> int:
	return 6 if no_fans() else hit_style


func skips_cast_burst() -> bool:
	return no_fans()


func _opened(ctx: SkillContext, center: Vector2) -> SkillRun:
	# 펼치는 순간 고리 안 적 수를 맞은 수로 알린다 (예전 0 → 4타가 헛친 흔들림 0.12·국악 강조음 없음).
	# 피해는 그대로 고리 긁기가 넣는다 (첫 긁기는 같은 순간, 진동 30ms는 SkillDef.first_tick_buzz).
	var caught := ctx.enemies_in_radius(center, maxf(radius, outer_radius)).size()
	if caught > 0 and open_stop > 0.0:
		ctx.hit_stop(open_stop)
	return SkillRun.instant(caught)


## 시전 연출도 고리가 펼쳐지는 자리(겨눈 적)에서 터진다 (영웅 몸에서 터지면 근거리 기술로 보인다).
func cast_point(ctx: SkillContext) -> Vector2:
	return SkillAim.point(ctx) if SkillAim.enabled(ctx) else ctx.player.global_position


func _ring(ctx: SkillContext, r: float, turn: float, at: Vector2, follow: Node2D) -> OrbitGlyphs:
	var o := OrbitGlyphs.new()
	o.ctx = ctx
	o.follow = follow
	o.glyphs = glyphs
	o.radius = r
	o.duration = duration
	o.damage = damage
	o.hit_interval = hit_interval
	o.spin_speed = turn
	o.art = ring_art
	o.glyph_color = glyph_color
	o.ring_color = ring_color
	o.over_z = over_z
	o.glyph_scale = glyph_scale
	o.write_sfx = write_sfx if turn > 0.0 else &""  # 바깥 고리는 소리 없이 (두 번 울리지 않게)
	o.write_pitch_step = write_pitch_step
	o.band_look = letters
	o.glyph_radius = glyph_hit_radius
	o.boss_soft = boss_soft
	o.stroke_write = stroke_write
	o.owner_node = ctx.player
	o.bloom = bloom
	o.bloom_k = bloom_k
	o.bloom_rest = bloom_rest
	o.bloom_chase = bloom_chase
	o.bloom_boost = bloom_boost
	if band_gap > 0.0 and is_equal_approx(r, radius):  # 띠의 판정 줄 (판정은 radius·글자 수 그대로)
		_band_row(o, glyphs, 0.0, 0)
		o.row_line = band_line
	o.open_time = open_time if SkillRows.packed(vfx_level) and SkillRows.wide_of(vfx_level) > 0 else 0.0  # 넓게를 고른 고리만 (0장은 그대로)
	o.single = single
	o.pair_free = pair_free
	o.born = GlyphSingle.next_born()
	o.add_to_group(OrbitGlyphs.GROUP)
	ctx.add_to_world(o, at)
	return o


## 단계 겹 고리 (보이기만, echo_rings_by_stage): 가운데 고리 바깥으로 번갈아 반대로 돌고, 가운데 고리가 끝나면 같이 지워진다.
## 겹침 상한(GROUP)에 들지 않는다. 반환: 만든 수 (시험).
## 순수: 겹 줄의 시작 나이 = 안쪽 고리 나이 - 늦춤. 처음 펼칠 때(안쪽 0)는 -늦춤, 도는 중에 패를 골라 줄을 다시 만들 때는 안쪽 박자와 같게 (줄 박자 = 나이 + row_late = 안쪽 나이).
static func echo_age(inner_age: float, late: float) -> float:
	return inner_age - late


func echo_rings(ctx: SkillContext, inner: OrbitGlyphs, at: Vector2, follow: Node2D) -> int:
	GlyphWideBand.attach(inner, wide_px)  # 줄 그림이 띠 폭을 읽는다 (GlyphRows.dress)
	var n := GrowthStep.n(echo_rings_by_stage, vfx_level, 0)
	inner.set_meta(&"level", vfx_level)
	if band_gap > 0.0 and GlyphRows.picked(vfx_level):
		GlyphRows.thin(inner, GlyphRows.THIN)  # 큰 글자가 앞에 서게
	var offs := band_offsets(n + 1) if band_gap > 0.0 else PackedFloat32Array()
	if band_gap > 0.0:
		offs = GlyphRows.seats(offs, vfx_level)
		n = offs.size()
		if not inner.has_meta(&"boosted") and GlyphRows.boost_inner(inner, vfx_level, n + 1):  # 31: 안쪽 줄 글자도 키워 두 줄이 한 기술로 보이게
			inner.set_meta(&"boosted", true)
	for k in n:
		var o := OrbitGlyphs.new()
		o.ctx = ctx
		o.show_only = true
		o.follow = follow
		o.glyphs = echo_glyphs[mini(k, echo_glyphs.size() - 1)] if not echo_glyphs.is_empty() else glyphs
		o.radius = radius * (1.0 + echo_step * (k + 1))
		if band_gap > 0.0:  # 띠: 가운데 줄을 뺀 나머지 줄 자리로
			o.radius = radius + offs[k]
			_band_row(o, o.glyphs, 0.0, k + 1)
			o.row_line = band_line
		o.duration = inner.duration  # 안쪽 고리가 이어져 늘었으면 같이 (처음 펼칠 땐 duration 그대로)
		o.spin_speed = -spin * 0.75 if k % 2 == 0 else spin * 0.6
		o.glyph_color = glyph_color
		if band_gap > 0.0:  # 띠: 한 덩어리로 같이 돌고, 바깥 줄은 옅게
			if band_same_spin:
				o.spin_speed = spin
			o.glyph_color = Color(glyph_color, glyph_color.a * _stage_f(band_alpha_by_stage, band_alpha))
		o.ring_color = Color(ring_color, 0.0 if band_gap > 0.0 else ring_color.a * 0.6)  # 띠는 얇은 고리 하나만
		o.over_z = over_z
		o.glyph_scale = glyph_scale * echo_scale
		o.stroke_write = stroke_write
		o.owner_node = ctx.player
		o.bloom = Color(bloom, 0.0 if band_gap > 0.0 else bloom.a * 0.7)  # 띠: 빛은 가운데 줄 판정 점에만
		o.bloom_k = bloom_k
		o.bloom_rest = bloom_rest
		o.bloom_chase = -bloom_chase if k % 2 == 0 else bloom_chase
		o.bloom_boost = bloom_boost
		var late := echo_delay * (k + 1) * (letters.band_quick if letters else 1.0)
		o.set("_age", echo_age(float(inner.get("_age")), late))  # 가운데 고리 뒤에 차례로 써진다 (도는 중에 다시 만들어도 안쪽 나이에 맞춤)
		ctx.add_to_world(o, at)
		o.band_look = letters
		o.hit_interval = hit_interval
		o.row = k + 1
		o.rows = n + 1
		o.row_late = late
		if band_gap > 0.0:
			GlyphRows.dress(o, inner, vfx_level, k)
		inner.rows = n + 1
		inner.echoes.append(o)
	return n


## 글자 갈래 간판: at에서 글자 burst_glyphs개가 사방으로 (꿰뚫음). 반환: 쏜 수 (시험).
func burst(ctx: SkillContext, at: Vector2) -> int:
	if burst_glyphs <= 0 or ctx == null or ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return 0
	var w := stroke_write if stroke_write and StrokeReveal.enabled else null
	var writer: GlyphWriter = null
	var hold := 0.0
	if w:
		writer = GlyphWriter.new()
		writer.data = w
		writer.color = glyph_color
		writer.px = burst_px * w.size_k
		writer.fly_life = burst_life
		writer.look = letters
		hold = w.launch_at(burst_glyphs)
	var n := 0
	for i in burst_glyphs:
		var dir := Vector2.from_angle(TAU * i / float(burst_glyphs))
		var ch := burst_letters[i % burst_letters.length()] if burst_letters != "" else "ㄱ"
		var from := at + (dir * (w.radii.x if i % 2 == 0 else w.radii.y) if w else Vector2.ZERO)
		var p := ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
			pr.direction = dir
			pr.speed = 0.0 if w else burst_speed  # 써지는 동안 제자리 (판정 끔), 다 써지면 GlyphWriter가 놓아 준다
			pr.lifetime = burst_life + hold
			pr.pierce = true
			pr.damage = burst_damage
			pr.glyph = ch
			pr.glyph_px = burst_px
			pr.glyph_color = glyph_color)
		if p:
			p.global_position = from
			n += 1
			if writer:
				p.monitoring = false  # 다음 물리 틱 전이라 써지는 동안 아무도 안 맞는다
				p.visible = false  # 그림은 GlyphWriter가
				writer.letters.append({"ch": ch, "at": from - at, "shot": weakref(p)})
	if writer:
		var spd := burst_speed
		writer.on_launch = func() -> void:
			for l: Dictionary in writer.letters:
				var pr := MetaRef.valid((l["shot"] as WeakRef).get_ref()) as Projectile
				if pr:
					pr.speed = spd
					pr.set_deferred("monitoring", true)
		ctx.add_to_world(writer, at)
		writer.z_as_relative = false
		writer.z_index = over_z if over_z >= 0 else 5  # 글자 고리와 같은 층 (적 위)
	return n


## 이 영웅의 글자 고리를 keep개만 남기고 오래된 것부터 지운다 (4타마다 고리가 겹쳐 쌓이지 않게).
## single이면 스러지게 하고, 지운 고리를 돌려준다 (친 때를 새 고리가 잇게).
func _trim(ctx: SkillContext, keep: int) -> Array[OrbitGlyphs]:
	var mine: Array[OrbitGlyphs] = []
	if ctx.player == null or not ctx.player.is_inside_tree():
		return mine
	for n in ctx.player.get_tree().get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := MetaRef.valid(n) as OrbitGlyphs
		if o and o.owner_node == ctx.player and not o.fading and not o.is_queued_for_deletion():
			mine.append(o)
	mine.sort_custom(func(x: OrbitGlyphs, y: OrbitGlyphs) -> bool: return x.age() > y.age())
	mine.resize(maxi(mine.size() - maxi(keep, 0), 0))
	for o in mine:
		if single:
			o.fade_out(GlyphSingle.FADE)
			continue
		o.end_now()  # 끝마무리(스물여덟 자)는 지워질 때도 (독립 검토 12-16: 잇단 정음진이 고리를 늘 지워 안 나왔다)
	return mine


## 띠 줄 자리 (판정 고리 = 0을 뺀 나머지 줄의 반경 차이 px, rows-1개까지): 바깥 1, 안 1, 바깥 2, 안 2 … 차례로
## 들어가는 것만 (band_reach·band_clear). 순수 계산.
func band_offsets(rows: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var half := OrbitGlyphs.GLYPH_PX * (band_glyph_scale if band_glyph_scale > 0.0 else glyph_scale) * 0.5
	for k in range(1, rows + 1):
		if out.size() >= rows - 1:
			break
		if k * band_gap + half <= band_reach:
			out.append(k * band_gap)
		if out.size() < rows - 1 and radius - k * band_gap - half >= band_clear:
			out.append(-k * band_gap)
	return out


## 한 줄을 촘촘한 글자로: 둘레 / band_spacing 만큼 글자를 되풀이하고, 판정 점은 원래 글자 수, 다 써지는 시간은 예전 6자와 같게.
func _band_row(o: OrbitGlyphs, base: String, off: float, row: int) -> void:
	o.hit_count = glyphs.length()
	o.draw_offset = off
	if band_spacing <= 0.0 or base.is_empty():
		return
	var r := maxf(o.radius + off, 1.0)
	var sp := band_outer_spacing if row > 0 and band_outer_spacing > 0.0 else band_spacing
	var n := maxi(base.length(), roundi(TAU * r * _stage_f(band_fill_by_stage, 1.0) / sp))
	if band_arcs > 0:  # 호 조각: 조각마다 같은 수, 접선으로 세움, 줄마다 조각 자리를 반 칸씩 엇갈림
		n = maxi(n / band_arcs, 1) * band_arcs
		o.arcs = band_arcs
		o.arc_step = band_spacing / r
		o.arc_phase = PI / band_arcs * row
		o.tangent = true
	var s := ""
	for i in n:
		s += base[i % base.length()]
	o.glyphs = s
	o.glyph_stagger *= float(glyphs.length()) / n


## 단계별 값 (비면 def).
func _stage_f(arr: PackedFloat32Array, def: float) -> float:
	return def if arr.is_empty() else arr[mini(GrowthStep.stage(vfx_level), arr.size() - 1)]
