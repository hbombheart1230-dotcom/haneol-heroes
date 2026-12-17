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
@export var ring_edge_px: float = 20.0
## 마지막 쾅에 가운데 찍는 정복 도장 (사용자 18.9 "2번·3번이 둘 다 둥근 원" → 3번은 도장). 있으면 사방 직선 획 대신.
@export var stamp_vfx: SkillVfxData
## 도장이 찍히기 시작하는 성장 단계 (사용자 12-15 '가': 2단계부터, SkillFxGate). 그 전엔 도장도 사방 획도 없이 vfx_impact 그림만.
@export var stamp_from_stage: int = 0
## 여러 장 효과 (12-17, 스위치 '여러 장 효과' 새로): 한 장 도장 대신 옥쇄가 떨어져 박히는 칸 넘김. 비면 없음.
@export var flip_cue: FlipbookCue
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


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := ctx.player.global_position
	var targets := BeatHits.alive(ctx.enemies_in_radius(center, radius))
	if beats <= 1:
		for en in targets:
			ComboSteps.push_out(en, center, launch_px * core_mult(en, center), knockback)
			if ctx.hit(en, damage):
				en.stun(stun_time * (boss_stun_mult if en.data and en.data.is_boss else 1.0))
			AirJuggle.launch(en, air_launch_px)  # 띄워서 패기: 둘레 잡몹을 높이 (기절 대신 공중)
		_burst(ctx, center)
		ctx.shake(0.5)
		_core_stop(ctx, center, targets)
	else:
		var rake := BeatHits.start(ctx, center, targets, damage, beats, beat_interval, beat_last_weight, beat_heavy, beat_sfx,
			func(en: Enemy) -> void:
				ComboSteps.push_out(en, center, launch_px * core_mult(en, center), knockback)
				AirJuggle.launch(en, air_launch_px))  # 띄워서 패기: 마지막 박에 둘레 잡몹을 높이 (기절 대신 공중)
		for en in targets:  # 맡긴 뒤 묶는다 (기절이 공격을 끊어 처벌 배율이 사라지기 전에 판정을 잡는다)
			en.stun(stun_time * (boss_stun_mult if en.data and en.data.is_boss else 1.0))
		_quake(ctx, center, 0.6, 0.25)
		for b in range(1, beats):
			if b == beats - 1:
				rake.schedule_fx(beat_interval * b, func() -> void:
					_burst(ctx, center)
					ctx.shake(0.5)
					_core_stop(ctx, center, targets))
			else:
				rake.schedule_fx(beat_interval * b, func() -> void: _quake(ctx, center, 0.8, 0.3))
	ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
	if stamp_vfx and SkillFxGate.open(self, stamp_from_stage) and FlipbookFx.cue_on(flip_cue, GrowthStep.stage(vfx_level)):  # 새로: 옥쇄가 떨어져 마지막 쾅에 박힌다
		FlipbookFx.cue(flip_cue, GrowthStep.stage(vfx_level), center, Vector2.RIGHT, radius + ring_edge_px, beat_interval * maxi(beats - 1, 0) - flip_cue.flipbook.hit_time())
	if fx_beats:  # 맞은 적은 마지막 쾅 시각에
		var ring := (radius + ring_edge_px) * 0.5  # 길 = 판정 반경 절반 둘레 (쿵마다 땅이 둘레로 갈라짐)
		FxBeatPlay.play(fx_beats, vfx_level, center, Vector2.UP, radius + ring_edge_px,
			func(p: float) -> Vector2: return center + Vector2.from_angle(TAU * p - PI * 0.5) * ring,
			FxBeatPlay.hits_of(targets, beat_interval * maxi(beats - 1, 0)))
	if field_time > 0.0:
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = radius * 0.8
		z.duration = field_time
		z.interval = 0.4
		z.damage = field_damage
		z.color = fx_color
		ctx.add_to_world(z, center)
	return SkillRun.instant(targets.size())  # 멈춤은 마지막 쾅 뒤 한 번 (SkillMultiHit.finale)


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
			GameTime.stop(ctx.player.get_tree(), core_stop, SkillMultiHit.data().finale_scale, 0.0, true)
			return true
	return false


## 앞 쿵: 고리 하나 + 흔들림.
func _quake(ctx: SkillContext, center: Vector2, scale: float, shake: float) -> void:
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, radius * scale, 0.35, fx_color)
	ctx.shake(shake)


## 마지막 쾅: 큰 고리 둘 + 사방 획.
func _burst(ctx: SkillContext, center: Vector2) -> void:
	if ctx.fx == null:
		return
	if range_rings:
		ctx.fx.add_ring(center, radius, 0.5, fx_color)
		ctx.fx.add_ring(center, radius * 0.7, 0.35, Color(1, 1, 1))
	if stamp_vfx:
		if SkillFxGate.open(self, stamp_from_stage):
			if not FlipbookFx.cue_on(flip_cue, GrowthStep.stage(vfx_level)):  # 새로면 cast에서 건 옥쇄가 대신
				Feedback.vfx_burst(stamp_vfx, center, Vector2.ZERO, vfx_level)
		return
	for i in 6:
		var d := Vector2.from_angle(TAU * i / 6.0) * (radius + ring_edge_px)  # 사방 획 끝 = 닿는 끝
		ctx.fx.add_slash(center, center + d, 8.0, 0.3, fx_color)
