class_name LightningSkill
extends SkillDef
## 광개토대왕 · 낙뢰(가칭): 충전할수록 많은 벼락이 주변 적에게 떨어진다 (가까운 적부터, 겹치지 않게).

@export var min_bolts: int = 1
@export var max_bolts: int = 6
@export var search_radius: float = 460.0
@export var damage: int = 40
## 벼락 하나의 피해 반경 (맞은 적 주변도 함께).
@export var splash_radius: float = 60.0
## 불똥 그림(vfx_impact) 끝 = 벼락이 닿는 끝: splash_radius + 적 몸 (예전엔 그림 크기 그대로라 판정의 1.4~1.6배).
@export var splash_edge_px: float = 20.0
@export_group("모으며 조준 (끌면)")
## 모으는 동안 끌면 그 방향 steer_reach px 자리를 가운데로 반경 steer_radius 안 적부터 벼락 (끌지 않으면 영웅 주변 자동).
@export var steer_reach: float = 240.0
@export var steer_radius: float = 220.0
## 조준 원에 더하는 적 몸(px): 벼락은 원 + 적 몸 안의 적에게 떨어진다 (SkillContext.enemies_in_radius).
@export var aim_edge_px: float = 20.0
@export_group("큰 변형 · 연쇄")
## 벼락마다 가까운 적에게 이만큼 더 튄다 (피해 chain_ratio배).
@export var chain_count: int = 0
@export var chain_ratio: float = 0.5
@export var chain_range: float = 180.0
@export_group("박자 (WaveRake, 해일검기와 같은 다단 타격)")
## 벼락이 차례로 떨어지는 간격(초), 사슬이 한 칸 건너뛰는 간격(초). 맞은 적은 crackle_hits번 지지직 (간격 crackle_interval),
## 피해는 그대로 나눠 마지막 타가 크게. crackle_hits 1이면 예전처럼 한 번에.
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
@export var last_vfx_gain: int = 0
## 광개토 축 '무게' (메인 12-07): 끝 큰 벼락에 멈칫(초, 멈춤 끈 쪽은 없음)·땅울림 그림(반경 = 큰 벼락 판정)·땅울림 소리.
@export var last_stop: float = 0.0
@export var last_ground_vfx: SkillVfxData
@export var last_ground_sfx: StringName = &""
## 기 모았다 쾅 (사용자 2026-12-08): 모으는 동안 번개 기운·어두워지는 하늘·차오르는 소리, 끝 큰 벼락 직전 멈칫, 쾅에 번쩍임.
## 그림만. 비면 예전. 판정·피해는 그대로 (큰 벼락의 멈춤·흔들림·북·땅 자국은 위 last_* 그대로).
@export var buildup: ChargeBuildupData
@export_group("끝 번개 여운 (사용자 2026-12-07 '광개토도 모으기 스킬이 짧고 범위가 좁아')")
## 다 모은 끝 큰 벼락 뒤 linger_delay초부터 linger_interval초마다 linger_pulses번, 큰 벼락 자리 반경(× linger_radius_k) 안 적에게
## 지지직 한 타 (damage × linger_hit_ratio = 지지직 한 타 몫, 한 타 피해 그대로) + 작은 번개 그림. 0번이면 끔.
@export var linger_pulses: int = 0
@export var linger_delay: float = 0.2
@export var linger_interval: float = 0.2
@export var linger_radius_k: float = 1.0
@export var linger_hit_ratio: float = 0.34


## 모은 만큼 벼락 수 (charge_scaling이 있으면 그 마디대로 계단, 다 모으면 max_bolts).
func bolt_count(charge: float) -> int:
	if charge_scaling:  # 다 모으면 full_count_bonus개 더 (중간 마디는 그대로)
		return roundi(charge_scaling.between(min_bolts, max_bolts, charge)) + (charge_scaling.full_count_bonus if charge_scaling.is_full(charge) else 0)
	return roundi(lerpf(min_bolts, max_bolts, clampf(charge, 0.0, 1.0)))


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var center := ctx.player.global_position
	ChargeRelease.play(ctx, self, charge, center, ctx.player.facing)  # 모은 만큼 흔들림, 다 모았으면 번쩍임
	var r := search_radius
	var cap := SkillGrowthData.get_default().free_radius_cap
	var capped := CardFree.range_capped() and cap > 0.0
	if capped:  # 화면 안 적만 (끝 상한)
		r = minf(r, cap - aim_edge_px)
	if charge_aim and ctx.aim_steered:  # 끌어서 잡은 자리가 가운데
		center += aim(ctx) * steer_reach
		r = steer_radius
		if capped:
			r = minf(r, maxf(cap - aim_edge_px - steer_reach, 40.0))
	# 죽어서 지워지기 전인 적은 빼고 고른다 (벼락이 헛되이 쓰이지 않게, Codex f7fa7cd).
	var targets: Array[Enemy] = []
	for en in ctx.enemies_in_radius(center, r):
		if en.health.is_alive():
			targets.append(en)
	targets.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(center) < y.global_position.distance_squared_to(center))
	var hits := 0
	var struck := {}
	var beat_hits: Array = []  # 짜인 연출: 벼락 맞는 적·시각 (몸 위 호)
	var rake := WaveRake.standalone(ctx, center, crackle_interval)
	rake.sfx = &"mat_lightning"
	var t := 0.0
	var spots := bolt_spots(targets, bolt_count(charge), center, r) if spread_bolts else []
	var count := spots.size() if spread_bolts else mini(bolt_count(charge), targets.size())
	var full := charge_scaling.is_full(charge) if charge_scaling else charge >= 0.999
	var has_big := full and last_radius_mult > 1.0 and count > 0 and (not spread_bolts or not targets.is_empty())
	var big_at := bolt_beat * (count - 1) + last_gap
	ChargeBuildupFx.release(ctx.player, big_at if has_big else 0.0)  # 하늘을 쾅까지 붙잡는다
	if has_big and buildup and buildup.pre_still > 0.0 and ctx.hit_stop_enabled:
		rake.schedule_fx(maxf(big_at - 0.005, 0.0), func() -> void:  # 쾅 바로 직전 멈칫 (멈춤이 풀리면 곧바로 쾅)
			if is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
				GameTime.stop(ctx.player.get_tree(), buildup.pre_still, 0.05, 0.0, true, 0.0, &"gw_lightning_pre"))
	for i in count:
		var big := has_big and i == count - 1
		if spread_bolts and spots[i] is Vector2:  # 바닥 벼락: 그 자리 번짐 반경 안 적만 (사슬 없음)
			hits += _bolt(ctx, rake, spots[i], damage, t, false)
			t += bolt_beat
			continue
		var tg: Enemy = spots[i] if spread_bolts else targets[i]
		hits += _bolt(ctx, rake, tg.global_position, damage, t + (last_gap if big else 0.0), big)
		beat_hits.append({"pos": tg.global_position, "t": t + (last_gap if big else 0.0)})
		if big:
			_linger(ctx, tg.global_position, t + last_gap)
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
				func() -> void: ctx.bolt(a, b, 6.0, 0.2, fx_color))  # 사슬이 건너뛰는 박자
			hits += 1
			from = b
		t += bolt_beat
	if hits > 0:
		ctx.shake(0.3)
	play_beats(center, ctx.player.facing, r, func(p: float) -> Vector2: return center + Vector2.from_angle(TAU * p - PI * 0.5) * r * 0.5,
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
## struck: 비지 않은 사전을 주면 이미 든 적은 건너뛰고 맞은 적을 넣는다 (벼락 길: 한 적은 한 줄기만, 독립 검토 12-16).
func _bolt(ctx: SkillContext, rake: WaveRake, at: Vector2, dmg: int, delay: float, big: bool = false, struck = null) -> int:
	var n := 0
	var sr := splash_radius * (last_radius_mult if big else 1.0)
	var brush := _brush(ctx)
	if brush:  # 사임당식 (12-21): 하늘 줄기는 맞기 앞서 위에서 그어져 맞는 순간 땅에 닿는다 (그림·판정은 20.18 그대로)
		var ld := GwBolt.lead(delay)
		rake.schedule_fx(ld.x, func() -> void: GwBolt.line(ctx, vfx_impact, at, ld.y))
	var draw := func() -> void:
		if vfx_impact == null and ctx.fx:
			ctx.fx.add_slash(at + Vector2(0, -420), at, 10.0, 0.22, fx_color)  # 하늘에서 내리꽂힘
		var keep := vfx_impact
		if brush:  # 벼락마다 가벼운 먹 자국, 끝 큰 벼락만 땅 그림 한 장이 바깥으로 번짐 (줄기는 앞서 그었다)
			vfx_impact = GwBolt.ground_art(keep) if big else GwBolt.mark_art(keep)
			GwBolt.mark(at, sr + splash_edge_px)
		ctx.impact(at, Vector2.ZERO, sr, sr + splash_edge_px)  # 번개 줄기 + 불똥 (판정 끝에 맞춤)
		if big and vfx_impact and last_vfx_gain > 0:  # 끝 큰 벼락: 한 겹 더 크게
			Feedback.vfx_burst(vfx_impact, at, Vector2.ZERO, vfx_level + last_vfx_gain, sr + splash_edge_px)
		vfx_impact = keep
		if big:  # 끝 큰 벼락: 흔들림·소리
			ctx.shake(last_shake)
			if last_sfx != &"" and Feedback.instance:
				Feedback.instance.play(last_sfx, 0.0)
			_weight(ctx, at, sr)
			ChargeBuildupFx.boom(ctx.player)  # 쾅 번쩍 + 하늘이 밝아진다
		if ctx.fx and range_rings:
			ctx.fx.add_ring(at, sr, 0.3, Color(1, 1, 1))
	for en in ctx.enemies_in_radius(at, sr):
		if struck is Dictionary:
			if struck.has(en.get_instance_id()):
				continue
			struck[en.get_instance_id()] = true
		rake.schedule(en, delay, _crackle(dmg), _no_push(), Vector2.DOWN, Callable())
		n += 1
	rake.schedule_fx(delay, draw)  # 그림·쾅은 적과 따로 (먼저 맞은 벼락에 그 적이 지워져도 큰 벼락 쾅이 사라지지 않게, 검토 12-08)
	return n


## 벼락 갈래 간판 (벽력돌파 · 벼락 길, ThunderTrailSkill.path_strike): 길 a→b를 n칸으로 나눈 가운데마다 벼락 하나씩 beat초 간격.
## 낙뢰 피해·번짐·그림 그대로 (큰 벼락·사슬 없음). 한 적은 한 줄기만 맞는다 (줄기 번짐이 겹쳐 4~5번 쌓이지 않게). 반환: 맞을 적 수.
func bolts_along(ctx: SkillContext, a: Vector2, b: Vector2, n: int, beat: float) -> int:
	if n <= 0 or ctx == null or ctx.player == null:
		return 0
	var rake := WaveRake.standalone(ctx, a.lerp(b, 0.5), crackle_interval)
	rake.sfx = &"mat_lightning"
	var hits := 0
	var struck := {}
	for i in n:
		hits += _bolt(ctx, rake, a.lerp(b, (i + 0.5) / n), damage, beat * i, false, struck)
	return hits


## 끝 큰 벼락의 무게: 멈칫 + 땅울림 그림·소리 (데이터가 비면 없음).
func _weight(ctx: SkillContext, at: Vector2, sr: float) -> void:
	if last_stop > 0.0 and ctx.hit_stop_enabled and is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
		GameTime.stop(ctx.player.get_tree(), last_stop, 0.05, 0.0, true, 0.0, &"gw_lightning_last")
	if last_ground_vfx:
		Feedback.vfx_burst(last_ground_vfx, at, Vector2.ZERO, vfx_level, sr + splash_edge_px)
	if last_ground_sfx != &"" and Feedback.instance:
		Feedback.instance.play(last_ground_sfx, 0.0, 0.8)


## 끝 번개 여운: big_at초 뒤 큰 벼락 자리에서 linger_pulses번 지지직 (물리 틱 TickDelay — 시뮬도 같은 틱). 반환: 건 여운 수 (시험).
func _linger(ctx: SkillContext, at: Vector2, big_at: float) -> int:
	if linger_pulses <= 0 or not is_instance_valid(ctx.player):
		return 0
	var r := splash_radius * last_radius_mult * linger_radius_k
	var dmg := maxi(roundi(damage * linger_hit_ratio), 1)
	var brush := _brush(ctx)
	for k in linger_pulses:
		var when := big_at + linger_delay + linger_interval * k
		if brush:  # 사임당식: 작은 번개 줄기도 앞서 그어져 치는 순간 닿는다
			var ld := GwBolt.lead(when)
			TickDelay.after(ctx.player, ld.x, func() -> void:
				if _linger_alive(ctx, at):
					GwBolt.line(ctx, vfx_impact, at, ld.y))
		TickDelay.after(ctx.player, when, func() -> void:
			if not _linger_alive(ctx, at):
				return
			var keep := vfx_impact
			if brush:  # 여운도 가벼운 먹 자국만
				vfx_impact = GwBolt.mark_art(keep)
				GwBolt.mark(at, r * 0.8 + splash_edge_px)
			ctx.impact(at, Vector2.ZERO, r * 0.8, r * 0.8 + splash_edge_px)  # 작은 번개 (붓 그림 vfx_impact)
			vfx_impact = keep
			for en in ctx.enemies_in_radius(at, r):
				if en.health.is_alive():
					ctx.hit(en, dmg, false))
	return linger_pulses


## 여운이 칠 수 있는가: 영웅이 살아 있고 구역 넘기 뒤 옛 자리가 아니다 (해룡참 겹물결과 같은 지킴).
func _linger_alive(ctx: SkillContext, at: Vector2) -> bool:
	if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead():
		return false
	return ctx.player.global_position.distance_to(at) <= search_radius * 3.0


## 낙뢰 사임당식을 쓰는가: 낙뢰 제 판(벼락 길 bolts_along처럼 다른 기술 ctx면 예전 그대로)이고 칠함 값이 있을 때.
func _brush(ctx: SkillContext) -> bool:
	return ctx != null and ctx.skill == self and vfx_impact != null and GwBolt.on()


func _crackle(dmg: int) -> PackedInt32Array:
	return WaveRake.plan(dmg, maxi(crackle_hits, 1), 2.0, 0.0, 0.0)[0]


func _no_push() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(maxi(crackle_hits, 1))
	return p


func _nearest_unstruck(ctx: SkillContext, from: Vector2, struck: Dictionary) -> Enemy:
	var best: Enemy = null
	var best_d := chain_range
	for en in ctx.enemies_in_radius(from, chain_range):
		if struck.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		var d := en.global_position.distance_to(from)
		if d <= best_d:
			best_d = d
			best = en
	return best


## 조준 표시: 끈 방향 steer_reach 자리에 반경 steer_radius 원 (벼락이 떨어질 곳).
func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, _power: float = 1.0) -> bool:
	ChargeAim.draw_circle_aim(canvas, dir * steer_reach, steer_radius + aim_edge_px, c, d)
	return true
