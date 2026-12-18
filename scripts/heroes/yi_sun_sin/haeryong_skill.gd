class_name HaeryongSkill
extends SkillDef
## 이순신 · 해룡참: 주변 광역 베기 + 넉백 (푸른 물결 고리).
## 해룡 그림이 바라보는 방향부터 한 바퀴 휘감기며 펼쳐지고, 그 붓이 지나는 순서대로 적이 베인다 (SweepRun).

@export var radius: float = 170.0
@export var damage: int = 25
@export var knockback: float = 420.0
## 0보다 크면 넉백 대신 이만큼(px) 바깥으로 크게 날린다 (큰 기술 = 크게 날림, EnemyLaunch).
@export var launch_px: float = 0.0
## 물결 고리 그림(vfx_impact)의 바깥 끝 = 칼이 닿는 끝: 반경 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of).
## 예전엔 반경에만 맞춰 몸이 고리 밖에 있어도 베였다 (사용자 07f0d8f "원 둘레 크기를 칼질에 맞게").
@export var ring_edge_px: float = 20.0
## 앞으로 펴지는 부채 파도 (사용자 2026-12-08): 있으면 원 대신 앞 부채만 벤다 (닿는 끝 radius × reach_mult, 뒤는 못 맞힘).
## 쪽은 반격 부채와 같다 (막 공격한 적 → 가장 가까운 적 → 바라보는 쪽). 비면 예전 원. 몸은 body_motion(내딛어 베기).
@export var fan: FanWaveData
## 먹 용 (사용자 12-08): 있으면 부채 파도 그림 대신 칼끝에서 솟아 부채를 휘감고 지나가는 바다 용, 그 각도 순서로 벤다. 판정·피해 그대로.
@export var dragon: InkDragonData
@export_group("겹물결 (판 안 패)")
## 베기 횟수. 2 이상이면 beat_interval초마다 같은 자리를 다시 한 바퀴 벤다 (한 번에 피해 damage 그대로, 고리도 다시).
@export var beats: int = 1
@export var beat_interval: float = 0.22
@export_group("큰 변형 · 소용돌이")
## 0보다 크면 베기 뒤 그 자리에 소용돌이가 이 시간(초) 남는다 (정예 보상으로 켜진다).
@export var whirl_time: float = 0.0
@export var whirl_damage: int = 7
@export var whirl_interval: float = 0.3
@export var whirl_pull: float = 90.0
## 소용돌이가 생기는 순간 그림 (겹만 있는 SkillVfxData도 됨, 순신 효과 겹). 비면 없음.
@export var whirl_vfx: SkillVfxData
## 있으면 소용돌이 그림 = 이 붓획이 둥글게 (whirl_vfx·웅덩이 그림 대신).
@export var whirl_stroke: BrushStrokeData
## 부채 파도(용·물마루)가 나가는 순간 겹 (겹만 있는 SkillVfxData, 순신 효과 겹). 비면 없음.
@export var fan_layers: SkillVfxData
## 여러 장 효과 (12-17 플립북, 스위치 '여러 장 효과' 새로): 정점 순간 흰 물 터짐이 칸을 넘기며 퍼진다 (용 머리·몸은 그대로, 역할 메인 12-17). 비면 없음.
@export var flip_cue: FlipbookCue
@export_group("큰 변형 · 거듭 베기 (12-18 사용자 '칼질 우선', 소용돌이 대신)")
## 0보다 크면 해룡참 뒤 이 시간(초) 동안 recut_interval초마다 같은 부채를 다시 벤다 (피해 recut_damage, 끌어당김 없음).
## 그림 = 칼끝 용이 다시 휘감음 (칼날 패는 칼질 횟수로 자람).
@export var recut_time: float = 0.0
@export var recut_interval: float = 0.3
@export var recut_damage: int = 7
@export_group("갈래 변형 · 마무리 순간이동 벰 (칼 갈래, 카드 개편 4a)")
## 0보다 크면 4타 마무리(해룡참) 뒤 counter_follow_delay초에 반격의 순간이동 벰이 이어진다 (피해 = 반격 피해 × 이 비율).
## 이름에 ratio = TapCombo.scaled_def가 다시 키우지 않는다. 반격이 부채 벰(cone_deg)이 아니면 없음.
@export var counter_follow_ratio: float = 0.0
@export var counter_follow_delay: float = 0.2
@export_group("갈래 간판 · 검기 폭풍 (칼 갈래 6장, 사용자 12-13 '추천' 2)")
## 0보다 크면 해룡참마다 반격의 사방 검기(CounterSlashSkill.blades)를 이 수만큼 쏜다 (검기 피해·그림은 반격 데이터).
@export var finish_blades: int = 0
## 이어 베기 사이 최소 간격 (물리 틱): 노도 메아리 같은 다시 쓰기가 한 번 더 내지 않게.
const FOLLOW_GAP_FRAMES := 45


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := ctx.player.global_position
	counter_follow(ctx)
	storm_blades(ctx)
	if fan:
		return _cast_fan(ctx, center)
	var targets := ctx.enemies_in_radius(center, radius)  # 대상은 누르는 순간 정해진다
	ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, radius, 0.35, fx_color)
	whirl_at(ctx, center, radius * 0.8, Vector2.RIGHT)
	for b in range(1, beats):
		_again(ctx, center, beat_interval * b)
	return ctx.sweep(center, targets, func(en: Enemy) -> bool:
		ComboSteps.push_out(en, center, launch_px, knockback)  # 휘감는 순서대로 한 마리씩 날아간다
		return ctx.hit(en, damage))


## 칼 갈래 간판: 반격의 사방 검기를 finish_blades개 (반격이 다른 기술이면 없음). 반환: 쏜 수 (시험).
func storm_blades(ctx: SkillContext) -> int:
	if finish_blades <= 0 or ctx == null or ctx.player == null or ctx.player.hero == null or ctx.player.hero.kit == null:
		return 0
	var now := Engine.get_physics_frames()  # 한 마무리에 한 번 (노도 메아리가 해룡참을 다시 써도 두 번 안 나감, 검토 12-13)
	if ctx.player.has_meta(&"yi_storm_frame") and now - int(ctx.player.get_meta(&"yi_storm_frame")) < FOLLOW_GAP_FRAMES:
		return 0
	ctx.player.set_meta(&"yi_storm_frame", now)
	var caster := ctx.player.get_node_or_null("SkillCaster") as SkillCaster if ctx.player.is_inside_tree() else null
	var c := caster.def_of(SkillCaster.Slot.COUNTER) as CounterSlashSkill if caster else ctx.player.hero.kit.counter as CounterSlashSkill
	if c == null:
		return 0
	c = SkillGrowthData.get_default().scaled_def(c) as CounterSlashSkill  # 반격 성장(경지·패)도 따른다 (이어 베기와 같게)
	return c.blades(ctx, finish_blades) if c else 0


## 칼 갈래 변형: delay초 뒤 반격의 순간이동 벰 (반격 기술 데이터 그대로, 피해만 비율). 반환: 예약했는지 (시험).
func counter_follow(ctx: SkillContext) -> bool:
	if counter_follow_ratio <= 0.0 or ctx.player == null or not ctx.player.is_inside_tree():
		return false
	var caster := ctx.player.get_node_or_null("SkillCaster") as SkillCaster
	var c := caster.def_of(SkillCaster.Slot.COUNTER) as CounterSlashSkill if caster else null
	if c == null or c.cone_deg <= 0.0:
		return false
	var now := Engine.get_physics_frames()  # 한 번의 마무리에 한 번 (노도 메아리가 해룡참을 다시 써도 이어 베기는 두 번 안 나감, 검토 12-08)
	if ctx.player.has_meta(&"yi_follow_frame") and now - int(ctx.player.get_meta(&"yi_follow_frame")) < FOLLOW_GAP_FRAMES:
		return false
	ctx.player.set_meta(&"yi_follow_frame", now)
	var ratio := counter_follow_ratio
	TickDelay.after(ctx.player, counter_follow_delay, func() -> void:
		if not (is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and not ctx.player.is_dead()):
			return
		# 진짜 반격처럼: 성장 단계 사본(반경·벰 수)과 반격 자신의 판 (마무리 칼 박힘·해룡참 그림을 나누지 않음, 검토 12-08)
		var d := (SkillGrowthData.get_default().scaled_def(c) as CounterSlashSkill).duplicate() as CounterSlashSkill
		d.vfx_hit = null  # 가벼운 이어 베기: 적마다 터지는 그림·큰 터짐 없이 칼자국·순간이동·불꽃만 (그리기 호출, 메인 12-08)
		d.light_follow = true
		var fc := SkillContext.new()
		fc.player = ctx.player
		fc.world = ctx.world
		fc.fx = ctx.fx
		fc.projectile_scene = ctx.projectile_scene
		fc.enemy_source = ctx.enemy_source
		fc.hit_stop_enabled = ctx.hit_stop_enabled
		fc.skill = d
		d.follow_cuts(fc, ratio))
	return true


## 겹물결: delay초 뒤 같은 자리를 다시 벤다 (그때 반경 안 적, 넉백 없이 작은 밀기).
func _again(ctx: SkillContext, center: Vector2, delay: float) -> void:
	if not is_instance_valid(ctx.player):
		return
	TickDelay.after(ctx.player, delay, func() -> void:  # 물리 틱으로 (SceneTree 타이머는 시뮬에서 안 돎, sim_parity #2)
		if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
			return
		if ctx.player.global_position.distance_to(center) > radius * 3.0:
			return  # 구역 넘기(ZoneHop.cancel_runs가 못 끊는 타이머) 뒤에는 옛 자리에서 베지 않는다
		ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
		if ctx.fx and range_rings:
			ctx.fx.add_ring(center, radius * 1.05, 0.3, fx_color)
		for en in BeatHits.alive(ctx.enemies_in_radius(center, radius)):
			ComboSteps.push_out(en, center, 0.0, knockback * 0.4)
			ctx.hit(en, damage))


## 부채 파도: 누르는 순간 부채 안 적을 정하고, 파도가 닿는 거리 순서로 wave_time 안에 벤다.
func _cast_fan(ctx: SkillContext, center: Vector2) -> SkillRun:
	var dir := fan_dir(ctx, center)
	var reach := fan_reach()
	if BodyMotion.owns(ctx.player, self):  # 집 소환·다른 영웅 몸으로 쓸 때는 몸을 내딛지 않는다 (HomeSummonCast)
		BodyMotion.lunge(ctx.player, self, dir)
	var targets := fan_targets(ctx, center, dir)
	var frame := YiFinisherFrame.get_default()
	if dragon and not frame.is_now():  # 순신 4타 틀 정리판 A·사임당식 (12-18): 그림 층·판정 시각·멈춤 자리만 다름
		return YiFinisherCast.cast(self, ctx, center, dir, targets, frame)
	var head: InkDragonFx = null
	var look := HaeryongLook.get_default()
	var show := dragon != null and look.dragon_now(ctx.player)  # 큰 용은 가끔 (해룡참 크기 12-18), 판정 시각은 용 길 그대로
	if show:
		head = InkDragonFx.spawn(ctx, dragon, center, dir, reach + ring_edge_px, fan.deg, vfx_level)
		look.shape(head)
		for i in (GrowthStep.n(dragon.extra_by_stage, vfx_level, 0) if look.twins else 0):  # 높은 단계: 번갈아 반대로 휘감는 용이 더 붙는다 (12-10)
			var twin := InkDragonFx.spawn(ctx, dragon, center, dir, (reach + ring_edge_px) * (0.9 - 0.1 * (i / 2)), fan.deg, vfx_level)
			if twin:
				twin.side = -twin.side if i % 2 == 0 else twin.side
				twin.size_k *= pow(dragon.twin_size, 1 + i / 2)
				look.shape(twin)
	if not show or GrowthStep.on(dragon.crests_from_stage, vfx_level):  # 단계가 오르면 용 뒤로 물마루 (12-10); 용 없는 차례는 물마루만
		look.shape_crest(FanWaveFx.spawn(ctx, fan, center, dir, reach + ring_edge_px, vfx_level))
	if fan.burst_vfx and (dragon == null or dragon.keep_burst or GrowthStep.on(dragon.burst_from_stage, vfx_level)):
		Feedback.vfx_burst(fan.burst_vfx, center + dir * reach * 0.55, dir, vfx_level, reach * 0.45)
	Feedback.vfx_burst(fan_layers, center + dir * reach * 0.85, dir, vfx_level, reach * 0.35)  # 부채 끝 쪽 (영웅 몸을 덮지 않게)
	if element != &"":
		ElementEvents.emit(element, center + dir * reach * 0.5, reach * 0.5)  # 무대 장치 반응 (들불 끄기)
	Feedback.impact_haptic()
	whirl_at(ctx, center + dir * reach * 0.5, reach * 0.5, dir)
	for b in range(1, beats):
		fan_again(ctx, center, dir, beat_interval * b)
	recut(ctx, center, dir)
	var delays := PackedFloat32Array()
	var half := deg_to_rad(fan.deg) * 0.5
	for en in targets:
		var dist := en.global_position.distance_to(center)
		if dragon and dist > fan.near_share * fan_reach():  # 몸 앞(near_share 안, 겨눈 적)은 누르는 순간 그대로, 그 너머는 용 머리가 그 각도를 지날 때
			delays.append(InkDragonFx.pass_time(dragon, dir, half, dir.angle_to(en.global_position - center)))
		else:
			delays.append(wave_delay(dist))
	if fx_beats and (show or dragon == null):  # 짜인 연출 (용 없는 작은 차례는 정점 터짐도 없이 물마루만, 해룡참 크기 12-18): 용 머리 길 (center 기준 → 세계) + 맞는 적마다 그 시각에 (몸 위 호)
		var path := (func(p: float) -> Vector2: return center + head.point(p)) if head else Callable()
		FxBeatPlay.play(fx_beats, vfx_level, center, dir, reach + ring_edge_px, path, FxBeatPlay.hits_of(targets, 0.0, delays))
	FlipbookFx.cue(flip_cue, GrowthStep.stage(vfx_level), center, dir, reach + ring_edge_px)  # 정점 여러 장 (스위치 '여러 장 효과')
	return ctx.sweep_timed(center, targets, func(en: Enemy) -> bool:
		ComboSteps.push_out(en, center, launch_px, knockback)
		return ctx.hit(en, damage), dragon.sweep_time if dragon else fan.wave_time, delays)


## 파도가 dist(px)에 닿는 시각: 몸 앞 near_share(닿는 끝 대비) 안은 누르는 순간, 그 너머는 끝까지 wave_time에 걸쳐.
func wave_delay(dist: float) -> float:
	var k := dist / maxf(fan_reach(), 1.0)
	return fan.wave_time * clampf((k - fan.near_share) / maxf(1.0 - fan.near_share, 0.001), 0.0, 1.0)


func fan_reach() -> float:
	return radius * (fan.reach_mult if fan else 1.0)


## 부채 쪽: 반격 부채와 같은 규칙 (SkillAim.cone_dir).
func fan_dir(ctx: SkillContext, center: Vector2) -> Vector2:
	return SkillAim.cone_dir(ctx, center)


## 부채 안 적 (닿는 끝 + 적 몸, 각도는 반각 + 0.15 여유 — 반격 부채와 같음).
func fan_targets(ctx: SkillContext, center: Vector2, dir: Vector2) -> Array[Enemy]:
	return fan.targets(ctx, center, dir, fan_reach())


## 큰 변형 소용돌이 (whirl_time > 0): at에 반경 radius_px로 남는다 (부채 시전·4타 틀 공용).
func whirl_at(ctx: SkillContext, at: Vector2, radius_px: float, dir: Vector2) -> void:
	if whirl_time <= 0.0:
		return
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = radius_px
	z.duration = whirl_time
	z.interval = whirl_interval
	z.damage = whirl_damage
	z.pull = whirl_pull
	z.color = fx_color
	ctx.add_to_world(z, at)
	if whirl_stroke:  # 사임당식도 같은 그림 (12-18 메인 '시간 층만')  # 12-18 '패는 같은 붓획으로': 웅덩이 그림 대신 둥근 붓획 하나가 그어지고 남았다 마름
		z.no_art = true
		BrushArcFx.spawn(ctx, whirl_stroke, at, dir, radius_px / whirl_stroke.radius_k, 360.0, 0.2, vfx_level, whirl_time)
	else:
		Feedback.vfx_burst(whirl_vfx, at, dir, vfx_level, z.radius)


## 겹물결 (부채): delay초 뒤 같은 자리·쪽으로 다시 한 번 (그때 부채 안 적, 작은 밀기).
func fan_again(ctx: SkillContext, center: Vector2, dir: Vector2, delay: float) -> void:
	_fan_cut(ctx, center, dir, delay, damage, knockback * 0.4, true)


## 거듭 베기 (recut_time > 0): recut_interval초마다 같은 부채를 다시 (가벼운 벰, 밀기 없음). 반환: 예약한 벰 수 (시험).
func recut(ctx: SkillContext, center: Vector2, dir: Vector2) -> int:
	if recut_time <= 0.0 or recut_interval <= 0.0 or ctx == null or not is_instance_valid(ctx.player):
		return 0
	var n := floori(recut_time / recut_interval + 0.001)
	for i in n:
		_fan_cut(ctx, center, dir, recut_interval * (i + 1), recut_damage, 0.0, false)
	return n


## 부채 다시 베기 한 번 (겹물결·거듭 베기 공용): delay초 뒤 그때 부채 안 적. 그림: 정리판·사임당식은 칼끝 용 다시 (물마루 없음).
func _fan_cut(ctx: SkillContext, center: Vector2, dir: Vector2, delay: float, dmg: int, push: float, stop: bool) -> void:
	TickDelay.after(ctx.player, delay, func() -> void:
		if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
			return
		if ctx.player.global_position.distance_to(center) > radius * 3.0:
			return  # 구역 넘기 뒤에는 옛 자리에서 베지 않는다
		var look := HaeryongLook.get_default()
		var frame := YiFinisherFrame.get_default()
		if dragon and not frame.is_now():  # 12-18 '칼질 우선': 다시 벨 때도 칼끝 용만 (물마루 뺌)
			YiSwingStroke.brush_node(InkDragonFx.spawn(ctx, frame.clean_dragon, center, dir, fan_reach() + ring_edge_px, fan.deg, vfx_level))
		elif dragon and look.rebeat_dragon:
			look.shape(InkDragonFx.spawn(ctx, dragon, center, dir, fan_reach() + ring_edge_px, fan.deg, vfx_level))
		elif dragon == null or look.rebeat_crest:
			look.shape_crest(FanWaveFx.spawn(ctx, fan, center, dir, fan_reach() + ring_edge_px, vfx_level))
		for en in BeatHits.alive(fan_targets(ctx, center, dir)):
			if push > 0.0:
				ComboSteps.push_out(en, center, 0.0, push)
			ctx.hit(en, dmg, stop))
