class_name JeongeumSkill
extends SkillDef
## 세종 · 정음진(가칭): 겨눈 적(SkillAim, 다른 영웅은 몸) 주위에 자모 글자 고리가 돌며 닿는 적에게 계속 피해.

@export var glyphs: String = "ㄱㄴㄷㅁㅅㅇ"
@export var radius: float = 110.0
@export var duration: float = 4.0
@export var damage: int = 10
@export var hit_interval: float = 0.5
## 0보다 크면 펼쳐지는 순간 고리 안 적을 이만큼(px) 바깥으로 날린다 (큰 기술 = 크게 날림, EnemyLaunch).
@export var launch_px: float = 0.0
## 고리 밑에 깔리는 정음 자모 그림 (함께 돈다). 비우면 원판 없이 ring_color 얇은 붓 고리만 (세종 12-15 '나').
@export var ring_art: Texture2D
## 글자 색과 얇은 고리 색 (세종 12-15 '가': 청록·흰빛 — 둥근 금빛 판은 해시계 몫).
@export var glyph_color: Color = UiStyle.GOLD
@export var ring_color: Color = Color(UiStyle.GOLD, 0.25)
## 펼치는 순간 고리 안에 적이 있으면 짧은 멈춤(초, 0이면 없음; 세종 0.04 — 사용자 "펼칠 때 한 방" 2026-11-26).
@export var open_stop: float = 0.0
@export_group("적 위로 (사용자 2026-12-04 숏폼 A)")
## 0 이상이면 글자 고리를 이 절대 z(FxLayer와 같은 5 권장)로 적 위에 그린다. -1이면 예전처럼 무대 순서.
@export var over_z: int = -1
## 글자 크기 배율, 글자가 하나씩 박힐 때 소리와 글자마다 오르는 음높이.
@export var glyph_scale: float = 1.0
@export var write_sfx: StringName = &""
@export var write_pitch_step: float = 0.06
@export_group("4타 마무리로 자주 (사용자 2026-12-06 안 가)")
## 글자 하나의 판정 반경(px, 성장 단계 크기 배율을 받음): 띠 폭 = 2 × (이 값 + 적 몸). 30 → 넓히면 띠에 머무는 적이 는다.
@export var glyph_hit_radius: float = 30.0
## 0보다 크면 이 영웅의 글자 고리가 한꺼번에 이만큼까지 (넘으면 오래된 것부터 지움): 4타가 연타 끝마다 나와도 겹쳐 쌓이지 않게.
@export var max_rings: int = 0
## 켜면 우두머리·중간 우두머리는 글자에 맞아도 멈칫·경직 없이 피해만 (사용자 2026-12-06 "몰아 패고 경직시키고").
@export var boss_soft: bool = false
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
	if max_rings > 0:
		_trim(ctx, max_rings - (2 if outer_radius > 0.0 else 1))
	var inner := _ring(ctx, radius, 3.2, center, follow)
	if burst_glyphs > 0:
		inner.finale = func(at: Vector2) -> void: burst(ctx, at)
	if outer_radius > 0.0:  # 바깥 고리는 가운데 적을 따로 치지 않는다 (두 겹이어도 가운데 적은 한 번씩)
		_ring(ctx, outer_radius, -2.4, center, follow).hit_core = false
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, radius, 0.3, fx_color)
	# 펼치는 순간 고리 안 적 수를 맞은 수로 알린다 (예전 0 → 4타가 헛친 흔들림 0.12·국악 강조음 없음).
	# 피해는 그대로 고리 긁기가 넣는다 (첫 긁기는 같은 순간, 진동 30ms는 SkillDef.first_tick_buzz).
	var caught := ctx.enemies_in_radius(center, maxf(radius, outer_radius)).size()
	if caught > 0 and open_stop > 0.0:
		ctx.hit_stop(open_stop)
	return SkillRun.instant(caught)


## 시전 연출도 고리가 펼쳐지는 자리(겨눈 적)에서 터진다 (영웅 몸에서 터지면 근거리 기술로 보인다).
func cast_point(ctx: SkillContext) -> Vector2:
	return SkillAim.point(ctx) if SkillAim.enabled(ctx) else ctx.player.global_position


func _ring(ctx: SkillContext, r: float, spin: float, at: Vector2, follow: Node2D) -> OrbitGlyphs:
	var o := OrbitGlyphs.new()
	o.ctx = ctx
	o.follow = follow
	o.glyphs = glyphs
	o.radius = r
	o.duration = duration
	o.damage = damage
	o.hit_interval = hit_interval
	o.spin_speed = spin
	o.art = ring_art
	o.glyph_color = glyph_color
	o.ring_color = ring_color
	o.over_z = over_z
	o.glyph_scale = glyph_scale
	o.write_sfx = write_sfx if spin > 0.0 else &""  # 바깥 고리는 소리 없이 (두 번 울리지 않게)
	o.write_pitch_step = write_pitch_step
	o.glyph_radius = glyph_hit_radius
	o.boss_soft = boss_soft
	o.owner_node = ctx.player
	o.add_to_group(OrbitGlyphs.GROUP)
	ctx.add_to_world(o, at)
	return o


## 글자 갈래 간판: at에서 글자 burst_glyphs개가 사방으로 (꿰뚫음). 반환: 쏜 수 (시험).
func burst(ctx: SkillContext, at: Vector2) -> int:
	if burst_glyphs <= 0 or ctx == null or ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return 0
	var n := 0
	for i in burst_glyphs:
		var dir := Vector2.from_angle(TAU * i / float(burst_glyphs))
		var ch := burst_letters[i % burst_letters.length()] if burst_letters != "" else "ㄱ"
		var p := ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
			pr.direction = dir
			pr.speed = burst_speed
			pr.lifetime = burst_life
			pr.pierce = true
			pr.damage = burst_damage
			pr.glyph = ch
			pr.glyph_px = burst_px
			pr.glyph_color = glyph_color)
		if p:
			p.global_position = at
			n += 1
	return n


## 이 영웅의 글자 고리를 keep개만 남기고 오래된 것부터 지운다 (4타마다 고리가 겹쳐 쌓이지 않게).
func _trim(ctx: SkillContext, keep: int) -> void:
	if ctx.player == null or not ctx.player.is_inside_tree():
		return
	var mine: Array[OrbitGlyphs] = []
	for n in ctx.player.get_tree().get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := MetaRef.valid(n) as OrbitGlyphs
		if o and o.owner_node == ctx.player and not o.is_queued_for_deletion():
			mine.append(o)
	mine.sort_custom(func(x: OrbitGlyphs, y: OrbitGlyphs) -> bool: return x.age() > y.age())
	for i in maxi(mine.size() - maxi(keep, 0), 0):
		mine[i].end_now()  # 끝마무리(스물여덟 자)는 지워질 때도 (독립 검토 12-16: 잇단 정음진이 고리를 늘 지워 안 나왔다)
