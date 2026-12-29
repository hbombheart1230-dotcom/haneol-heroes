class_name ConquerorSkill
extends SkillDef
## 광개토대왕 · 정복자의 일격(가칭): 회피 직후 뛰어올라 내리찍는다. 아주 넓은 범위 + 긴 기절.
## 내리찍기는 적마다 쿵-쿵-쾅 (beats번, BeatHits): 총 피해는 그대로 나눠 마지막 타가 크게, 날리기는 마지막 쾅에.

@export var radius: float = 280.0
@export var damage: int = 70
@export var stun_time: float = 1.2
## 우두머리에게는 기절을 이만큼만 (1 = 그대로). 광개토는 4타 마무리·반격마다 기절을 다시 걸어, 공격 속도 패가 겹치면
## 우두머리가 싸움의 절반을 휘청였다 (0.4.5 우두머리 균형 seeds6, 37~52%). 잡몹·정예 기절은 그대로.
@export var boss_stun_mult: float = 1.0
@export var knockback: float = 380.0
## 0보다 크면 넉백 대신 이만큼(px) 바깥으로 크게 날린다 (큰 기술 = 크게 날림, EnemyLaunch).
@export var launch_px: float = 0.0
## 고리 그림(vfx_impact) 끝 = 닿는 끝: 반경 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of) — 해룡참·반격과 같음.
## 패 없을 때의 반경 (wide_k).
@export var radius_base: float = 250.0
@export var ring_edge_px: float = 20.0
## 첫 쿵에 가운데 찍는 정복 도장 (사용자 18.9 "2번·3번이 둘 다 둥근 원" → 3번은 도장). 뒤의 쿵과 쾅은 같은 도장을 더 누른다 (ConquerorSealFx). 있으면 사방 직선 획 대신.
@export var stamp_vfx: SkillVfxData
## 도장이 찍히기 시작하는 성장 단계 (SkillFxGate). 0장부터 (메인 12-27, 0장 = 29 규칙의 예외).
@export var stamp_from_stage: int = 0
## 켜면 쿵·쿵·쾅마다 땅이 판으로 갈라져 눌린다 (GwQuakeGround): 맞는 넓이를 지진으로 보인다. 그림뿐.
@export var quake_ground: bool = false
@export_group("가까이 무겁게 (사용자 2026-12-07 ④A+⑤ 광개토 무게 축)")
## 가운데 이 반경(px, 단계 배율 안 받음) 안 적은 날림 × core_launch_mult, 마지막 쾅에 그 적이 있으면 멈춤 core_stop초.
@export var core_radius: float = 0.0
@export var core_launch_mult: float = 1.0
@export var core_stop: float = 0.0
@export_group("박자 (BeatHits, 쿵-쿵-쾅)")
## 적마다 타수 (1이면 예전처럼 한 번에), 타 사이(초), 마지막 타 비중.
@export var beats: int = 3
@export var beat_interval: float = 0.13
@export var beat_last_weight: float = 2.0
@export var beat_sfx: StringName = &"thud"
## 앞 쿵들도 묵직한 맞음 그림 (HitImpact skill_step). 끄면 쿵은 작은 맞음, 쾅만 큰 맞음 (안 D 12-15: 무리에서 적마다 세 번 큰 흰 원이 화면을 덮음). 그림만.
@export var beat_heavy: bool = true
@export_group("큰 변형 · 천둥 군림")
## 0보다 크면 내리찍은 자리에 이 시간(초) 천둥 지대가 남는다.
@export var field_time: float = 0.0
@export var field_damage: int = 10
@export_group("큰 변형 · 땅이 이어 솟음 (12-25: 같은 자리에 옥새까지 또 찍던 되찍기를 바꿈)")
## 0보다 크면 마지막 쾅에서 이 시간(초) 뒤부터 갈라진 판이 바깥으로 이어 솟는다 (옥새·소리·흔들림을 또 내지 않는다). 지나가는 적에게 피해 restamp_ratio배 한 번.
@export var restamp_delay: float = 0.0
@export var restamp_ratio: float = 0.7
## 가운데에서 맞는 끝까지 가는 시간(초) · 돌 구르는 여음 (이것 하나).
@export var heave_time: float = 0.5
@export var heave_sfx: StringName = &"rumble"
@export_group("쓸어버리기 · 번지는 땅 (32)")
## 0보다 크면 완성처럼 그 자리에서 솟지 않고, 깔린 판이 안에서 밖으로 한 줄씩 들썩이며 밀려 나간다. 물결이 지나는 졸병은 이만큼(px) 바깥으로 밀려 넘어진다.
## 맞는 넓이는 완성 그대로, 돌은 안 튄다. 졸병은 쾅에 띄우지 않고 땅에 둔다 (물결이 데려간다).
@export var wave_push: float = 0.0
@export var wave_time: float = 0.7
## 물결 한 번의 피해 (damage의 배): 졸병 · 대장과 중장. 정예는 완성(restamp_ratio) 그대로. 기술 전체로 떼에서 완성의 1.25배, 대장에게 0.78배쯤.
@export var wave_crowd: float = 1.125
@export var wave_boss: float = 0.33
## 번지는 땅에서 대장이 내리찍기에서 받는 몫: 대장은 마지막 물결만 줄여서는 완성의 0.86배 밑으로 안 내려간다 (12-26 실측).
@export var wave_boss_strike: float = 0.8
@export_group("몰아치기 · 깊은 옥새 (32)")
## 0보다 크면 완성의 바깥으로 솟는 땅 대신, 옥새가 가장 센 적의 발밑에 좁고 깊게 찍힌다 (DeepSealRun). 그 적에게만 damage × 이 비율.
@export var seal_ratio: float = 0.0
## 옥새로 바꾸면 졸병이 내리찍기에서 받는 몫 (떼에서 완성의 0.7배 이상).
@export var seal_crowd_strike: float = 1.1
@export var seal_size: float = 260.0
@export var seal_time: float = 0.14
## 졸병·정예가 박혀 못 움직이는 시간 (초).
@export var seal_hold: float = 0.8
## 중장은 모두 합쳐 이만큼만, 그 전에 떨쳐낼 수 있고 (BossShake), 한 번 묶이면 seal_rest초 동안 다시 안 묶인다. 대장은 안 묶인다.
@export var seal_hold_mid: float = 0.4
@export var seal_rest: float = 3.0
@export var seal_shake: float = 0.35

const DUST_RINGS := [0.5, 0.68, 0.85]  ## 솟는 앞이 여기(닿는 끝의 몫)를 지날 때 흙먼지 한 번씩


## 변형마다 내리찍기에서 이 적이 받는 몫 (1 = 완성 그대로).
func _share(en: Enemy, ground_foot: bool) -> float:
	if ground_foot:
		return wave_boss_strike if StrongestFoe.rank(en) == 3 else 1.0
	return seal_crowd_strike if seal_ratio > 0.0 and restamp_delay > 0.0 and StrongestFoe.rank(en) == 0 else 1.0


## 쾅은 땅과 옥새가 주연이다 (33, 옥새가 가운데로 온 12-28부터 0장도): 맞은 적 위의 호는 뭉치면 회색 꽃잎으로 보였고, 발밑 먼지는 영웅과 옥새를 덮었다.
func ground_shows() -> bool:
	return restamp_delay > 0.0 or stamp_vfx != null


func _less_dust(en: Enemy, center: Vector2) -> void:
	if ground_shows():
		AirSlamFx.thin(en.get_parent(), en.global_position, 1.0, 0.0 if en.global_position.distance_to(center) < QuakeSkill.DUST_CLEAR else QuakeSkill.DUST_FAR)


func wide_k() -> float:
	return wider_than(radius, radius_base)


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := ctx.player.global_position
	if restamp_delay > 0.0 and seal_ratio > 0.0:
		var foe := StrongestFoe.of(StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(center, radius)), center, reach_end()))
		var pin := {}  # 박힐 적: 먼저 쓰러지면 DeepSealRun이 다시 골라 바꾼다
		return DeepSealRun.new(self, ctx, center, foe, strike(ctx, center, damage, pin), pin)
	var n := strike(ctx, center, damage, {}, wave_push > 0.0 and restamp_delay > 0.0)
	if restamp_delay > 0.0:
		return HeaveRun.new(self, ctx, center, n)
	return SkillRun.instant(n)  # 멈춤은 마지막 쾅 뒤 한 번 (SkillMultiHit.finale)


## 내리찍기 한 번 (쿵-쿵-쾅). pin.id = 날리거나 띄우지 않을 적 (옥새에 박힌다), ground_foot = 졸병을 모두 땅에 둔다 (밀려 나가는 땅). 반환: 맞을 적 수.
func strike(ctx: SkillContext, center: Vector2, dmg: int, pin: Dictionary = {}, ground_foot: bool = false) -> int:
	var targets := BeatHits.alive(ctx.enemies_in_radius(center, radius))
	if beats <= 1:
		for en in targets:
			ComboSteps.push_out(en, center, launch_px * core_mult(en, center), knockback)
			if ctx.hit(en, dmg, true):
				en.stun(stun_time * (boss_stun_mult if en.data and en.data.is_boss else 1.0))
			AirJuggle.launch(en, air_launch_px)  # 띄워서 패기: 둘레 잡몹을 높이 (기절 대신 공중)
		_burst(ctx, center)
		ctx.shake(0.5)
		_core_stop(ctx, center, targets)
	else:
		var rake := BeatHits.start(ctx, center, targets, dmg, beats, beat_interval, beat_last_weight, beat_heavy, beat_sfx,
			func(en: Enemy) -> void:
				if en.get_instance_id() == int(pin.get("id", 0)) or (ground_foot and StrongestFoe.rank(en) == 0):
					return
				ComboSteps.push_out(en, center, launch_px * core_mult(en, center), knockback)
				AirJuggle.launch(en, air_launch_px)  # 띄워서 패기: 마지막 박에 둘레 잡몹을 높이 (기절 대신 공중)
				_less_dust(en, center),
			Callable(), func(en: Enemy) -> float: return _share(en, ground_foot))
		rake.finale = true
		for en in targets:  # 맡긴 뒤 묶는다 (기절이 공격을 끊어 처벌 배율이 사라지기 전에 판정을 잡는다)
			en.stun(stun_time * (boss_stun_mult if en.data and en.data.is_boss else 1.0))
		_quake(ctx, center, 0.0, 0.6, 0.25)
		for b in range(1, beats):
			if b == beats - 1:
				rake.schedule_fx(beat_interval * b, func() -> void:
					_burst(ctx, center)
					ctx.shake(0.5)
					_core_stop(ctx, center, targets))
			else:
				rake.schedule_fx(beat_interval * b, func() -> void: _quake(ctx, center, float(b) / (beats - 1), 0.8, 0.3))
	ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
	if fx_beats:  # 맞은 적은 마지막 쾅 시각에
		var ring := (radius + ring_edge_px) * 0.5  # 길 = 판정 반경 절반 둘레 (쿵마다 땅이 둘레로 갈라짐)
		FxBeatPlay.play(fx_beats, vfx_level, center, Vector2.UP, radius + ring_edge_px,
			func(p: float) -> Vector2: return center + Vector2.from_angle(TAU * p - PI * 0.5) * ring,
			[] if ground_shows() else FxBeatPlay.hits_of(targets, beat_interval * maxi(beats - 1, 0)))
	if field_time > 0.0:
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = radius * 0.8
		z.duration = field_time
		z.interval = 0.4
		z.damage = field_damage
		z.color = fx_color
		ctx.add_to_world(z, center)
	return targets.size()


## 가운데 적 날림 배율 (core_radius 안이면 core_launch_mult).
func core_mult(en: Enemy, center: Vector2) -> float:
	if core_radius <= 0.0 or not is_instance_valid(en):
		return 1.0
	return core_launch_mult if en.global_position.distance_to(center) <= core_radius else 1.0


## 마지막 쾅에 가운데 적이 살아 있으면 쾅 멈춤을 core_stop초로 (더 긴 멈춤이 이김, GameTime.stop). 반환: 걸었는지 (시험).
func _core_stop(ctx: SkillContext, center: Vector2, targets: Array[Enemy]) -> bool:
	if core_stop <= 0.0 or core_radius <= 0.0 or not ctx.hit_stop_enabled or not is_instance_valid(ctx.player):
		return false
	if not ctx.player.is_inside_tree():
		return false
	for en in targets:
		if is_instance_valid(en) and en.global_position.distance_to(center) <= core_radius:
			GameTime.stop(ctx.player.get_tree(), core_stop, SkillMultiHit.data().finale_scale, 0.0, true, 0.0, &"gw_conqueror_core")
			return true
	return false


## 땅에 쿵 하나와 옥새 한 번 누름 (k 0 = 첫 쿵 → 1 = 쾅).
func _ground(ctx: SkillContext, center: Vector2, k: float) -> void:
	if not is_instance_valid(ctx.fx):
		return
	var ground: GwQuakeGround = null
	if quake_ground:
		ground = GwQuakeGround.stamp(ctx.fx, center, radius + ring_edge_px, k, SkillGrowthData.get_default().stage_of(vfx_level), restamp_delay > 0.0 and seal_ratio <= 0.0)
	if stamp_vfx and (seal_ratio <= 0.0 or restamp_delay <= 0.0) and SkillFxGate.open(self, stamp_from_stage):  # 깊은 옥새는 제 자리에 한 번만
		var seal := ConquerorSealFx.stamp(ctx, stamp_vfx, center, k, vfx_level)
		if ground and seal:
			ground.seal(seal.size)
			seal.ground = ground


## 앞 쿵: 고리 하나 + 흔들림.
func _quake(ctx: SkillContext, center: Vector2, k: float, scale: float, shake: float) -> void:
	_ground(ctx, center, k)
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, radius * scale, 0.35, fx_color)
	ctx.shake(shake)


## 마지막 쾅: 큰 고리 둘 + 사방 획.
func _burst(ctx: SkillContext, center: Vector2) -> void:
	if ctx.fx == null:
		return
	_ground(ctx, center, 1.0)
	if range_rings:
		ctx.fx.add_ring(center, radius, 0.5, fx_color)
		ctx.fx.add_ring(center, radius * 0.7, 0.35, Color(1, 1, 1))
	if stamp_vfx:
		return  # 옥새는 _ground가 쿵마다 누른다
	for i in 6:
		var d := Vector2.from_angle(TAU * i / 6.0) * (radius + ring_edge_px)  # 사방 획 끝 = 닿는 끝
		ctx.fx.add_slash(center, center + d, 8.0, 0.3, fx_color)


## 이어 솟는 땅: 옥새는 처음 한 번, 그 둘레의 갈라진 판이 가운데서 바깥으로 이어 솟는다 (GroundHeaveRun).
class HeaveRun extends GroundHeaveRun:
	var skill: ConquerorSkill
	var ground: GwQuakeGround
	var _dust: GroundDust
	var _wave: Node2D  # 번지는 땅: 들렸다 앉는 조각들 · 완성: 낮게 솟았다 무너지는 판들
	const PLAN_STEPS := 6  # 틀마다 보는 칸과 조각 수: 첫 쿵부터 솟을 때까지 30틀에서도 다 본다 (변형이 나오는 때는 여섯 박, 0.85초)
	var _plan: RefCounted  # 번지는 땅의 조각들(GwLiftedGround.Plan) · 완성의 판들(RollingGround)을 기다리는 동안 틀마다 조금씩 미리 셈한다
	var _thrown := 0

	func _init(p_skill: ConquerorSkill, p_ctx: SkillContext, p_center: Vector2, first: int) -> void:
		skill = p_skill
		hits = first
		announce_hits = first  # 반격 성공 알림은 첫 내리찍기에 바로
		_setup(p_ctx, p_center, p_skill.beat_interval * maxi(p_skill.beats - 1, 0) + p_skill.restamp_delay, p_skill.wave_time if p_skill.wave_push > 0.0 else p_skill.heave_time,
			roundi(p_skill.damage * p_skill.restamp_ratio), p_skill.stun_time, p_skill.boss_stun_mult, p_skill.heave_sfx)

	func tick(delta: float) -> bool:
		if not _begun and not finished and is_instance_valid(ctx.fx):
			if _plan:
				for i in PLAN_STEPS:
					if not _plan.step():
						if _plan is RollingGround:  # 번지는 땅은 들리는 틀에 바닥에 놓인 것을 보고 묶는다
							_plan.bake()
						break
			else:
				var under := GwQuakeGround.find(ctx.fx, center, skill.radius + skill.ring_edge_px)
				if under:
					_plan = GwLiftedGround.ready_for(ctx, under, time) if skill.wave_push > 0.0 else RollingGround.ready_for(ctx, under, time)
		return super(delta)

	func _targets() -> Array[Enemy]:
		var foes := ctx.enemies_in_radius(center, _reach())
		return StrongestFoe.within(foes, center, skill.reach_end()) if skill.wave_push > 0.0 else foes  # 번지는 땅: 기술의 끝 안의 적만

	func _reach() -> float:
		return skill.radius

	func _amount(en: Enemy) -> int:
		var rank := StrongestFoe.rank(en)
		if skill.wave_push <= 0.0 or rank == 1:
			return amount
		return roundi(skill.damage * (skill.wave_crowd if rank == 0 else skill.wave_boss))

	func _struck(en: Enemy) -> void:
		if skill.wave_push > 0.0 and is_instance_valid(en) and en.health.is_alive() and StrongestFoe.rank(en) == 0:
			ComboSteps.launch(en, center.direction_to(en.global_position), skill.wave_push, 20.0)  # 낮게 떠 바깥으로 구른다

	func _begin() -> void:
		ground = GwQuakeGround.find(ctx.fx, center, skill.radius + skill.ring_edge_px) if is_instance_valid(ctx.fx) else null
		if ground:
			ground.heave(time, GwLiftedGround.HOLD + GwLiftedGround.FALLING if skill.wave_push > 0.0 else 0.0)
			if skill.wave_push > 0.0:
				_wave = GwLiftedGround.raise(ctx, ground, time, _plan)
			else:
				_wave = RollingGround.roll(ctx, ground, time, _plan)
			_dust = GroundDust.new()
			ground.add_child(_dust)

	## 솟는 앞이 지나는 자리마다 낮은 흙먼지 (돌은 뺐다: 똑같은 갈색 돌이 적을 덮었다, 12-26).
	func _passed(k: float) -> void:
		if not is_instance_valid(_dust):
			return
		while _thrown < DUST_RINGS.size() and k >= DUST_RINGS[_thrown]:
			var out := Vector2.from_angle((PI + 1.15) * _thrown + 0.5)
			_dust.pop(out * Vector2(1.0, 0.85) * skill.radius * DUST_RINGS[_thrown], out, 40.0 + 10.0 * _thrown)
			_thrown += 1

	func _calm() -> void:
		if is_instance_valid(ground):
			ground.calm()
		if is_instance_valid(_wave):
			_wave.queue_free()  # 구역을 넘으면 서던 판도 함께 걷는다
