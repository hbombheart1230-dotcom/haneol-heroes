class_name BossElementFx
extends RefCounted
## 대장 원소 그림 고르기·걸기 (12-20, 12-22 스위치 없앰 = 늘 새로): 대장 벌에 원소(EnemyFxSet.element_set(): 제 것 또는 빌린 무대 원소)가 있으면 그 꼴의 휘두름 그림 대신
## 원소 붓 획(ElementStrokeFx)을 건다. 판정·시간은 그대로 (EnemyAttackFx.strike가 정한 자리·방향을 읽기만).

## 부채꼴 연타가 번갈아 쓸리게 적마다 붙이는 표 (다음 쪽).
const SIDE_META := &"element_side"
const SHRUG := "greed_shrug"  ## 욕심 떨치기 (보스 틀이 넣는 기술 이름)
static var _marks := {}


## 예고 시작 (EnemyAttackFx.windup): 칼끝 붓 띠를 붙여 둔다 (휘두르는 구간에만 그림).
static func windup(e: Enemy) -> void:
	EnemyBladeTrail.ensure(e)
	BossHitFx.brace(e)
	PowderJarFx.start(e)
	BambooReapFx.stand(e)
	HardFx.windup(e)
	LassoSnareFx.stand(e); TongueLashFx.stand(e)
	lead_brush(e)
	EliteBrush.windup(e)
	LaneBrush.windup(e)
	FirePool.windup(e)
	if e.attack and e.attack.data and e.attack.data.leap:
		e.set_meta(LEAP_FROM, e.global_position)


## 예고 기운: 새로이고 원소에 모여드는 바람 줄이 있으면 몸 둘레에 긋고 true (부르는 쪽은 벌의 예고 그림을 뺀다).
static func gather(e: Enemy, fx: EnemyFxSet, tier: int, size_k: float) -> bool:
	if fx == null or fx.element_set() == null or fx.element_set().gather == null:
		return false
	if BambooReapFx.standing(e) or (fx.element != null and fx.element.quiet_windup):
		return true
	if fx.element != null and fx.element.stream != null:
		if e.attack.data.leap:
			BeeStream.start(e, fx.element.stream)
		return true
	var f := Feedback.instance
	if f == null or f.fx == null:
		return false
	var r := fx.element_set().gather_r * size_k
	var at := e.global_position + Vector2.UP * fx.element_set().gather_lift * size_k
	var out := ElementStrokeFx.ring(f.fx, fx.element_set().gather, at, e.attack.aim_dir, r.x, r.y, tier, size_k, false)
	if fx.element_set().gather_through:
		spread(out, e.attack, StrikeLead.LEAD if e.attack.data.radius >= SlamBeat.MIN_R and not StrikeLeadData.skips(e, e.attack.data) else 0.0)  # 큰 한 방: 마지막 숨 동안은 기운도 멎는다
	return not out.is_empty()


## 모여드는 줄을 예고 끝까지 고르게 나눠 하나씩 (와키 12-22: 예고 처음 0.4초에 몰려 나머지가 멈춰 보였다). 마지막 줄이 치기 전에 다 마른다.
## 예고가 끊기면(무력화 등) 아직 안 나온 줄은 나오지 않는다.
static func spread(lines: Array[ElementStrokeFx], a: EnemyAttack, rest: float = 0.0) -> void:
	if lines.size() < 2 or a == null:
		return
	var span := maxf(a.windup_left() - lines[0].data.life() - rest, 0.0)
	for i in lines.size():
		lines[i].delay = span * i / (lines.size() - 1)
		lines[i].wait_for = weakref(a)


## 원소 획을 걸었으면 true (부르는 쪽은 그 꼴의 휘두름 그림을 그리지 않는다).
static func strike(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet, origin: Vector2, tier: int, size_k: float) -> bool:
	if fx == null or fx.element_set() == null or d == null or fx.element_set().no_stroke.has(move_id(d)) or ArtTrim.strokeless(fx.element_set(), d):
		return false
	var s := fx.element_set().strike_for(int(d.kind))
	var f := Feedback.instance
	var band := own_band(fx, d)
	if band != null and f != null and f.fx != null:
		var ax := d.long_axis(origin, e.attack.aim_dir)
		return ElementStrokeFx.band(f.fx, band, ax[0], (ax[1] as Vector2) - (ax[0] as Vector2), (ax[0] as Vector2).distance_to(ax[1]), float(ax[2]), tier) != null
	if f != null and f.fx != null and (fx.element_set().shrug != null or fx.element_set().shrug_swarm != null) and move_id(d) == SHRUG:
		if fx.element_set().shrug_swarm != null and not GameTime.clock.is_valid():
			OutburstFx.play(f.fx, fx.element_set().shrug_swarm, origin, d.radius)
		if fx.element_set().shrug == null:  # 오이당: 획 없이 떼만
			return true
		return not ElementStrokeFx.ring(f.fx, fx.element_set().shrug, origin, e.attack.aim_dir, d.radius, 0.0, tier, size_k).is_empty()
	if s == null or f == null or f.fx == null:
		return false
	if d.kind == EnemyAttackData.Kind.CONE:
		var side := float(d.sweep_side) if d.sweep_side != 0 else next_side(e)
		if fx.element_set().cone_flow:
			return FlowRibbonFx.cone(f.fx, fx.element_set().cone_flow, origin, e.attack.aim_dir, d.radius, d.angle_degrees, side, tier) != null
		return not ElementStrokeFx.cone(f.fx, s, origin, e.attack.aim_dir, d.radius, d.angle_degrees, side, tier,
			size_k).is_empty()
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE:
		if not fx.element_set().ring_moves.is_empty() and not fx.element_set().ring_moves.has(move_id(d)):
			return false
		return not ElementStrokeFx.ring(f.fx, s, origin, e.attack.aim_dir, d.radius, d.ring_inner, tier,
			size_k).is_empty()
	if d.kind == EnemyAttackData.Kind.PULL:
		return not ElementStrokePaths.twist(f.fx, s, origin, e.attack.aim_dir, d.length, d.width, tier, size_k,
			e.target if is_instance_valid(e.target) else null).is_empty()
	if d.kind == EnemyAttackData.Kind.CHARGE and d.length > 1.0:  # 돌진: 띠 끝에서 몸 쪽으로 거꾸로 놓아 몸 → 끝으로 그어짐 (twist 길은 끝 → 원점)
		var a := e.attack.aim_dir.normalized()
		var tip := origin + a * d.length * s.radius_k
		return not ElementStrokePaths.twist(f.fx, s, tip, -a, d.length, d.width, tier, 1.0).is_empty()  # 굵기는 띠 폭 기준 (몸 배율 안 곱함: 띠 밖으로 안 나가게)
	if d.kind == EnemyAttackData.Kind.SLAM and d.radius > 1.0:  # 반지름 없는 표시 수(물때 등)는 표시가 그린다
		return not ElementStrokeFx.ring(f.fx, s, e.attack.target_point, e.attack.aim_dir, d.radius, 0.0, tier,
			size_k).is_empty()
	return false


## 착지 송곳의 반지름: 작은 착지(덫 뒤 도약 98)도 큰 몸에 가리지 않게 판정의 1.3배까지만 키운다. 큰 착지는 그대로.
const SPIKE_MIN := 124.0


static func spike_radius(hit: float) -> float:
	return maxf(hit * 0.95, minf(SPIKE_MIN, hit * 1.3))


## 착지 송곳 [자리, 반지름, 쏠림]: 내려선 자리. 필살의 마지막 도약은 굳은 범위의 가운데 = 정말 맞는 자리 (대장 몸 뒤에 몰려 맞는 순간이 약했다,
## 메인 12-25) — 살 곳을 덮지 않게 살 곳까지의 거리 안에서만, 곧게 솟는다.
static func spikes(e: Enemy, land: Vector2, hit_r: float, way: Vector2) -> Array:
	var s := PilsalRange.struck(e)
	return [land, spike_radius(hit_r), way] if s.is_empty() else [s[0], minf(spike_radius(hit_r), float(s[1]) * 0.8), Vector2.ZERO]


const LEAP_FROM := &"leap_from"  # 뛴 자리 (예고 시작)


## 이 기술이 그래픽 터짐(BossElementSet.bursts)을 쓰면 그리고 true — 부르는 쪽은 다른 그림을 그리지 않는다. 쏠리는 쪽 = 던져진 쪽.
static func burst(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet) -> bool:
	if on(fx) and fx.element_set().jars.has(move_id(d)) and PowderJarFx.hit(e, e.attack.target_point, d.radius):  # 던진 항아리가 깨진다
		return true
	if LassoSnareFx.strike(e, d) or TongueLashFx.strike(e, d) or RoadFx.strike(e, d, fx) or ChargeFx.holds(e, d, fx) or BossHitFx.strike(e, d, fx):
		return true
	var f := Feedback.instance
	if d.marks and d.marks.jaws and TrapSnapFx.hit(e):  # 놓아 둔 쇠덫이 맞물린다
		return true
	if on(fx) and fx.element_set().spike_leaps.has(move_id(d)) and not GameTime.clock.is_valid():
		var land := e.global_position if d.leap else e.attack.target_point
		var way: Vector2 = land - (e.get_meta(LEAP_FROM, land) as Vector2) if d.leap else Vector2.ZERO
		var s: Array = spikes(e, land, d.radius, way.normalized())
		var struck := PilsalRange.struck(e)
		if struck.is_empty():  # 필살에는 길이 없다: 살 곳 쪽으로 뻗고, 큰 판에 붙어 자루처럼 보였다 (메인 12-25)
			LeapTrail.play(e.get_parent(), land - way.limit_length(300.0), land)
		var ice: RoadFx = RoadFx.burst(LeapTrail.LAND if d.leap else LeapTrail.SLAM, land, d.radius) if struck.is_empty() \
			else RoadFx.burst(LeapTrail.FINALE, struck[0], struck[1])  # 필살의 끝: 맞는 자리가 통째로 얼었다가 한 박자 뒤 깨진다. 살 곳 앞까지만
		var w := FxWeightData.data()
		var tier := FxWeightData.tier_of(e, d)
		var up: IceSpikes = IceSpikes.burst(e.get_parent(), s[0], s[1] * w.art_k(tier), s[2])
		if up and not d.leap:
			up.roughen()
		if w.again(tier) > 0:  # 4단계: 송곳 한 겹 더 (바깥)
			var more: IceSpikes = IceSpikes.burst(e.get_parent(), s[0], s[1] * w.again_radius * w.again_radius, s[2])
			if more and not d.leap:
				more.roughen()
		if up and ice and ice.get_parent() == up.get_parent():
			up.get_parent().move_child(up, ice.get_index())  # 기둥은 언 땅 바로 위
		return up != null
	if not on(fx) or f == null or f.fx == null or not fx.element_set().bursts.has(move_id(d)):
		return false
	var at := e.attack.target_point if d.kind == EnemyAttackData.Kind.SLAM and not EnemyAttackFx.lands_on_self(d) else e.global_position
	var aim := at - e.global_position
	return FlowBurstFx.play(f.fx, fx.element_set().bursts[move_id(d)], at, aim if aim.length() > 1.0 else Vector2.DOWN, d.radius) != null


## 덜어 내기 목록에서 찾는 이름 (move_name, 비었으면 resource_name).
static func move_id(d: EnemyAttackData) -> String:
	return d.move_name if d.move_name != "" else String(d.resource_name)


static var _no_echo := {}


## 잔향을 뺀 사본 (BossElementSet.no_echo): 틀이 세운 겹(밝은 심 → 잔향)에서 늦게 나오는 것만 뺀다. 목록에 없으면 그대로.
## 어려움·지옥의 '한 번 더'(FxWeightData.art)도 늦게 나와 같이 빠진다: 대신 그 한 장이 finish_hold초 더 머문다 (37).
static func drop_echo(fx: EnemyFxSet, d: EnemyAttackData, v: SkillVfxData, tier: int = 0) -> SkillVfxData:
	if v == null or v.stack == null or d == null or not on(fx) or not fx.element_set().no_echo.has(move_id(d)):
		return v
	var out: SkillVfxData = _no_echo.get(v)
	if out == null:
		out = v.duplicate() as SkillVfxData
		out.stack = v.stack.duplicate() as VfxStackData
		var ls: Array[SkillVfxData] = []
		for i in v.stack.layers.size():
			if i >= v.stack.delays.size() or v.stack.delays[i] <= 0.0:
				ls.append(v.stack.layers[i])
		out.stack.layers = ls
		out.stack.delays = PackedFloat32Array()
		out.stack.delays.resize(ls.size())
		out.stack.sizes = v.stack.sizes.slice(0, ls.size())
		if FxWeightData.data().again(tier) > 0:
			out.decal_time = v.decal_time + FxWeightData.data().finish_hold
		_no_echo[v] = out
	return out


## 원소 획이 그 꼴의 휘두름 그림을 갈아 끼우나 (부채꼴·둘레). 당기기·내려찍기는 갈고리·깃발 그림 위에 바람만 더한다.
static func replaces_art(d: EnemyAttackData) -> bool:
	return d != null and (d.kind == EnemyAttackData.Kind.CONE or d.kind == EnemyAttackData.Kind.SHOCKWAVE)


## 원소가 지금 그림을 갈아 끼우면 그 그림 (12-20 구루시마 물결 → 바람, BossElementSet.art_swap). 예고는 그대로.
## 그림 그대로(keep_art)면 예고 그림도 결만 받는다 (12-21).
static func swap(fx: EnemyFxSet, slot: EnemyFxSet.Slot, v: SkillVfxData) -> SkillVfxData:
	return fx.element_set().swap_art(v) if on(fx) and (slot != EnemyFxSet.Slot.WINDUP or fx.element_set().keep_art) else v


## 원소 획이 지금 그림 위에 더해지나 (그림은 그대로, 12-21). false면 예고 기운·부채꼴·둘레 획이 그 그림을 뺀다.
static func keeps_art(fx: EnemyFxSet) -> bool:
	return fx != null and fx.element_set() != null and fx.element_set().keep_art


## 표시 터짐·단계 넘김 그림.
static func swap_any(fx: EnemyFxSet, v: SkillVfxData) -> SkillVfxData:
	return fx.element_set().swap_art(v) if on(fx) else v


## 광폭 전 차분한 판인가 (12-22): 켜진 벌의 대장이 아직 광폭이 아니고, 이 공격이 필살도 아님.
static func calm(e: Enemy, fx: EnemyFxSet, d: EnemyAttackData) -> bool:
	return on(fx) and fx.element_set().calm_before_frenzy and e.data != null and e.data.is_boss \
		and not BossFrenzy.on(e) and not EnemyAttackFx.is_pilsal(e, d)


static func on(fx: EnemyFxSet) -> bool:
	return fx != null and fx.element_set() != null


## 원소 획과 같이 그릴 덩어리 그림 (지금 그림의 바람판, 없으면 null). 내려찍기는 지금 그림이 빌 때만 쓰인다 (slam_art).
static func art(fx: EnemyFxSet, d: EnemyAttackData) -> SkillVfxData:
	if fx == null or fx.element_set() == null or d == null:
		return null
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE:
		return fx.element_set().ring_art
	if d.kind == EnemyAttackData.Kind.SLAM:
		return fx.element_set().slam_art
	return fx.element_set().cone_art if d.kind == EnemyAttackData.Kind.CONE else null


## 예고 자리 바닥 자국 (BossFxFrame.mark_vfx): 새로이고 원소에 자국 그림이 있으면 그 그림으로 바꾼 판.
static func mark(fx: EnemyFxSet, fr: BossFxFrame) -> SkillVfxData:
	var m := fr.mark_vfx(fx) if fr else null
	if m == null or fx.element_set() == null or fx.element_set().mark_art == null:
		return m
	var key := [fx, fx.element_set()]  # 무대 원소를 빌리는 벌은 장마다 원소가 다르다
	var w: SkillVfxData = _marks.get(key)
	if w == null:
		w = m.duplicate()
		w.ground_art = fx.element_set().mark_art
		w.ground_art_tint = fx.element_set().mark_tint
		_marks[key] = w
	return w


## 휘두름 칸이 빈 내려찍기에 원소 그림(slam_art)을 넣나: 제 맞닿음 그림이 있는 기술은 아님 — 둘이 겹쳐 판정보다 큰 초승달이
## 옆에 떴다 (모용희 방패 성벽, 12-22 메인).
static func fills_slam(fx: EnemyFxSet, d: EnemyAttackData) -> bool:
	return on(fx) and d != null and d.kind == EnemyAttackData.Kind.SLAM and d.impact_vfx == null


## 대장 제 띠 획 (BossElementSet.own_band): 제 원소를 가진 벌의 돌진·찌르기만 (빌린 무대 원소는 null, 돌진은 charge_band가 먼저).
static func own_band(fx: EnemyFxSet, d: EnemyAttackData) -> ElementStrokeData:
	if fx == null or fx.element == null or d == null or d.length <= 1.0:
		return null
	if d.kind == EnemyAttackData.Kind.CHARGE:
		return fx.element.charge_band if fx.element.charge_band or fx.element.charge else fx.element.own_band
	return fx.element.own_band if d.kind == EnemyAttackData.Kind.THRUST and fx.element.own_band_thrust else null


## 대장 제 비스듬한 띠의 붓 획 (BossElementSet.band_brush, 33). 빌린 무대 원소는 null.
static func band_brush(fx: EnemyFxSet, d: EnemyAttackData) -> ElementStrokeData:
	return fx.element.band_brush if fx and fx.element and d and d.kind == EnemyAttackData.Kind.THRUST and d.band_tilt_deg != 0.0 else null


## 치는 순간 (EnemyAttackFx.strike): 비스듬한 띠에 제 붓 획이 있으면 그것만 긋고 true.
static func brush_band(e: Enemy, d: EnemyAttackData) -> bool:
	var b := band_brush(e.data.attack_fx if e.data else null, d)
	var f := Feedback.instance
	if b == null or e.attack == null or f == null or f.fx == null:
		return false
	var out: Array = e.get_meta(LEAD, [])
	if out.is_empty() or e.get_meta(LEAD_AIM, []) != [e.attack.aim_origin, e.attack.aim_dir] or not out.all(func(x: Variant) -> bool: return is_instance_valid(x)):
		drop_lead(e)
		out = sweep(f.fx, b, d.strips(_from(e), e.attack.aim_dir), e.attack.aim_dir, FxWeightData.tier_of(e, d))
	if e.has_meta(LEAD):
		e.remove_meta(LEAD)
	if b.before_hit:
		for fx: ElementStrokeFx in out:
			fx.clock = Callable()
			fx._t = b.draw_on + (out.back() as ElementStrokeFx).delay
	return not out.is_empty()


static func _from(e: Enemy) -> Vector2:
	return e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position


const LEAD := &"lead_brush"
const LEAD_AIM := &"lead_brush_aim"


## 예고 시작: 치기 직전에 그어질 붓 획을 미리 건다 (ElementStrokeData.before_hit). 나이 = 칠 때까지 남은 시간에서 거꾸로 — 늦춤·줄어든 예고도 따라간다.
## 예고가 끊기면 사라지고, 그 사이 겨눔이 바뀌었으면 새 자리에 다시 건다.
static func lead_brush(e: Enemy) -> void:
	drop_lead(e)
	var d := e.attack.data if e.attack else null
	var b := band_brush(e.data.attack_fx if e.data else null, d)
	var f := Feedback.instance
	if b == null or not b.before_hit or f == null or f.fx == null:
		return
	var aim := [e.attack.aim_origin, e.attack.aim_dir]
	var out := sweep(f.fx, b, d.strips(_from(e), aim[1]), aim[1], FxWeightData.tier_of(e, d))
	var full: float = b.draw_on + (0.0 if out.is_empty() else out[out.size() - 1].delay)
	var who: WeakRef = weakref(e)
	for fx in out:
		fx.clock = func() -> float: return lead_age(who.get_ref() as Enemy, d, aim, full)
		fx._t = lead_age(e, d, aim, full)
	e.set_meta(LEAD, out)
	e.set_meta(LEAD_AIM, aim)


## 미리 건 획의 나이 (0 아래 = 아직 안 보임, full = 마지막 획까지 다 그어짐). 예고가 끊겼거나 겨눔이 바뀌었으면 NAN.
static func lead_age(e: Enemy, d: EnemyAttackData, aim: Array, full: float) -> float:
	if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.data != d:
		return NAN
	var age := full - e.attack.strike_left()
	if age > 0.0 and aim != [e.attack.aim_origin, e.attack.aim_dir]:
		if e.get_meta(LEAD_AIM, []) == aim:
			lead_brush(e)
		return NAN
	return minf(age, full)


static func drop_lead(e: Enemy) -> void:
	for x: Variant in e.get_meta(LEAD, []):
		if is_instance_valid(x):
			(x as Node).queue_free()
	if e.has_meta(LEAD):
		e.remove_meta(LEAD)


## 맞는 줄(EnemyAttackData.strips)을 따라 붓 획을 칼이 가는 쪽으로 (ElementStrokeData.lanes). 획마다 시트 속 획을 차례로 하나씩, echo_delay초씩 늦게. aim = 겨눈 쪽.
static func sweep(parent: Node, d: ElementStrokeData, strips: Array, aim: Vector2, tier: int = 0) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	var w := FxWeightData.data()
	var base := maxi(strips.size(), d.lanes.size())
	for i in base + w.again(tier):  # 4단계: 첫 줄 옆에 가는 획 한 줄 더
		var row: Array = strips[0 if i >= base else mini(i, strips.size() - 1)]
		var lane := d.lanes[0 if i >= base else i % d.lanes.size()]
		var way: Vector2 = (row[1] as Vector2) - (row[0] as Vector2)
		var right := way.normalized().rotated(PI * 0.5)
		var ahead := 1.0 if right.dot(aim) >= 0.0 else -1.0
		var px := float(row[2]) * lane.y
		var from: Vector2 = (row[0] as Vector2) - way * d.overrun.x + right * ahead * float(row[2]) * (lane.x + (w.SIDE_AGAIN if i >= base else 0.0))
		if i >= base:
			px *= w.THICK_AGAIN
		var fx := ElementStrokeFx.band(parent, d, from, way, way.length() * (1.0 + d.overrun.x + d.overrun.y), px, tier, false)
		if fx == null:
			return out
		fx.delay = d.echo_delay * mini(i, base - 1)
		fx.bow_px = px * lane.z * ahead
		if not d.sheet_lines.is_empty():
			var k := i % d.sheet_lines.size()
			ElementStrokePaths.read_sheet(fx, d.sheet_lines[k], d.sheet_half[k] * (ahead if not d.licks_up else (1.0 if right.y <= 0.0 else -1.0)))
		out.append(fx)
	return out


## 예고 자리 자국을 안 까나: 부채꼴은 mark_cone을 끈 벌, 띠는 제 띠 획이 있는 벌 (자국 원이 띠 밖으로 넘쳤음).
static func no_mark(fx: EnemyFxSet, d: EnemyAttackData) -> bool:
	if ArtTrim.trims(fx, d):  # 손질한 기술은 친 뒤 아무것도 안 남긴다 (12-23)
		return true
	return (on(fx) and d != null and d.kind == EnemyAttackData.Kind.CONE and not fx.element_set().mark_cone) or own_band(fx, d) != null \
		or (on(fx) and d != null and d.kind == EnemyAttackData.Kind.PULL and not fx.element_set().pull_marks)


static var _donuts := {}


## 도넛 판정에 맞춘 사본 (SkillVfxData.donut_out, 12-22 메인): 화면 상한에 깎이면 고리가 통째로 안전한 안쪽에 그려졌다
## (나팔·방울·징 160~320이 127~217). k = 맞는 순간 세기 (EnemyAttackFx.play가 반지름에 곱하는 값).
static func donut_fit(v: SkillVfxData, d: EnemyAttackData, k: float) -> SkillVfxData:
	if v == null or d == null or v.donut_out <= 0.0 or d.ring_inner <= 0.0 or d.kind != EnemyAttackData.Kind.SHOCKWAVE:
		return v
	var key := [v, k]
	var out: SkillVfxData = _donuts.get(key)
	if out == null:
		out = v.duplicate() as SkillVfxData
		out.fit_to_hit = true
		out.fit_exact = true
		out.fit_uncapped = true
		out.art_fill = v.donut_out * maxf(k, 1.0)
		_donuts[key] = out
	return out


## 도넛 기술의 안전한 가운데를 비우나 (BossElementSet.donut_clear): 예고 자리 자국·친 뒤 자국을 안 깐다.
static func clears_donut(fx: EnemyFxSet, d: EnemyAttackData, drawn: SkillVfxData = null) -> bool:
	if d == null or d.ring_inner <= 0.0:
		return false
	return (drawn != null and drawn.donut_out > 0.0) or (on(fx) and fx.element_set().donut_clear)


## 이 적의 다음 쓸 쪽 (+1, -1, +1 …).
static func next_side(e: Node) -> float:
	var s := float(e.get_meta(SIDE_META)) if e.has_meta(SIDE_META) else -1.0
	s = -s
	e.set_meta(SIDE_META, s)
	return s
