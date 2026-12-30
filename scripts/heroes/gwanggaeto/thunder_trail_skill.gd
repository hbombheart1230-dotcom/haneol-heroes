class_name ThunderTrailSkill
extends SkillDef
## 광개토대왕 · 벽력돌파(가칭): 방금 돌격한 경로를 한 박자 뒤 천둥이 따라 내리친다.
## 천둥은 우르릉-쾅 (beats번, BeatHits): 가는 번개가 먼저 긁고 굵은 벼락이 크게. 총 피해는 그대로 나눔.

@export var delay: float = 0.3
@export var width: float = 110.0
@export var damage: int = 35
## 대시 경로가 이보다 짧으면 바라보는 방향으로 이 길이를 쓴다.
@export var min_length: float = 200.0
@export_group("박자 (BeatHits, 우르릉-쾅)")
## 적마다 타수 (1이면 예전처럼 한 번에), 타 사이(초), 마지막 타 비중.
@export var beats: int = 2
@export var beat_interval: float = 0.12
@export var beat_last_weight: float = 2.0
@export var beat_sfx: StringName = &"mat_lightning"
@export_group("큰 변형 · 감전 지대")
## 0보다 크면 내리친 경로 가운데에 이 시간(초) 감전 지대가 남는다.
@export var field_time: float = 0.0
@export var field_reach: PackedFloat32Array = PackedFloat32Array()  ## 넓게 0~4장의 지대 반지름 (px, 비면 길 폭). 줄이려던 것은 줄기의 폭이지 지대가 아니다 (12-26)
@export var field_damage: int = 12
## 0보다 크면 (변형 꽂히는 벼락) 남은 전기가 길 끝으로 몰려와 이 안(px)의 가장 센 적에게 한 번 꽂힌다: 피해 = field_damage × field_final_hits.
@export var field_final: float = 0.0
@export var field_final_hits: float = 19.5
@export var field_final_share: float = 0.5  ## 꽂힌 적 둘레와 창길의 적이 받는 몫
## 0보다 크면 (변형 남은 벼락) 달려간 벼락이 길에 남아 길 폭의 이 배 안을 네 번 더 친다 (ShockTrailZone).
@export var field_spread: float = 0.0
@export var field_shares := PackedFloat32Array([5.7, 3.0, 2.0, 2.0])  ## 한 번 = field_damage × (졸병 · 정예 · 중장 · 대장)
@export_group("끌어모으기 (사용자 2026-11-29: 내닫은 뒤 끌어당기고 단단해짐)")
## 0보다 크면 벽력돌파가 나가는 순간 내닫은 길에서 이 거리(px) 안 적을 길 위 가장 가까운 점으로 끈다 (천둥이 모인 적에 맞는다).
@export var gather_radius: float = 0.0
## 끄는 거리 상한 (px). 끌기는 큰 기술 "크게 날리기"(ComboSteps.launch, 정해진 거리·곡선)를 그대로 쓴다:
## 적 knockback_scale × 갑옷 poise가 곱해져 무거운 적은 덜, 우두머리·갑옷 정예는 끌리지 않는다.
@export var gather_max_px: float = 160.0
## 끌어당긴 직후 단단해짐: brace_time초 받는 피해 × brace_mult (HeroBrace, 금빛 테두리). brace_invuln초 무적 (0이면 없음).
@export var brace_time: float = 0.0
@export var brace_mult: float = 1.0
@export var brace_invuln: float = 0.0
## 단단해짐 테두리 색 (알파 0 = 회피 금테 색 그대로). 사용자 고름 기다림 (추천: 벽력에 맞춘 푸른 흰빛).
@export var brace_rim_color: Color = Color(0, 0, 0, 0)
## 끌리는 방향 먹선 (적마다, 많으면 앞의 몇만).
@export var gather_line_color: Color = Color(0.08, 0.07, 0.12, 0.7)
@export var gather_lines_max: int = 8
## 끌기가 보이게 (사용자 2026-11-30 "끌어당기기가 안 보인다"): 먹선 굵기(px), 끌리는 동안 뜨는 높이(px),
## 끄는 순간 짧은 멈춤(초, 0이면 없음)과 소리 (비면 없음). 하나라도 끌었을 때만.
@export var gather_line_width: float = 4.0
@export var gather_lift_px: float = 0.0
@export var gather_stop: float = 0.0
@export var gather_sfx: StringName = &""
@export_group("끌린 뒤 천둥 (사용자 시험판 8: 끌리는 순간 다 죽어 끌림이 안 보임)")
## 켜면 천둥을 끌린 적이 다 내려앉은 뒤로 미룬다 (끌기 시간 = CombatFeelData big_push_hold + big_push_time).
## 내려앉는 순간 land_hold초 그 자리에 묶고(한데 모인 모습) 먹 고리(land_ring px)·멈춤(land_stop초), 그 뒤 land_gap초에 천둥.
## 끄면 예전대로 delay초에 친다. 끈 적이 없으면 늘 예전대로.
@export var wait_landing: bool = false
@export var land_gap: float = 0.12
@export var land_hold: float = 0.0
@export var land_ring: float = 0.0
@export var land_stop: float = 0.0
@export_group("내닫는 순간 먹 번개 (사용자 2026-12-04 숏폼 A)")
## 0보다 크면 내닫는 순간 길이 어두워지며 가늘게 갈라진다 (GwStorm.path_open, 천둥은 그대로 한 박자 뒤): 첫 1초가 비지 않게. 그림만.
@export var dash_ink_width: float = 0.0
@export var dash_ink_shake: float = 0.0
@export var dash_ink_sfx: StringName = &""
@export_group("갈래 간판 · 벼락 길 (벼락 갈래 6장, 메인 12-16)")
## 0보다 크면 천둥이 칠 때 길 위에 낙뢰(차지 기술 LightningSkill)의 벼락을 이 수만큼 차례로 떨군다 (피해·그림은 낙뢰 데이터).
@export var path_bolts: int = 0
@export var path_bolt_beat: float = 0.1
@export var path_bolt_wait: float = 0.34  ## 천둥이 길을 태운 뒤 첫 벼락까지 (초)


## 감전 지대의 반지름 (길 폭과 따로, 넓게 장 수마다).
func field_wide() -> float:
	return width if field_reach.is_empty() else field_reach[mini(SkillGrowthData.get_default().wide_cards(vfx_level), field_reach.size() - 1)]


## 완성 (길에 전기가 남는 넓은 벼락): 완성의 획을 쓰고, 땅의 먹 얼룩은 없다.
func fills_road() -> bool:
	return field_time > 0.0 and width >= GwStroke.FILL_FROM


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var b := ctx.player.global_position
	var a := ctx.player.dash_start_position()
	if a.distance_to(b) < min_length:
		a = b - ctx.player.facing * min_length
	ctx.foretell((a + b) * 0.5)  # 예고: 길 가운데로 번개 기운이 모인다
	ink_line(ctx, a, b)
	var pulled: Array = []
	gather(ctx, a, b, pulled)
	var run := TrailRun.new(self, ctx, a, b)
	if wait_landing and not pulled.is_empty():
		var f := Feedback.feel_data()
		run.pulled = pulled
		run.land_left = f.big_push_hold + f.big_push_time  # 끌림이 다 끝날 때
		run.left = maxf(run.land_left, 0.0)
	return run


## 내닫는 순간 먹 번개 (dash_ink_width > 0). 반환: 그었는지 (시험).
func ink_line(ctx: SkillContext, a: Vector2, b: Vector2) -> bool:
	if dash_ink_width <= 0.0 or ctx.fx == null:
		return false
	var storm := _storm(ctx)
	if storm:
		storm.path_open(a, b, width, not fills_road(), CLEAR.x if clears_road() else 1.3)
	if dash_ink_shake > 0.0:
		ctx.shake(dash_ink_shake)
	if dash_ink_sfx != &"" and Feedback.instance:
		Feedback.instance.play(dash_ink_sfx, 0.0)
	return true


## 그림 층 (장면이 넘어가 사라졌으면 null).
func _storm(ctx: SkillContext) -> GwStorm:
	return GwStorm.of(ctx.fx) if is_instance_valid(ctx.fx) else null


## 끌어모으기 + 단단해짐. 끈 적 수를 돌려준다 (시험).
func gather(ctx: SkillContext, a: Vector2, b: Vector2, out: Array = []) -> int:
	var n := 0
	if gather_radius > 0.0:
		for en in BeatHits.alive(ctx.enemies_near_segment(a, b, gather_radius)):
			HeroCues.note_pull(en, ctx.skill)  # 끌기 판정에 듦 (요동 돌격 기병, 끌리지 않는 정예도)
			var to := Geometry2D.get_closest_point_to_segment(en.global_position, a, b) - en.global_position
			if to.length() < 1.0:
				continue
			ComboSteps.launch(en, to, minf(to.length(), gather_max_px), gather_lift_px)
			if not en.launch.active():  # 우두머리·갑옷 정예: 끌리지 않는다 (먹선도 없음)
				continue
			if ctx.fx and n < gather_lines_max:
				ctx.fx.add_slash(en.global_position, en.global_position + to, gather_line_width, delay, gather_line_color)  # 끌리는 먹선
			out.append(en)
			n += 1
		if n > 0 and ctx.fx:
			var storm := _storm(ctx)
			if storm:
				storm.arc(a, b)  # 끄는 번개 줄
		if n > 0:
			ctx.hit_stop(gather_stop)  # 끄는 순간 묵직하게 (멈춤·쿵)
			if gather_sfx != &"" and Feedback.instance:
				Feedback.instance.play(gather_sfx, 0.0)
	if ctx.player:
		if brace_time > 0.0:
			ctx.player.brace.start(brace_time, brace_mult, brace_rim_color)
		if brace_invuln > 0.0:
			ctx.player.grant_invulnerability(brace_invuln)
	return n


## 벼락 갈래 간판: 길 a→b 위에 낙뢰 벼락 path_bolts개 (낙뢰가 다른 기술이면 없음). 반환: 맞을 적 수 (시험).
## pair = 짝패 벼락 길이 부른 낙뢰 (SynergyThunderRoad), 없으면 패 path_bolts.
func path_strike(ctx: SkillContext, a: Vector2, b: Vector2, pair: LightningSkill = null) -> int:
	if ctx == null or ctx.player == null:
		return 0
	var l: LightningSkill = null
	if pair:
		l = pair
	elif path_bolts > 0 and ctx.player.hero and ctx.player.hero.kit:
		l = ctx.player.hero.kit.charge as LightningSkill
	return ThunderRoad.strike(l, ctx, a, b, ThunderRoad.BOLTS if pair else path_bolts, path_bolt_beat, beat_interval * maxi(beats - 1, 0) + path_bolt_wait) if l else 0


## 꽂히는 벼락은 창이 떠나기 전에 길의 금을 걷는다: 내닫는 순간의 금과 쾅의 금이 남는 초 (33, 그림만).
const CLEAR := Vector2(0.9, 0.42 + FinalBoltZone.EMBER)


func clears_road() -> bool:
	return field_time > 0.0 and field_final > 0.0


## 꽂히는 벼락은 길의 벼락을 가늘게 둔다 (길을 끝내는 큰 타의 두세 틀은 함께 번쩍이고, 곁벼락 넷은 꼬리부터 말라 0.4초 안에 걷힌다, 37): 남은 벼락과 같은 노란 덩이라 두 변형이 닮아 보였다. 힘은 창이 꽂히는 순간에 (메인 12-28, 그림만).
const FAINT := 0.5


func road_k(stroke: Array, i: int) -> float:
	return GwStroke.swell(stroke, i, beats) * (FAINT if clears_road() else 1.0)


## 굵은 벼락 (마지막 쾅, 또는 한 번에 칠 때).
func thunder(ctx: SkillContext, a: Vector2, b: Vector2) -> void:
	HeroLine.note(ctx.player, ctx.skill, a, b)
	var storm := _storm(ctx)
	if storm:
		storm.path_burn(a, b, width, not fills_road(), CLEAR.y if clears_road() else 1.5)
	var keep := vfx_impact
	if storm:  # 그림은 GwStorm이 맡고, 여기서는 소리·떨림·무대 장치만
		vfx_impact = GwStorm.quiet(keep)
	ctx.impact(b, b - a)
	vfx_impact = keep
	ctx.shake(0.25)


class TrailRun extends SkillRun:
	var skill: ThunderTrailSkill
	var ctx: SkillContext
	var a: Vector2
	var b: Vector2
	var left: float
	## 끌린 적 (wait_landing): 내려앉는 순간까지 남은 초 (음수면 이미 내려앉음·안 기다림).
	var pulled: Array = []
	var land_left: float = -1.0
	var road: LightningSkill  # 짝패 벼락 길이 이 돌파에 부른 낙뢰 (없으면 null)

	func _init(p_skill: ThunderTrailSkill, p_ctx: SkillContext, p_a: Vector2, p_b: Vector2) -> void:
		skill = p_skill
		ctx = p_ctx
		a = p_a
		b = p_b
		ctx.blow_flight = b - a  # 내달린 쪽
		left = p_skill.delay
		road = SynergyThunderRoad.take(p_ctx)

	## 구역 넘기 전 (ZoneHop → SkillCaster.cancel_runs)·영웅이 쓰러지면: 아직 안 친 천둥과 끌린 적 묶기를 버린다
	## (넘은 뒤 새 구역에서 묶거나 치지 않게, 통합 검토 4f0bb8ab). 이미 친 뒤면 그만둘 것이 없다.
	func cancel() -> bool:
		if finished:
			return false
		pulled.clear()
		land_left = -1.0
		finished = true
		cancelled = true
		return true

	func tick(delta: float) -> bool:
		if not finished and (ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead()):
			cancel()
			return finished
		left -= delta
		if left > 0.0 or finished:
			return finished
		if land_left >= 0.0:  # 끌린 적이 막 내려앉았다: 묶고 한 박자 뒤 천둥
			land_left = -1.0
			left += skill.land_gap + skill.land_hold  # 넘친 시간(left ≤ 0)을 이어서
			_landed()
			if left > 0.0:
				return finished
		var targets := BeatHits.alive(ctx.enemies_near_segment(a, b, skill.width * 0.5))
		var storm := skill._storm(ctx)
		var stroke := storm.path_stroke(a, b, skill.width, skill.fills_road()) if storm else []  # 이 돌파의 벼락 한 획
		var boom_stroke := GwStroke.again(stroke, skill.beats - 1, skill.width) if storm and skill.beats > 2 else stroke  # 마지막 쾅의 획: 남은 벼락은 이것이 길에 남은 것
		if skill.beats <= 1:
			for en in targets:
				if ctx.hit(en, skill.damage):  # 실제로 맞은 적만 센다 (죽어서 지워지기 전인 적 제외)
					hits += 1
			if storm:
				storm.path_run(a, b, skill.width, stroke)
			skill.thunder(ctx, a, b)
		else:
			var rake := BeatHits.start(ctx, (a + b) * 0.5, targets, skill.damage, skill.beats, skill.beat_interval,
				skill.beat_last_weight, true, skill.beat_sfx)
			hits = targets.size()
			if storm and skill.beats > 2:
				storm.path_beat(stroke, skill.width, skill.beat_interval, skill.road_k(stroke, 0))  # 패: 첫 타도 같은 획
			elif storm:
				storm.arc(a, b)  # 우르릉: 가는 번개
			ctx.shake(0.12)
			var s := skill
			var c := ctx
			var pa := a
			var pb := b
			var boom := skill.beat_interval * (skill.beats - 1)
			for i in range(1, skill.beats - 1):  # 한 번 더: 는 타마다 다른 모양의 획이 한 번 (두 타면 예전 그대로)
				rake.schedule_fx(maxf(skill.beat_interval * i - GwStorm.BEAT_LEAD, 0.0), func() -> void:
					if is_instance_valid(storm):
						storm.path_beat(GwStroke.again(stroke, i, s.width), s.width, s.beat_interval, s.road_k(stroke, i)))
			rake.schedule_fx(maxf(boom - GwStorm.FALL, 0.0), func() -> void:  # 쾅 앞서 달리기 시작해 치는 순간 끝에 닿는다
				if is_instance_valid(storm):
					storm.path_run(pa, pb, s.width, boom_stroke, s.beats > 2, s.road_k(boom_stroke, s.beats - 1))
					GwStroke.split(storm, boom_stroke, s.width, s.road_k(boom_stroke, s.beats - 1)))
			rake.schedule_fx(boom, func() -> void: s.thunder(c, pa, pb))  # 쾅
		hits += skill.path_strike(ctx, a, b, road)
		if skill.field_time > 0.0:
			var z: DamageZone
			if skill.field_final > 0.0:
				z = FinalBoltZone.new()
			elif skill.field_spread > 0.0:
				z = ShockTrailZone.new()
			else:
				z = DamageZone.new()
			z.ctx = ctx
			z.radius = maxf(a.distance_to(b) * 0.5, skill.field_wide())
			z.duration = skill.field_time
			z.interval = 0.35
			z.damage = skill.field_damage
			z.color = skill.fx_color
			var at := (a + b) * 0.5
			var calm := skill.beat_interval * maxi(skill.beats - 1, 0) + 0.42  # 천둥이 다 꺼지는 때
			if z is FinalBoltZone:
				z.no_art = true
				z.damage = roundi(skill.field_damage * skill.field_final_hits)
				z.reach = skill.field_final
				z.share = skill.field_final_share
				z.wait = calm
				z.a = a
				z.b = b
				z.storm = storm
			elif z is ShockTrailZone:
				z.no_art = true
				z.shares = skill.field_shares
				z.wait = calm
				z.a = a
				z.b = b
				z.width = ShockTrailZone.wide(skill)
				z.stroke = GwStroke.widen(boom_stroke, a.distance_to(b), skill.width, z.width)
				z.storm = storm
			elif storm:  # 벼락 밭: 치는 순간마다 작은 벼락 (웅덩이 그림 대신)
				z.no_art = true
				var r := z.radius
				var along := (b - a).normalized() if a.distance_squared_to(b) > 1.0 else Vector2.RIGHT
				var wide := skill.width
				var boom_at := skill.beat_interval * maxi(skill.beats - 1, 0) + 0.15  # 쾅이 식기 시작하면 감전 지대가 몸 아래에서 이어받는다
				z.on_tick = func(_n: int) -> void:
					if is_instance_valid(storm):
						storm.field_tick(at, r, along, wide, z.interval if z._age + z.interval <= z.duration else 0.0,  # 마지막 뒤에는 남지 않는다
							boom_stroke if z._age > boom_at else [])
			ctx.add_to_world(z, at)
		finished = true
		return finished

	## 내려앉은 끌린 적을 land_hold초 묶고, 모인 가운데 먹 고리·멈춤.
	func _landed() -> void:
		var al := BeatHits.alive(pulled.filter(func(e: Variant) -> bool: return is_instance_valid(e)))
		if al.is_empty():
			return
		var mid := Vector2.ZERO
		for en: Enemy in al:
			mid += en.global_position
			if skill.land_hold > 0.0:
				en.hold(skill.land_hold)
		mid /= al.size()
		if skill.land_ring > 0.0 and ctx.fx:
			ctx.fx.add_ring(mid, skill.land_ring, maxf(skill.land_hold, 0.2), Color(0.08, 0.07, 0.12, 0.8))
		if skill.land_stop > 0.0:
			ctx.hit_stop(skill.land_stop)
