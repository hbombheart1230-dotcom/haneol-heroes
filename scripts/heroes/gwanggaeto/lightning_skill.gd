class_name LightningSkill
extends SkillDef
## 광개토대왕 · 낙뢰(가칭): 충전할수록 많은 벼락이 주변 적에게 떨어진다 (가까운 적부터, 겹치지 않게).

const LEFT := 60.0  ## 벼락이 떨어진 자리에서 넓이 + 이만큼 벗어났으면 비킨 것 (px, 몸이 더 크면 몸만큼)
const NOW := -0.001  ## 이번 틱에 바로 맞는다 (0이면 갈퀴의 시각 반올림으로 절반은 한 틱 늦어, 멈칫 뒤에 숫자가 떴다)

@export var min_bolts: int = 1
@export var max_bolts: int = 6
@export var search_radius: float = 460.0
@export var damage: int = 40
## 벼락 하나의 피해 반경 (맞은 적 주변도 함께).
@export var splash_radius: float = 60.0
## 불똥 그림(vfx_impact) 끝 = 벼락이 닿는 끝: splash_radius + 적 몸 (예전엔 그림 크기 그대로라 판정의 1.4~1.6배).
@export var splash_edge_px: float = 20.0
@export var boss_catch: PackedFloat32Array = PackedFloat32Array()  ## 넓게 장 수마다, 정예부터의 큰 적을 이만큼(px) 모자라 비껴간 벼락은 그쪽으로 당겨진다 (BoltCatch). 비면 끔
@export_group("모으며 조준 (끌면)")
## 모으는 동안 끌면 그 방향 steer_reach px 자리를 가운데로 반경 FoeMark.circle() 안 적부터 벼락 (끌지 않으면 영웅 주변 자동).
@export var steer_reach: float = 240.0
@export var steer_by_wide: PackedFloat32Array = PackedFloat32Array([240.0])  ## 그려지는 조준 원의 반경 (넓게 0~4장, 적 몸 aim_edge_px까지). 벼락 크기 배율(growth_size)은 안 곱한다 (33)
## 조준 원에 더하는 적 몸(px): 벼락은 원 + 적 몸 안의 적에게 떨어진다 (SkillContext.enemies_in_radius).
@export var aim_edge_px: float = 20.0
@export_group("큰 변형 · 연쇄")
## 벼락마다 가까운 적에게 이만큼 더 튄다 (피해 chain_ratio배).
@export var chain_count: int = 0
@export var chain_ratio: float = 0.5
@export var chain_range: float = 180.0
@export_group("박자 (WaveRake, 해일검기와 같은 다단 타격)")
## 벼락이 차례로 떨어지는 간격(초), 사슬이 한 칸 건너뛰는 간격(초). 맞은 적은 crackle_hits번 지지직 (간격 crackle_interval), 피해는 그대로 나눠 마지막 타가 크게. crackle_hits 1이면 예전처럼 한 번에.
@export var bolt_beat: float = 0.07
@export var chain_beat: float = 0.09
@export var crackle_hits: int = 3
@export var crackle_interval: float = 0.045
## 벼락을 넓게 흩뿌림 (사용자 12-07 '빨리 많이 치게, 너무 짧은 느낌'): 켜면 벼락 수가 적 수에 묶이지 않고,
## 적 몫 벼락은 가까운 적부터 먼 적까지 고르게 고르고 남는 벼락은 둘레 바닥(해바라기 나선 자리)에 떨어진다 (번짐 반경 그대로).
## 끝 큰 벼락은 가장 가까운 적에게. 끄면 예전대로 가까운 적 순서로 적 수만큼.
@export var spread_bolts: bool = false
@export_group("다 모으면 끝 큰 벼락 (사용자 2026-12-06 ② A+B)")
## 1보다 크면 다 모았을 때 마지막 벼락만 반경이 이만큼 크고 last_gap초 늦게 '쾅' (흔들림·소리). 피해는 다른 벼락과 같다.
@export var last_radius_mult: float = 1.0
@export var last_gap: float = 0.0
@export var last_shake: float = 0.0
@export var last_sfx: StringName = &""
## 끝 큰 벼락 그림 (27, "확실히 한 방"): 맞는 순간 가운데 기둥으로 끌려드는 곁줄기 수 (0~8), 기둥 굵기 배율. 판정과 무관.
@export var big_strands: int = 3
@export var big_thick: float = 1.0
## 모으기 칸(0~stages)마다 놓자마자의 첫 줄기·마지막 줄기 굵기 배율 (1 = 보통, 끝 큰 벼락은 big_thick이 따로): 칸 차이가 바로 보이게 (사용자 12-29). 그림만.
@export var first_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var end_by_stage: PackedFloat32Array = PackedFloat32Array()
## 광개토 축 '무게' (메인 12-07): 끝 큰 벼락에 멈칫(초, 멈춤 끈 쪽은 없음)·땅울림 소리.
@export var last_stop: float = 0.0
@export var last_ground_sfx: StringName = &""
## 큰 변형 · 한 기둥 (패 v4): 0보다 크면 다 모았을 때 흩어지던 벼락은 pillar_scatter 몫만 남고, 큰 벼락이 같은 적 자리에 pillar_gap초마다 이만큼 거듭 내리꽂힌다 (굵기 pillar_thick배, 멈칫·번쩍은 첫 번만). 여운은 마지막 기둥 뒤.
@export var pillar_strikes: int = 0
@export var pillar_scatter: float = 0.25
@export var pillar_gap: float = 0.22
@export var pillar_thick: float = 1.4
## 첫 기둥이 꽂힌 뒤 서 있는 시간(초). 0.1초면 번쩍하고 사라져 29보다 약했다 (12-26). 뒤따르는 기둥은 다음 것이 꽂히기 전에 꺼진다.
@export var pillar_first_stay: float = 0.28
## 완성: 정예부터 꽂힌 기둥의 둘레 적이 맞는 배율. 31은 누를 때 둘레였던 적이 어디로 가든 다 맞았고, 이제는 큰 적을 따라간 기둥이 닿은 적만 맞아 섞인 싸움이 0.8배였다 (12-26 실측). 광개토는 1.1 (12-27: 1.5면 흩어진 떼와 섞인 싸움이 31의 1.48배)
@export var stand_side: float = 1.5
@export var stand_late: float = 0.25  ## 완성: 졸병에게 꽂힌 기둥에 나중에 들어온 졸병의 배율. 31은 아예 안 맞았다 (쫓아오는 떼가 31의 1.37배였다)
@export var pillar_grow: float = 1.0  ## 변형 벼락 기둥: 1보다 크면 끝에는 이만큼 굵어지고, 마지막에 땅을 크게 가르며 끝난다 (여운 없음)
@export var form_boss: Vector2 = Vector2(1.08, 1.25)  ## 변형 둘이 정예부터 더 주는 몫 (기둥에 꽂힘 · 그물이 번쩍임): 졸병 몫은 그대로 두고 대장만 (12-26)
@export var pillar_hit: float = 0.94  ## 벼락 기둥: 꽂힌 적이 한 번에 맞는 배율
@export var pillar_side: float = 0.48  ## 벼락 기둥: 그 둘레 적이 맞는 배율 (한 적을 때리는 변형)
@export var pillar_near: float = 0.7  ## 기둥에 바로 붙은 적(50px 안)의 배율, 100px부터 pillar_side
## 변형 튀는 벼락: 0보다 크면 기둥은 한 번만 꽂히고, 거기서 이만큼의 적에게 번갯줄이 이어진다 (BoltWebZone). 한 번 = damage × leap_ratio.
@export var leap_count: int = 0
@export var leap_ratio: float = 1.2
@export var leap_near: float = 3.3  ## 바로 옆 적으로 튀는 짧은 줄은 이만큼 더 세다 (멀리 튈수록 약해진다)
@export var leap_mixed: float = 3.5  ## 큰 적에게서 떨어져 선 떼(190 밖)로 뻗어 간 그물: 졸병이 맞는 줄은 이만큼 더 세다. 대장이 떼 가운데 서면 1배 (12-27)
@export var leap_big: float = 4.0  ## 거듭 꽂히던 것을 한 방에: 큰 벼락 하나의 피해 배율
@export var leap_root: float = 3.2  ## 그물이 번쩍일 때 큰 벼락이 꽂힌 적이 맞는 배율
## 기 모았다 쾅 (사용자 2026-12-08): 모으는 동안 번개 기운·어두워지는 하늘·차오르는 소리, 끝 큰 벼락 직전 멈칫, 쾅에 번쩍임. 그림만. 비면 예전. 판정·피해는 그대로 (큰 벼락의 멈춤·흔들림·북·땅 자국은 위 last_* 그대로).
@export var buildup: ChargeBuildupData
@export_group("끝 번개 여운 (사용자 2026-12-07 '광개토도 모으기 스킬이 짧고 범위가 좁아')")
## 다 모은 끝 큰 벼락 뒤 linger_delay초부터 linger_interval초마다 linger_pulses번, 큰 벼락 자리 반경(× linger_radius_k) 안 적에게 지지직 한 타 (damage × linger_hit_ratio = 지지직 한 타 몫, 한 타 피해 그대로) + 작은 번개 그림. 0번이면 끔.
@export var linger_pulses: int = 0
@export var linger_delay: float = 0.2
@export var linger_interval: float = 0.2
@export var linger_radius_k: float = 1.0
@export var linger_hit_ratio: float = 0.34


## n개 가운데 i번째 줄기의 굵기 배율 (모으기 칸).
func strike_k(i: int, n: int, charge: float) -> float:
	return ChargeScaling.pick(end_by_stage if i == n - 1 else first_by_stage, charge_scaling, charge, 1.0) if i == n - 1 or i == 0 else 1.0


## 모은 만큼 벼락 수 (charge_scaling이 있으면 그 마디대로 계단, 다 모으면 max_bolts).
func bolt_count(charge: float) -> int:
	if charge_scaling:  # 다 모으면 full_count_bonus개 더 (중간 마디는 그대로)
		return roundi(charge_scaling.between(min_bolts, max_bolts, charge)) + (charge_scaling.full_count_bonus if charge_scaling.is_full(charge) else 0)
	return roundi(lerpf(min_bolts, max_bolts, clampf(charge, 0.0, 1.0)))


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var center := ctx.player.global_position
	ChargeRelease.play(ctx, self, charge, center, ctx.player.facing)  # 모은 만큼 흔들림, 다 모았으면 번쩍임
	var r := minf(search_radius, reach_end() - aim_edge_px) if FoeMark.form(self) else search_radius
	var ring := minf(r, StrongestFoe.PICK) if FoeMark.form(self) else r  # 바닥 벼락은 화면을 벗어나지 않게 모두의 끝(340) 안에만
	var cap := SkillGrowthData.get_default().free_radius_cap
	var capped := CardFree.range_capped() and cap > 0.0
	var far := maxf(cap, range_end) - aim_edge_px  # 고르는 끝: 이 기술의 끝 (range_end, 24판의 460 + 적 몸). 화면 밖의 적은 아래에서 뺀다
	if charge_aim and ctx.aim_steered:  # 끌어서 잡은 자리가 가운데
		center += aim(ctx) * steer_reach
		r = FoeMark.circle(self)  # 그려진 원 그대로 고른다 (전장의 범위 끝으로 줄이지 않는다, 33). 바닥 벼락은 여전히 끝(340) 안
		ring = r
		cap -= steer_reach
	elif capped:
		r = minf(r, far)
	if capped:
		ring = minf(ring, maxf(cap - aim_edge_px, 40.0))
	var targets: Array[Enemy] = []  # 죽어서 지워지기 전인 적은 빼고 고른다 (벼락이 헛되이 쓰이지 않게, Codex f7fa7cd)
	for en in FoeMark.within(self, ctx.enemies_in_radius(center, r), ctx):
		if en.health.is_alive() and StrongestFoe.seen(en):  # 고르는 것은 보이는 적만 (튀는 몫은 화면 끝 밖도 맞는다)
			targets.append(en)
	targets.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(center) < y.global_position.distance_squared_to(center))
	var hits := 0
	var struck := {}
	var beat_hits: Array = []  # 짜인 연출: 벼락 맞는 적·시각 (몸 위 호)
	var rake := WaveRake.standalone(ctx, center, crackle_interval)
	rake.sfx = &"mat_lightning"
	var t := 0.0
	var full := charge_scaling.is_full(charge) if charge_scaling else charge >= 0.999
	var pillar := maxi(pillar_strikes, 1) if full and not targets.is_empty() else 1
	if pillar > 1:  # 한 기둥은 가장 센 적에게 (30): 큰 벼락 자리 = targets의 첫 칸
		var top := FoeMark.pick(targets, ctx.player.global_position, FoeMark.form(self), FoeMark.end_of(self, ctx))
		if top:
			targets.erase(top)
			targets.push_front(top)
		else:
			pillar = 1
	var want := bolt_count(charge) if pillar <= 1 else maxi(ceili(bolt_count(charge) * pillar_scatter), 1)  # 한 기둥: 흩어지던 벼락을 한 적에게 모은다
	var spots := bolt_spots(targets, want, center, ring) if spread_bolts else []
	var count := spots.size() if spread_bolts else mini(want, targets.size())
	var has_big := full and last_radius_mult > 1.0 and count > 0 and (not spread_bolts or not targets.is_empty())
	var big_at := bolt_beat * (count - 1) + last_gap
	ChargeBuildupFx.release(ctx.player, big_at if has_big else 0.0)  # 하늘을 쾅까지 붙잡는다
	if has_big and buildup and buildup.pre_still > 0.0 and ctx.hit_stop_enabled:
		rake.schedule_fx(maxf(big_at - GwStorm.FALL - 0.01, 0.0), func() -> void:  # 숨 멈춤 → 기둥이 꽂힘 → 쾅 (기둥이 내려온 뒤 멈추면 그림이 소리보다 먼저 온다)
			if is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
				GwStorm.hush(ctx.fx)
				GameTime.stop(ctx.player.get_tree(), buildup.pre_still, 0.05, 0.0, true, 0.0, &"gw_lightning_pre"))
	for i in count:
		var big := has_big and i == count - 1
		var wk := strike_k(i, count, charge)
		if spread_bolts and spots[i] is Vector2:  # 바닥 벼락: 그 자리 번짐 반경 안 적만 (사슬 없음)
			hits += _bolt(ctx, rake, spots[i], damage, t, false, false, false, null, null, wk)
			t += bolt_beat
			continue
		var tg: Enemy = spots[i] if spread_bolts else targets[i]
		var mark := FoeMark.on(tg) if big and pillar > 1 else null  # 거듭 꽂힘은 적을 따라가고, 그 자리의 적이 맞는다
		var post: StandBoltFx = null
		if mark:
			mark.from = ctx.player.global_position
		if big and pillar > 1 and leap_count <= 0 and vfx_impact:  # 이어진 기둥 하나 (32)
			post = StandBoltFx.spawn(ctx, tg, t + last_gap, pillar_gap * (pillar - 1) + 0.04, pillar_gap, big_strands, big_thick * pillar_thick, pillar_grow)
		var blow := roundi(damage * leap_big) if big and leap_count > 0 and pillar > 1 else damage
		hits += _bolt(ctx, rake, tg.global_position, blow, t + (last_gap if big else 0.0), big, false, false, post, mark, wk)
		beat_hits.append({"pos": tg.global_position, "t": t + (last_gap if big else 0.0)})
		if big:
			if leap_count > 0 and pillar > 1:
				_leap(ctx, tg, t + last_gap)
				pillar = 0
			for k in range(1, pillar):  # 한 기둥: 같은 자리에 거듭
				hits += _bolt(ctx, rake, tg.global_position, damage, t + last_gap + pillar_gap * k, true, true, k < pillar - 1, post, mark)
				beat_hits.append({"pos": tg.global_position, "t": t + last_gap + pillar_gap * k})
			if pillar > 0 and not FoeMark.form(self):
				_linger(ctx, tg.global_position if mark else BoltCatch.onto(self, ctx, tg.global_position, splash_radius * last_radius_mult), t + last_gap + pillar_gap * (pillar - 1), mark)
		struck[tg.get_instance_id()] = true
		var from := tg.global_position
		var ct := t
		for c in chain_count:
			var next := _nearest_unstruck(ctx, from, struck)
			if next == null:
				break
			struck[next.get_instance_id()] = true
			ct += chain_beat
			var a := from
			var b := next.global_position
			rake.schedule(next, ct, _crackle(roundi(damage * chain_ratio)), _no_push(), (b - a).normalized(),
				func() -> void: _arc(ctx, a, b))  # 사슬이 건너뛰는 박자
			hits += 1
			from = b
		t += bolt_beat
	if hits > 0:
		ctx.shake(0.3)
	play_beats(center, ctx.player.facing, ring, func(p: float) -> Vector2: return center + Vector2.from_angle(TAU * p - PI * 0.5) * ring * 0.5,
		beat_hits)
	return SkillRun.instant(hits)


## 흩뿌림 차례 (spread_bolts): n개 자리. 적 몫(min(n, 적 수))은 거리순 적을 고르게 건너뛰며 골라 먼 쪽부터,
## 남는 몫은 center 둘레 반경 r 안 해바라기 나선 바닥 자리(Vector2) — 적 몫 사이사이에 섞고, 가장 가까운 적은 맨 끝(큰 벼락).
## targets는 가까운 순. 순수 (시험).
static func bolt_spots(targets: Array[Enemy], n: int, center: Vector2, r: float) -> Array:
	var m := mini(n, targets.size())
	var hit: Array = []
	for k in m:  # 거리순 목록을 고르게: k = 0이 가장 가까운 적
		hit.append(targets[floori(float(k) * targets.size() / m)])
	hit.reverse()  # 먼 적부터, 가장 가까운 적은 끝
	var ground: Array = []
	var g := n - m
	for k in g:  # 해바라기 나선 (고르게 퍼짐, 난수 없음 = 시뮬과 같은 자리)
		ground.append(center + Vector2.from_angle(k * 2.39996) * r * 0.92 * sqrt((k + 0.5) / g))
	var out: Array = []
	var gi := 0
	for k in hit.size():  # 적 벼락 사이에 바닥 벼락을 고르게 섞는다
		var want := roundi(float(k + 1) * g / maxf(hit.size(), 1.0)) if k < hit.size() - 1 else g
		while gi < want and gi < g and k < hit.size() - 1:
			out.append(ground[gi])
			gi += 1
		if k == hit.size() - 1:
			while gi < g:
				out.append(ground[gi])
				gi += 1
		out.append(hit[k])
	if hit.is_empty():
		out = ground
	return out


## 벼락 하나 (delay초 뒤): 줄기·불똥은 떨어질 때, 반경 안 적은 지지직 여러 번. 반환: 맞을 적 수.
## again = 한 기둥의 둘째부터 (멈칫·흔들림 없이). thin = 그 가운데 것은 가는 벼락 그림 (굵은 기둥은 처음과 끝만: 맞는 적이 보이게, 판정은 같다).
func _bolt(ctx: SkillContext, rake: WaveRake, spot: Vector2, dmg: int, delay: float, big: bool = false, again: bool = false, thin: bool = false, post: StandBoltFx = null, mark: FoeMark = null, wk: float = 1.0) -> int:
	var n := 0
	var sr := splash_radius * (last_radius_mult if big else 1.0)
	spot = BoltCatch.onto(self, ctx, spot, sr) if mark == null else spot
	var storm := GwStorm.of(ctx.fx) if vfx_impact else null
	if storm and post == null:  # 맞기 앞서 하늘에서 꽂기 시작해 맞는 순간 땅에 닿는다
		rake.schedule_fx(maxf(delay - GwStorm.FALL, 0.0), func() -> void:
			if is_instance_valid(storm):
				storm.fall(mark.now() if mark else spot, delay, big and not thin, false, big_strands, big_thick * (pillar_thick if pillar_strikes > 1 else 1.0) if big and not thin else wk,
					pillar_stay(again) if big and pillar_strikes > 1 else 0.49))
	var draw := func() -> void:
		var at := mark.now() if mark else spot
		if vfx_impact == null and ctx.fx:
			ctx.fx.add_slash(at + Vector2(0, -420), at, 10.0, 0.22, fx_color)  # 하늘에서 내리꽂힘
		var sk: SkillDef = ctx.skill if ctx.skill else self  # 벼락 길은 벽력돌파의 판이라 그쪽 그림도 비켜 준다 (겹쳐 그리지 않게)
		var keep := sk.vfx_impact
		if is_instance_valid(storm):  # 그림은 GwStorm이 맡고, 여기서는 소리·떨림·무대 장치만
			sk.vfx_impact = GwStorm.quiet(keep)
			if again and not thin and pillar_grow > 1.0:  # 벼락 기둥의 끝: 땅을 크게 가른다
				storm.land_big(at, (sr + splash_edge_px) * 1.3, false, GwStorm.stony(self))
				ctx.shake(last_shake)
				if last_sfx != &"" and Feedback.instance:
					Feedback.instance.play(last_sfx, 0.0, 0.85)
			elif again:
				storm.land_again(at, sr + splash_edge_px, post.swell() if is_instance_valid(post) else 1.0)
			elif big:
				storm.land_big(at, sr + splash_edge_px, leap_count > 0, GwStorm.stony(self))
			else:
				storm.land(at, sr + splash_edge_px, false, lerpf(1.0, 1.6, clampf(wk - 1.0, 0.0, 1.0)))
		ctx.impact(at, Vector2.ZERO, sr, sr + splash_edge_px)
		sk.vfx_impact = keep
		if big and not again:  # 끝 큰 벼락: 흔들림·소리 (한 기둥은 첫 번만)
			ctx.shake(last_shake)
			if last_sfx != &"" and Feedback.instance:
				Feedback.instance.play(last_sfx, 0.0)
			_weight(ctx)  # 멈칫·번쩍은 한 기술에 한 번
			ChargeBuildupFx.boom(ctx.player)  # 쾅 번쩍 + 하늘이 밝아진다
		if ctx.fx and range_rings:
			ctx.fx.add_ring(at, sr, 0.3, Color(1, 1, 1))
	var from := ctx.player.global_position  # 기술을 낸 자리
	for en in ctx.enemies_in_radius(spot, sr):
		n += 1
		if mark == null and not FoeMark.form(self):  # 기본기와 완성: 29 그대로, 누를 때 둘레였던 적이 맞는다
			rake.schedule(en, delay, _crackle(dmg), _no_push(), Vector2.DOWN, Callable())
		elif mark == null:
			var id := en.get_instance_id()
			rake.schedule_fx(delay, func() -> void:  # 변형: 떨어질 때 벼락에서 LEFT px 넘게 벗어났거나 기술의 끝 밖인 적은 안 맞는다
				var foe := instance_from_id(id) as Enemy
				if foe and foe.global_position.distance_to(spot) <= sr + maxf(LEFT, SkillContext.edge_of(foe)) and not StrongestFoe.within([foe] as Array[Enemy], from, FoeMark.end_of(self, ctx)).is_empty():
					rake.schedule(foe, NOW, _crackle(dmg), _no_push(), Vector2.DOWN))
		else:
			mark.known[en.get_instance_id()] = true
	if mark:
		rake.schedule_fx(delay, func() -> void: _strike_at(ctx, rake, mark, sr, dmg))
	rake.schedule_fx(delay, draw)  # 그림·쾅은 적과 따로 (먼저 맞은 벼락에 그 적이 지워져도 큰 벼락 쾅이 사라지지 않게, 검토 12-08)
	return n


## 쫓던 적의 지금 자리에 꽂혀 그 둘레의 적이 맞는다 (기둥이 옮겨 간 뒤 옛 자리의 적이 맞지 않게, 검토 12-26).
func _strike_at(ctx: SkillContext, rake: WaveRake, mark: FoeMark, r: float, dmg: int) -> void:
	var at := mark.now()
	var near := ctx.enemies_in_radius(at, r)
	for en in (StrongestFoe.within(near, mark.from, FoeMark.end_of(self, ctx)) if FoeMark.form(self) else near):
		if not FoeMark.here(en):
			continue
		rake.schedule(en, NOW, _crackle(roundi(dmg * mark.share(self, en, at))), _no_push(), Vector2.DOWN)


## 한 기둥이 꽂힌 뒤 서 있는 시간 (again = 둘째부터).
func pillar_stay(again: bool) -> float:
	return minf(pillar_gap - 0.02, 0.1) if again or leap_count > 0 else pillar_first_stay


## 끝 큰 벼락의 무게: 멈칫 + 땅울림 소리 (데이터가 비면 없음. 땅 그림은 GwStorm.land_big).
func _weight(ctx: SkillContext) -> void:
	if last_stop > 0.0 and ctx.hit_stop_enabled and is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
		GameTime.stop(ctx.player.get_tree(), last_stop, 0.05, 0.0, true, 0.0, &"gw_lightning_last")
	if last_ground_sfx != &"" and Feedback.instance:
		Feedback.instance.play(last_ground_sfx, 0.0, 0.8)


## 끝 번개 여운: big_at초 뒤 큰 벼락 자리에서 linger_pulses번 지지직 (물리 틱 TickDelay — 시뮬도 같은 틱). 반환: 건 여운 수 (시험).
func _linger(ctx: SkillContext, spot: Vector2, big_at: float, mark: FoeMark = null) -> int:
	if linger_pulses <= 0 or not is_instance_valid(ctx.player):
		return 0
	var r := splash_radius * last_radius_mult * linger_radius_k
	var dmg := maxi(roundi(damage * linger_hit_ratio), 1)
	var storm := GwStorm.of(ctx.fx) if vfx_impact else null
	var gen := Vector2i(CastLife.zone_of(ctx), CastLife.settled)
	for k in linger_pulses:
		var when := big_at + linger_delay + linger_interval * k
		if storm:  # 여운: 가는 벼락도 앞서 떨어져 치는 순간 닿는다
			TickDelay.after(ctx.player, maxf(when - GwStorm.FALL, 0.0), func() -> void:
				var at := mark.now() if mark else spot
				if _linger_alive(ctx, at, gen) and is_instance_valid(storm):
					storm.fall(at, GwStorm.FALL, false, true))
		TickDelay.after(ctx.player, when, func() -> void:
			var at := mark.now() if mark else spot
			if not _linger_alive(ctx, at, gen):
				return
			var keep := vfx_impact
			if is_instance_valid(storm):
				vfx_impact = GwStorm.quiet(keep)
				storm.land(at, r * 0.8 + splash_edge_px, true)
			ctx.impact_as(self, at, r * 0.8, r * 0.8 + splash_edge_px)
			vfx_impact = keep
			for en in ctx.enemies_in_radius(at, r):
				if en.health.is_alive():
					ctx.hit(en, dmg, false))
	return linger_pulses


## 여운이 칠 수 있는가: 영웅이 살아 있고 구역 넘기 뒤 옛 자리도, 싸움이 비고 패를 고른 뒤도 아니다 (해룡참 겹물결과 같은 지킴).
func _linger_alive(ctx: SkillContext, at: Vector2, gen: Vector2i) -> bool:
	return not CastLife.over(ctx, gen.x) and gen.y == CastLife.settled and ctx.player.global_position.distance_to(at) <= search_radius * 3.0


## 튀는 벼락: when초 뒤 큰 벼락이 꽂힌 적에게서 그물이 이어진다.
func _leap(ctx: SkillContext, foe: Enemy, when: float) -> void:
	var z := BoltWebZone.new()
	z.ctx = ctx
	z.no_art = true
	z.wait = when + BoltWebZone.AFTER
	z.first = foe
	z.at = foe.global_position
	z.from = ctx.player.global_position
	z.end = FoeMark.end_of(self, ctx)
	z.count = leap_count
	z.damage = maxi(roundi(damage * leap_ratio), 1)
	z.near_k = leap_near
	z.mixed = leap_mixed
	z.root_damage = roundi(damage * leap_root * (form_boss.y if StrongestFoe.rank(foe) > 0 else 1.0))
	z.storm = GwStorm.of(ctx.fx) if vfx_impact else null
	ctx.add_to_world(z, z.at)


## 적 사이를 건너뛰는 번개 한 줄기.
func _arc(ctx: SkillContext, a: Vector2, b: Vector2) -> void:
	var storm := GwStorm.of(ctx.fx)
	if storm:
		storm.arc(a, b)


func _crackle(dmg: int) -> PackedInt32Array:
	return WaveRake.plan(dmg, maxi(crackle_hits, 1), 2.0, 0.0, 0.0)[0]


func _no_push() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(maxi(crackle_hits, 1))
	return p


func _nearest_unstruck(ctx: SkillContext, from: Vector2, struck: Dictionary) -> Enemy:
	var best: Enemy = null
	var best_d := chain_range
	for en in FoeMark.within(self, ctx.enemies_in_radius(from, chain_range), ctx):
		if struck.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		var d := en.global_position.distance_to(from)
		if d <= best_d:
			best_d = d
			best = en
	return best


## 조준 표시: 끈 방향 steer_reach 자리에 반경 FoeMark.circle() 원 (벼락이 떨어질 곳).
func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, _power: float = 1.0) -> bool:
	ChargeAim.draw_circle_aim(canvas, dir * steer_reach, FoeMark.circle(self) + aim_edge_px, c, d)
	return true
