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
## 용이 휘감는 폭(도, 맞는 부채도 같다). 0이면 fan의 각도. 넓게 패가 키운다 (30: 길이 대신 폭).
@export var cone_deg: float = 0.0
@export_group("겹물결 (판 안 패)")
## 켜면 더해진 베기가 같은 자리의 메아리 대신 서로 감기며 나아가는 꽈배기 용 (YiDragonBraid).
@export var ribs: bool = false
## 베기 횟수. 2 이상이면 beat_interval초마다 같은 자리를 다시 한 바퀴 벤다 (한 번에 피해 damage 그대로, 고리도 다시).
@export var beats: int = 1
@export var beat_interval: float = 0.10
## 덧타 한 번의 피해 = damage × 이 비율 (12-23 사용자 '너무 많이 나와서 계속 나오는 느낌': 절반). 이름에 ratio라 성장 배율이 다시 키우지 않는다.
@export var beat_ratio: float = 0.5
@export var boss_k: float = 1.0  ## 벰과 더해진 용이 대장에게 주는 피해 배율 (거듭 베기·변형은 아님)
## 덧타 번호(1부터)마다 뒤따르는 용의 크기·투명도 (갈수록 작고 옅게). 번호가 넘으면 마지막 값.
@export var beat_look: PackedFloat32Array = PackedFloat32Array([0.8, 0.65, 0.5, 0.4])
## 거듭 베기 자국: 용 대신 바닥에 남는 옅은 물결 자국의 짙기 (피해는 그대로).
@export var recut_trace_alpha: float = 0.4
## 덧타 그림이 모두 끝나는 때(초, 해룡참 시작부터).
@export var beat_end: float = 0.4
@export_group("부채 겹")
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
@export_group("32 변형 · 무는 용 / 부서지는 용 (HaeryongForms)")
## 0보다 크면 휘감은 뒤 이 거리(px) 안 가장 센 적을 용이 한 번 문다 (피해 = damage × bite_ratio).
@export var bite_reach: float = 0.0
@export var bite_ratio: float = 1.3
## 완성 (두 줄 가득, 0보다 크면): 용들이 함께 물고, 마지막에 무는 용이 이만큼 더 세게 문다 (damage 대비, 대장은 finish_boss_ratio). 부서짐은 없다.
@export var finish_ratio: float = 0.0
@export var finish_boss_ratio: float = 0.5
## 부서지는 용을 고른 때만 (완성은 0): 문 뒤 용들이 앞 부채 가득 한 번 터진다 (닿는 끝 = fan_reach × shatter_k, 피해 = damage × shatter_ratio, 바깥으로 shatter_launch px).
@export var shatter_k: float = 0.0
@export var shatter_ratio: float = 2.0
@export var shatter_launch: float = 150.0
## 부서지는 물마루가 대장에게 줄 몫 배 (졸병은 그대로).
@export var shatter_boss_k: float = 1.0
@export_group("갈래 변형 · 마무리 순간이동 벰 (칼 갈래, 카드 개편 4a)")
## 0보다 크면 4타 마무리(해룡참) 뒤 counter_follow_delay초에 반격의 순간이동 벰이 이어진다 (피해 = 반격 피해 × 이 비율).
## 이름에 ratio = TapCombo.scaled_def가 다시 키우지 않는다. 반격이 부채 벰(cone_deg)이 아니면 없음.
@export var counter_follow_ratio: float = 0.0
@export var counter_follow_delay: float = 0.2
@export_group("갈래 간판 · 검기 폭풍 (칼 갈래 6장, 사용자 12-13 '추천' 2)")
## 0보다 크면 해룡참마다 반격의 사방 검기(CounterSlashSkill.blades)를 이 수만큼 쏜다 (검기 피해·그림은 반격 데이터).
@export var finish_blades: int = 0
## 검기 폭풍은 해룡참 몇 번에 한 번 (12-23 사용자 승인 '세 번에 한 번'). 센 수는 영웅 meta. 한 번 전엔 칼끝에 '검기 1/3' 작은 글.
@export var storm_every: int = 3
## 검기 폭풍 곧은 검기의 굵기 배 (1 아래면 가늘고 어둡게; 1 넘으면 굵게, 12-24 '변형 ②가 안 보인다')
@export var storm_look_k: float = 0.82
## 검기 폭풍 곧은 검기 뒤 자취 길이 (px, 0 = 없음): 0.3초는 보이게 (12-25)
@export var storm_trail_px: float = 0.0
## 검기 폭풍의 날아가는 칼날 그림·크기·색 (31: 곧은 획과 자취가 흰 세모·회색 세모로 보였다 → 초승달). 비면 반격의 곧은 획.
@export var storm_art: Texture2D
@export var storm_art_size: Vector2 = Vector2(80, 43)
@export var storm_tint: Color = Color(0.86, 0.93, 1.0)
@export var storm_label_size: int = 22
@export var storm_label_color: Color = Color(0.92, 0.86, 0.6)  # 금빛 (큰 패 카드 색과 같게)
## 이어 베기·검기 폭풍 사이 최소 간격 (FinisherOnce): 노도 메아리 같은 다시 쓰기가 한 번 더 내지 않게.
## 게임은 물리 틱 45 (예전 그대로), 결정 시계가 있는 시뮬·시험은 0.75초 (= 60틱의 45).
const FOLLOW_GAP_FRAMES := 45
const FOLLOW_GAP := 0.75
const HELD_PX := 100.0
const HELD_RAD := 1.2
const STORM_KEY := &"yi_storm_at"
const STORM_COUNT := &"yi_storm_n"  # 영웅 meta: 지금까지 센 해룡참 수 (검기 폭풍은 storm_every번에 한 번)
const RECUT_GEN := &"yi_recut_gen"  # 영웅 meta: 거듭 베기 자리 번호 (새로 베면 앞 자리 예약이 사라진다)
const FOLLOW_KEY := &"yi_follow_at"


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := ctx.player.global_position
	counter_follow(ctx)
	storm_blades(ctx)
	if fan == null:  # 12-18 사용자 '순신은 원형 스킬 쓰지 말자': 예전 원 갈래는 지움 — 부채가 있어야 벤다
		push_warning("HaeryongSkill: fan 없음 (원 갈래는 12-18에 지움)")
		return SkillRun.instant(0)
	var run := _cast_fan(ctx, center)
	HaeryongForms.after(self, ctx, center, fan_dir(ctx, center))
	return run


## 칼 갈래 간판: 반격의 사방 검기를 finish_blades개 (반격이 다른 기술이면 없음). 반환: 쏜 수 (시험).
func storm_blades(ctx: SkillContext) -> int:
	if finish_blades <= 0 or ctx == null or ctx.player == null or ctx.player.hero == null or ctx.player.hero.kit == null:
		return 0
	if not FinisherOnce.open(ctx.player, STORM_KEY, FOLLOW_GAP, FOLLOW_GAP_FRAMES):  # 한 마무리에 한 번 (노도 메아리가 해룡참을 다시 써도 두 번 안 나감, 검토 12-13)
		return 0
	var every := maxi(storm_every, 1)
	var n := int(ctx.player.get_meta(STORM_COUNT, 0)) + 1
	if n < every:  # 아직 아님: 센 수를 보인다
		ctx.player.set_meta(STORM_COUNT, n)
		if ctx.fx:
			ctx.fx.add_label(ctx.player.global_position + Vector2(0, -60), Loc.t("검기 %d/%d") % [n, every], storm_label_color, storm_label_size, 0.7)
		return 0
	ctx.player.set_meta(STORM_COUNT, 0)
	var caster := ctx.player.get_node_or_null("SkillCaster") as SkillCaster if ctx.player.is_inside_tree() else null
	var c := caster.def_of(SkillCaster.Slot.COUNTER) as CounterSlashSkill if caster else ctx.player.hero.kit.counter as CounterSlashSkill
	if c == null:
		return 0
	c = SkillGrowthData.get_default().scaled_def(c) as CounterSlashSkill  # 반격 성장(경지·패)도 따른다 (이어 베기와 같게)
	return c.blades(ctx, finish_blades, storm_look_k, storm_trail_px, storm_art, storm_art_size, storm_tint) if c else 0  # 용이 주인공: 검기 폭 -18%·한 단계 어둡게 (astra 12-19)


## 칼 갈래 변형: delay초 뒤 반격의 순간이동 벰 (반격 기술 데이터 그대로, 피해만 비율). 반환: 예약했는지 (시험).
func counter_follow(ctx: SkillContext) -> bool:
	if counter_follow_ratio <= 0.0 or ctx.player == null or not ctx.player.is_inside_tree():
		return false
	var caster := ctx.player.get_node_or_null("SkillCaster") as SkillCaster
	var c := caster.def_of(SkillCaster.Slot.COUNTER) as CounterSlashSkill if caster else null
	if c == null or c.cone_deg <= 0.0:
		return false
	if not FinisherOnce.open(ctx.player, FOLLOW_KEY, FOLLOW_GAP, FOLLOW_GAP_FRAMES):  # 한 번의 마무리에 한 번 (노도 메아리가 해룡참을 다시 써도 이어 베기는 두 번 안 나감, 검토 12-08)
		return false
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


## 부채 파도: 누르는 순간 부채 안 적을 정하고, 파도가 닿는 거리 순서로 wave_time 안에 벤다.
func _cast_fan(ctx: SkillContext, center: Vector2) -> SkillRun:
	var dir := fan_dir(ctx, center)
	ctx.blow_side = int(InkDragonFx.sweep_side(dir, deg_to_rad(fan_deg()) * 0.5))  # 용(칼끝)이 휘감는 쪽
	var reach := fan_reach()
	if BodyMotion.owns(ctx.player, self):  # 집 소환·다른 영웅 몸으로 쓸 때는 몸을 내딛지 않는다 (HomeSummonCast)
		BodyMotion.lunge(ctx.player, self, dir)
	var targets := fan_targets(ctx, center, dir)
	var frame := YiFinisherFrame.get_default()
	if dragon:  # 순신 4타 틀 사임당식 (12-18, 12-20 스위치 접음): 그림 층·판정 시각·멈춤 자리
		return YiFinisherCast.cast(self, ctx, center, dir, targets, frame)
	var head: InkDragonFx = null
	var look := HaeryongLook.get_default()
	var show := dragon != null and look.dragon_now(ctx.player)  # 큰 용은 가끔 (해룡참 크기 12-18), 판정 시각은 용 길 그대로
	if show:
		head = InkDragonFx.spawn(ctx, dragon, center, dir, reach + ring_edge_px, fan_deg(), vfx_level)
		look.shape(head)
		for i in (GrowthStep.n(dragon.extra_by_stage, vfx_level, 0) if look.twins else 0):  # 높은 단계: 번갈아 반대로 휘감는 용이 더 붙는다 (12-10)
			var twin := InkDragonFx.spawn(ctx, dragon, center, dir, (reach + ring_edge_px) * (0.9 - 0.1 * (i / 2)), fan_deg(), vfx_level)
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
	for b in range(1, beats):
		fan_again(ctx, center, dir, beat_interval * b, b)
	recut(ctx, center, dir)
	var delays := PackedFloat32Array()
	var half := deg_to_rad(fan_deg()) * 0.5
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
	var shared := AnswerSplit.shares(targets, center, dir)  # 답 물건은 겨눈 하나만 온 피해 (12-23)
	return ctx.sweep_timed(center, targets, func(en: Enemy) -> bool:
		ComboSteps.push_out(en, center, launch_px, knockback)
		return ctx.hit(en, AnswerSplit.dmg(shared, en, damage)), dragon.sweep_time if dragon else fan.wave_time, delays)


## 파도가 dist(px)에 닿는 시각: 몸 앞 near_share(닿는 끝 대비) 안은 누르는 순간, 그 너머는 끝까지 wave_time에 걸쳐.
func wave_delay(dist: float) -> float:
	var k := dist / maxf(fan_reach(), 1.0)
	return fan.wave_time * clampf((k - fan.near_share) / maxf(1.0 - fan.near_share, 0.001), 0.0, 1.0)


func fan_deg() -> float:
	return cone_deg if cone_deg > 0.0 else (fan.deg if fan else 150.0)


func fan_reach() -> float:
	return radius * reach_scale()


## 반지름보다 얼마나 멀리 닿나 (부채 파도, SkillGrowthData.free_cap이 본다).
func reach_scale() -> float:
	return fan.reach_mult if fan else 1.0


## 부채 쪽: 반격 부채와 같은 규칙 (SkillAim.cone_dir).
func fan_dir(ctx: SkillContext, center: Vector2) -> Vector2:
	return SkillAim.cone_dir(ctx, center)


## 부채 안 적 (닿는 끝 + 적 몸, 각도는 반각 + 0.15 여유 — 반격 부채와 같음).
func fan_targets(ctx: SkillContext, center: Vector2, dir: Vector2) -> Array[Enemy]:
	var out := fan.targets(ctx, center, dir, fan_reach(), fan_deg())
	if ribs:  # 대장은 그림의 끝(ring_edge_px 밖)에 몸이 닿으면 맞는다: 용이 몸에 닿았는데 빗나가지 않게 (32, 졸병은 그대로)
		for en in fan.targets(ctx, center, dir, fan_reach() + ring_edge_px, fan_deg()):
			if en.data != null and en.data.is_boss and not en in out:
				out.append(en)
	return out


## 용 한 마리가 en에게 주는 피해 (대장은 on_boss를 더하고 boss_k배).
func dmg_on(en: Enemy, dmg: int, on_boss: int = 0) -> int:
	return maxi(roundi((dmg + on_boss) * boss_k), 1) if en.data != null and en.data.is_boss else dmg


## 더해진 용 한 마리 몫: 무는 틀(delay초 뒤)에 부채 안 적 (그림은 YiDragonBraid가 따로). 밀어내기는 마지막 용만 (첫 벰 몫까지).
func rib_hit(ctx: SkillContext, center: Vector2, dir: Vector2, delay: float, last: bool = false, more: float = 1.0, held: Array[int] = []) -> void:
	var together := YiDragonBraid.together(self)
	var extra := finish_ratio if last else 0.0
	var on_boss := roundi(damage * (finish_boss_ratio - finish_ratio)) if extra > 0.0 else 0
	_fan_cut(ctx, center, dir, delay, maxi(roundi(damage * (beat_ratio * more + extra)), 1), knockback if last else 0.0, last and together, -1, 0.0, launch_px if last else 0.0, on_boss, held)


## 더해진 용 한 마리가 휘감고 지나가며 (when(p) = 그 머리가 부채 자리 p를 지나는 때) 시전 때 부채 안 적을 차례로 때리고, 무는 때(when(1))에는 그새 들어선 적도 문다. 한 마리는 한 적을 한 번만. 밀기 없음.
func rib_pass(ctx: SkillContext, center: Vector2, dir: Vector2, when: Callable, more: float = 1.0) -> void:
	var targets := fan_targets(ctx, center, dir)
	var shared := AnswerSplit.shares(targets, center, dir)
	var plain := maxi(roundi(damage * beat_ratio * more), 1)
	var done := {}
	var cut := func(list: Array[Enemy]) -> void:
		for en in list:
			if not done.has(en.get_instance_id()):
				done[en.get_instance_id()] = true
				ctx.hit(en, AnswerSplit.dmg(shared, en, dmg_on(en, plain)), false)
	for en in targets:
		var who: Array[int] = [en.get_instance_id()]
		TickDelay.after(ctx.player, float(when.call(fan_p(center, dir, en.global_position))), func() -> void:
			if is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
				cut.call(still_near(who, center, dir)))
	TickDelay.after(ctx.player, float(when.call(1.0)), func() -> void:
		if is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and ctx.player.global_position.distance_to(center) <= radius * 3.0:
			cut.call(BeatHits.alive(fan_targets(ctx, center, dir))))


## at이 부채를 휘감는 길의 어디쯤인가 (0 = 시작하는 끝, 1 = 무는 끝).
func fan_p(center: Vector2, dir: Vector2, at: Vector2) -> float:
	var half := deg_to_rad(fan_deg()) * 0.5
	return clampf((InkDragonFx.sweep_side(dir, half) * dir.angle_to(at - center) + half) / maxf(half * 2.0, 0.001), 0.0, 1.0)


## 겹물결 (부채): delay초 뒤 같은 자리·쪽으로 다시 한 번 (그때 부채 안 적, 작은 밀기).
func fan_again(ctx: SkillContext, center: Vector2, dir: Vector2, delay: float, nth: int = 1) -> void:
	_fan_cut(ctx, center, dir, delay, maxi(roundi(damage * beat_ratio), 1), knockback * 0.4, false, -1, beat_look_of(nth))  # 한 번 휘두름의 메아리: 같은 길, 갈수록 작고 옅게, 멈칫은 첫 칼만


## nth번째 덧타 그림의 크기·투명도 (beat_look 비면 1).
func beat_look_of(nth: int) -> float:
	if beat_look.is_empty() or nth <= 0:
		return 1.0
	return beat_look[mini(nth - 1, beat_look.size() - 1)]


## 거듭 베기 (recut_time > 0): recut_interval초마다 같은 부채를 다시 (가벼운 벰, 밀기 없음). 반환: 예약한 벰 수 (시험).
func recut(ctx: SkillContext, center: Vector2, dir: Vector2) -> int:
	if recut_time <= 0.0 or recut_interval <= 0.0 or ctx == null or not is_instance_valid(ctx.player):
		return 0
	var n := floori(recut_time / recut_interval + 0.001)
	var gen := int(ctx.player.get_meta(RECUT_GEN, 0)) + 1  # 12-23 사용자 승인: 한 자리에만 — 새로 베면 앞 자리의 남은 벰은 사라진다
	ctx.player.set_meta(RECUT_GEN, gen)
	_recut_trace(ctx, center, dir)
	for i in n:
		_fan_cut(ctx, center, dir, recut_interval * (i + 1), recut_damage, 0.0, false, gen)
	return n


## 거듭 베기 바닥 자국 (12-23 사용자 '계속 나오는 느낌'): 벨 때마다 용 대신, 있는 물마루 그림 한 장이 recut_time 동안 옅게 남아 마른다.
func _recut_trace(ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if fan == null or fan.art == null:
		return
	var d := fan.duplicate() as FanWaveData
	d.fade_time = recut_time
	var trace := FanWaveFx.spawn(ctx, d, center, dir, fan_reach() + ring_edge_px, vfx_level)
	if trace:
		trace.modulate.a = recut_trace_alpha


## 시전 때 부채 안에 있던 적(번호)은 그새 HELD_PX·HELD_RAD만큼 비켜서도 문다 (33: 무는 때가 늦어진 만큼 떼에 약해지지 않게).
func still_near(held: Array[int], center: Vector2, dir: Vector2) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for id in held:
		var en := instance_from_id(id) as Enemy
		if en == null or en.health == null or en.health.is_dead():
			continue
		var off := en.global_position - center
		if off.length() <= fan_reach() + SkillContext.edge_of(en) + HELD_PX and absf(dir.angle_to(off)) <= deg_to_rad(fan_deg()) * 0.5 + HELD_RAD:
			out.append(en)
	return out


## 부채 다시 베기 한 번 (겹물결·거듭 베기 공용): delay초 뒤 그때 부채 안 적. 그림: 정리판·사임당식은 칼끝 용 다시 (물마루 없음).
func _fan_cut(ctx: SkillContext, center: Vector2, dir: Vector2, delay: float, dmg: int, push: float, stop: bool, gen: int = -1, look: float = 1.0, launch: float = 0.0, on_boss: int = 0, held: Array[int] = []) -> void:
	TickDelay.after(ctx.player, delay, func() -> void:
		if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
			return
		if gen >= 0 and int(ctx.player.get_meta(RECUT_GEN, 0)) != gen:
			return  # 더 새로 벤 자리가 있다
		if ctx.player.global_position.distance_to(center) > radius * 3.0:
			return  # 구역 넘기 뒤에는 옛 자리에서 베지 않는다
		if look <= 0.0:
			pass  # 더해진 용: 그림은 YiDragonBraid가 띄운다
		elif gen >= 0:
			pass  # 거듭 베기: 그림 없음 — 바닥 자국은 recut()이 한 장만 깔아 둔다 (12-23)
		elif dragon:  # 12-18 '칼질 우선': 다시 벨 때도 칼끝 용만 (물마루 뺌) — 덧타는 갈수록 작고 옅게
			var dd := YiFinisherFrame.get_default().clean_dragon
			if look < 1.0:  # 덧타 그림은 모두 beat_end초 안에 끝나게 (번호가 뒤일수록 짧게)
				dd = dd.duplicate() as InkDragonData
				var kk := clampf((beat_end - delay) / maxf(dd.sweep_time * (1.0 + dd.body_len) + dd.fade_time, 0.01), 0.3, 1.0)
				dd.sweep_time *= kk
				dd.fade_time *= kk
			var dr := InkDragonFx.spawn(ctx, dd, center, dir, fan_reach() + ring_edge_px, fan_deg(), vfx_level)
			YiSwingStroke.brush_node(dr)
			if dr and look < 1.0:
				dr.size_k *= look
				dr.modulate.a = look
		else:
			HaeryongLook.get_default().shape_crest(FanWaveFx.spawn(ctx, fan, center, dir, fan_reach() + ring_edge_px, vfx_level))
		var hits := BeatHits.alive(fan_targets(ctx, center, dir))
		for en in still_near(held, center, dir):
			if not en in hits:
				hits.append(en)
		var shared := AnswerSplit.shares(hits, center, dir)  # 덧타도 같은 규칙 (12-23)
		for en in hits:
			if push > 0.0:
				ComboSteps.push_out(en, center, launch, push)
			ctx.hit(en, AnswerSplit.dmg(shared, en, dmg_on(en, dmg, on_boss) if look <= 0.0 else dmg), stop))
