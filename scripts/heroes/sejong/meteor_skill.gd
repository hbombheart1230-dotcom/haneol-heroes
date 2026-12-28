class_name MeteorSkill
extends SkillDef
## 세종 · 유성(가칭): 대시가 끝난 자리에 별이 떨어져 범위 피해 + 짧은 기절.

@export var delay: float = 0.25
@export var radius: float = 130.0
@export var radius_base: float = 130.0  ## 패 없을 때의 반경 (wide_k)
## 그림(vfx_impact) 끝 = 닿는 끝: 반경 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of) — 해룡참·반격과 같음.
@export var ring_edge_px: float = 20.0
@export var damage: int = 40
@export var stun_time: float = 0.3
## 떨어지는 유성 그림, 크기(px), 떨어지기 시작하는 자리(목표 기준), 그림이 원래 날아가는 방향(도).
@export var fall_art: Texture2D
@export var fall_size: float = 220.0
@export var fall_from: Vector2 = Vector2(320, -620)
@export var fall_angle_deg: float = 135.0
## 패를 고른 유성이 떨어진 자리 (31, BossHitFx): 0장의 금·먹 터짐 그림이 그대로 커지고, 돌이 튄다 (곧은 금빛 줄기는 뺌, 메인 12-26).
@export var land_hit: BossHitData
@export_group("박자 (BeatHits, 본 충격 + 여진)")
## 별이 떨어진 자리의 적마다 타수 (1이면 예전처럼 한 번에): 첫 타가 본 충격(가장 크다), 뒤 타는 땅이 울리는 여진.
## 타 사이(초), 첫 타 비중 (BeatHits: 음수 = 첫 타가 크다).
@export var beats: int = 3
## 이 타수까지는 땅의 여진, 그 위(거듭 별 패)는 타마다 작은 별이 정말 하나씩 더 떨어진다 (같은 별 그림, again_scale 크기).
@export var tremor_beats: int = 3
@export var again_scale: float = 0.6
## 작은 별(거듭 별·유성우)이 떨어지는 초와, 거듭 별이 닿을 때의 작은 터짐 반지름 (0장의 터짐 그림, px) (36).
@export var small_fall: float = 0.25
@export var again_burst: float = 74.0
@export var beat_interval: float = 0.14
@export var beat_first_weight: float = 2.0
@export var beat_sfx: StringName = &"thud"
## 넓게 장 수마다 졸병이 받는 배 (대장·중장·정예는 그대로): 별을 24판 크기로 줄인 몫 (사용자 12-26, 떼 피해는 31만큼). 비면 1.
@export var crowd_by_wide: PackedFloat32Array = PackedFloat32Array()
## 떠도는 별(완성)이 닿는 졸병의 배: 덜 밀려난 졸병이 도는 별에 더 맞아서 본 별의 몫은 작다.
@export var crowd_orbit: float = 1.0
## 넓게 장 수마다 대장·중장·정예가 받는 배 (떠도는 별이 안 닿을 때만): 작아진 별을 더 자주 벗어나는 몫. 비면 1.
@export var boss_by_wide: PackedFloat32Array = PackedFloat32Array()
@export_group("큰 변형 · 유성우")
## 첫 별 뒤에 주변으로 더 떨어지는 작은 별 수.
@export var extra_stars: int = 0
## 작은 별끼리 떨어지는 시차(초)와 떨어지는 그림 크기 배율 (강화 패 점검 #229 "유성우: 떨어지는 그림 없음").
@export var extra_stagger: float = 0.07
@export var extra_fall_scale: float = 0.55
@export_group("변형 (32, MeteorForms·MeteorFormData)")
## 0보다 크면 떠도는 별 대신: 작은 유성이 바깥으로 번지며 쏟아짐 / 돌던 별이 뭉친 큰 유성 하나가 가장 센 적에게 꽂힘. 하나의 피해 = damage × 이 비율.
@export var rain_ratio: float = 0.0
@export var dive_ratio: float = 0.0
@export_group("갈래 간판 · 떠도는 별 (별 갈래 6장, 메인 12-16)")
## 0보다 크면 본 별이 떨어질 때 작은 별 이 수만큼이 orbit_time초 영웅 둘레(orbit_radius)를 돌며 닿는 적을 친다 (OrbitStars).
@export var orbit_stars: int = 0
@export var orbit_time: float = 4.0
@export var orbit_radius: float = 120.0
@export var orbit_damage: int = 10
@export var orbit_interval: float = 0.5
@export var orbit_art: Texture2D
@export var orbit_px: float = 56.0
## 별 그림 크기(px, 0이면 orbit_px)와 붓 꼬리(라디안): 맞는 넓이는 orbit_px 그대로 (메인 12-24 "유성의 절반쯤 + 꼬리 획").
@export var orbit_art_px: float = 0.0
@export var orbit_tail: float = 0.0


## 넓게 패로 넓어진 만큼 그림의 화면 상한도 늘린다 (30: 넓게 2장부터 맞는 자리만 커지고 그림은 그대로이던 것).
func wide_k() -> float:
	return wider_than(radius, radius_base)


## 유성 패를 하나라도 골랐나 (새 착지 그림은 이때만).
func grown() -> bool:
	return GlyphRows.picked(vfx_level)


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var at := SkillAim.point(ctx) if SkillAim.enabled(ctx) else ctx.player.global_position  # 세종: 겨눈 적 자리에
	ctx.foretell(at)  # 떨어질 자리로 불기운이 모인다
	if ctx.fx:  # 떨어질 자리는 내려오는 별과 불기운(foretell)이 알린다 (31: 흰 범위 고리 뺌)
		SejongBrush.fall_in(ctx.fx, ctx.fx.add_fall(fall_art, at + fall_from, at, delay, fall_size, fall_angle_deg))  # 하늘에서 내려오는 유성
	return StarRun.new(self, ctx, at)


## 별 하나: 맞은 적 수. beats > 1이면 본 충격 + 여진 (BeatHits, 기절은 본 충격에). side = 곁 별 (그 거듭 타에는 떨어지는 별이 없어 작은 조각만).
func strike(ctx: SkillContext, at: Vector2, dmg: int, r: float, side := false) -> int:
	var n := 0
	if beats > 1:
		var targets := BeatHits.alive(ctx.enemies_in_radius(at, r))
		var rake := BeatHits.start(ctx, at, targets, dmg, beats, beat_interval, -beat_first_weight, true, beat_sfx, Callable(), Callable(), crowd_share.bind(ctx.player))
		for en in targets:  # 맡긴 뒤 묶는다 (처벌 배율을 먼저 잡는다)
			en.stun(stun_time)
		for b in range(1, beats):
			if b < tremor_beats:
				rake.schedule_fx(beat_interval * b, func() -> void: _tremor(ctx, at, r))
			else:  # 거듭 별: 흔들림은 더하지 않는다
				rake.schedule_fx(beat_interval * b, func() -> void: _again_burst(again_spot(at, b, r), side))
		n = targets.size()
	else:
		for en in ctx.enemies_in_radius(at, r):
			if ctx.hit(en, dmg):
				en.stun(stun_time)
				n += 1
	var drawn := burst_at(ctx, at, r)
	if ctx.fx:
		if fall_art == null:
			ctx.fx.add_slash(at + Vector2(-120, -420), at, 12.0, 0.25, fx_color)
		if range_rings and not drawn:
			ctx.fx.add_ring(at, r, 0.35, Color(1, 1, 1))
	if shake_once > 0.0:
		shake_land()  # 별 하나에 흔들림 한 번 (더하지 않음)
	else:
		ctx.shake(0.2)
	return n


## 정말 도는 별을 만드나: 완성의 별은 남아 있어도 변형을 고르면 그 별이 변형의 별로 쓰인다 (피해 채움과 끝마무리가 함께 본다).
func orbits() -> bool:
	return orbit_stars > 0 and rain_ratio <= 0.0 and dive_ratio <= 0.0


## 도는 별이 이 적에게 닿나: 영웅 둘레의 고리 + 별의 맞는 반지름 + 적 몸 (OrbitStars와 같은 끝). hero가 없으면 닿는 것으로 본다.
func orbit_touches(en: Enemy, hero: Node2D) -> bool:
	return orbits() and (hero == null or en.global_position.distance_to(hero.global_position) <= orbit_radius + orbit_px * 0.5 + SkillContext.edge_of(en))


## 그 적이 받는 몫: 졸병과 대장이 따로, 넓게 장 수의 배 (BeatHits share_of). 도는 별에도 맞을 적만 완성의 줄어든 몫이고,
## 고리 밖의 먼 적은 앞 장의 몫 그대로다 (완성을 골라 약해지지 않게, 아스트라 12-27).
func crowd_share(en: Enemy, hero: Node2D = null) -> float:
	if crowd_by_wide.is_empty() or not SkillRows.packed(vfx_level):
		return 1.0
	var big := StrongestFoe.rank(en) > 0
	if orbit_touches(en, hero):
		return 1.0 if big else crowd_orbit
	var by := boss_by_wide if big else crowd_by_wide
	return 1.0 if by.is_empty() else by[mini(SkillRows.wide_of(vfx_level), by.size() - 1)]


## 떨어진 자리의 터짐 (그림만). 반환: 패를 고른 유성의 솟는 줄기까지 그렸나.
func burst_at(ctx: SkillContext, at: Vector2, r: float) -> bool:
	var keep := vfx_impact
	var drawn := grown() and BossHitFx.play(land_hit, at, r + ring_edge_px) != null
	vfx_impact = SejongBrush.meteor_art(vfx_impact)  # 유성 그림만 사임당 칠함 값으로 (그림만, 12-20)
	var was := ctx.skill  # 늦게 떨어지는 유성 (StarDiveFx): 그사이 다른 기술을 썼어도 유성 그림으로
	ctx.skill = self
	ctx.impact(at, Vector2.ZERO, r, r + ring_edge_px)
	ctx.skill = was
	vfx_impact = keep
	return drawn


## 거듭 별 하나가 닿은 자리: 0장의 터짐을 작게 (그림만 — 소리·흔들림·무대 장치는 본 별이 한 번).
func _again_burst(to: Vector2, side: bool) -> void:
	Feedback.vfx_burst(vfx_hit, to)
	var f := Feedback.instance
	if f and f.decals and not side:  # 터짐 그림만 작게: 본 별의 튀는 조각은 크기를 안 따라 작은 별보다 멀리 퍼진다
		f.decals.burst(SejongBrush.meteor_art(vfx_impact), to, Vector2.ZERO, 0, again_burst * MeteorFalls.size_k(to))


## 순수: b번째 타에 더 떨어지는 작은 별의 자리 (맞는 범위 안에서 돌아가며).
static func again_spot(at: Vector2, b: int, r: float) -> Vector2:
	return at + Vector2.from_angle(2.4 * b) * r * 0.45


## 순수: i번째 곁 별의 자리. 둘레에 고르게. 곁 별이 하나뿐이면(4단계) 터짐이 화면(view) 끝에 걸릴 때 반대편으로 (둘 다 걸리면 덜 나가는 쪽) —
## 여럿(유성우)은 옮기지 않는다: 맞은편에 이미 다른 별이 있어 한 자리에 겹친다 (독립 검토). view가 비면 그대로.
static func extra_spot(at: Vector2, i: int, n: int, r: float, view: Rect2) -> Vector2:
	var way := Vector2.from_angle(TAU * i / maxf(n, 1)) * r * 1.3
	if n > 1 or not view.has_area() or _over(at + way, r * 0.6, view) <= _over(at - way, r * 0.6, view):
		return at + way
	return at - way


## 반지름 r인 원이 화면 밖으로 나가는 길이(px).
static func _over(p: Vector2, r: float, view: Rect2) -> float:
	return maxf(view.position.x - (p.x - r), 0.0) + maxf(p.x + r - view.end.x, 0.0) \
		+ maxf(view.position.y - (p.y - r), 0.0) + maxf(p.y + r - view.end.y, 0.0)


## 별 갈래 간판: 영웅 둘레를 도는 작은 별 (이미 돌고 있으면 새로 바꾼다 — 겹쳐 쌓이지 않게). 반환: 만든 고리 (시험).
func orbit(ctx: SkillContext) -> OrbitStars:
	if orbit_stars <= 0 or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	for n in ctx.player.get_tree().get_nodes_in_group(&"hero_orbit_stars"):
		if n is OrbitStars and (n as OrbitStars).owner_node == ctx.player:
			n.queue_free()
	var o := OrbitStars.make(ctx, orbit_stars, orbit_radius, orbit_time, orbit_damage, orbit_interval, orbit_art, orbit_px)
	o.star_px = orbit_art_px if orbit_art_px > 0.0 else orbit_px
	o.tail = orbit_tail
	o.add_to_group(&"hero_orbit_stars")
	ctx.add_to_world(o, ctx.player.global_position)
	return o


## 여진: 떨어진 자리에서 작은 고리 + 살짝 흔들림.
func _tremor(ctx: SkillContext, at: Vector2, r: float) -> void:
	if ctx.fx and range_rings and not grown():
		ctx.fx.add_ring(at, r * 0.8, 0.3, Color(fx_color, 0.7))
	if shake_once <= 0.0:
		ctx.shake(0.1)


class StarRun extends SkillRun:
	var skill: MeteorSkill
	var ctx: SkillContext
	var at: Vector2
	var left: float
	var extra: int

	var _main_done := false
	var _next_extra := 0
	var _view := Rect2()  # 놓을 때 보이는 화면 (곁 별이 화면 끝에 걸리지 않게)

	func _init(p_skill: MeteorSkill, p_ctx: SkillContext, p_at: Vector2) -> void:
		skill = p_skill
		ctx = p_ctx
		at = p_at
		left = p_skill.delay
		extra = p_skill.extra_stars
		_view = AimView.rect(p_ctx.player, 0.0) if p_ctx and p_ctx.player else Rect2()
		if ctx.fx and skill.fall_art:  # 닿는 때에 맞춰 늦게 출발한다 (MeteorFalls)
			var stars: Array[Vector4] = []
			for b in range(skill.tremor_beats, skill.beats):  # 거듭 별: 타마다 하나씩 더
				var to := MeteorSkill.again_spot(at, b, skill.radius)
				stars.append(Vector4(to.x, to.y, skill.delay + skill.beat_interval * b, skill.again_scale))
			for i in extra:  # 유성우: 본 별 뒤로 시차를 두고
				var to := _extra_at(i)
				stars.append(Vector4(to.x, to.y, skill.delay + skill.extra_stagger * (i + 1), skill.extra_fall_scale))
			MeteorFalls.start(ctx, skill, stars)

	func _extra_at(i: int) -> Vector2:
		return MeteorSkill.extra_spot(at, i, extra, skill.radius, _view)

	func tick(delta: float) -> bool:
		left -= delta
		if left > 0.0 or finished:
			return finished
		if not _main_done:
			_main_done = true
			hits += skill.strike(ctx, at, skill.damage, skill.radius)
			MeteorForms.finish(skill, ctx, at)
		while _next_extra < extra and left <= -skill.extra_stagger * (_next_extra + 1) + 0.0001:
			hits += skill.strike(ctx, _extra_at(_next_extra), roundi(skill.damage * 0.5), skill.radius * 0.6, true)
			_next_extra += 1
		finished = _next_extra >= extra
		return finished
