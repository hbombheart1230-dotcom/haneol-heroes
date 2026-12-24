class_name BossElementFx
extends RefCounted
## 대장 원소 그림 고르기·걸기 (12-20, 12-22 스위치 없앰 = 늘 새로): 대장 벌에 원소(EnemyFxSet.element_set(): 제 것 또는 빌린 무대 원소)가 있으면 그 꼴의 휘두름 그림 대신
## 원소 붓 획(ElementStrokeFx)을 건다. 판정·시간은 그대로 (EnemyAttackFx.strike가 정한 자리·방향을 읽기만).

## 부채꼴 연타가 번갈아 쓸리게 적마다 붙이는 표 (다음 쪽).
const SIDE_META := &"element_side"
static var _marks := {}


## 예고 시작 (EnemyAttackFx.windup): 칼끝 붓 띠를 붙여 둔다 (휘두르는 구간에만 그림).
static func windup(e: Enemy) -> void:
	EnemyBladeTrail.ensure(e)
	if e.attack and e.attack.data and e.attack.data.leap:
		e.set_meta(LEAP_FROM, e.global_position)


## 예고 기운: 새로이고 원소에 모여드는 바람 줄이 있으면 몸 둘레에 긋고 true (부르는 쪽은 벌의 예고 그림을 뺀다).
static func gather(e: Enemy, fx: EnemyFxSet, tier: int, size_k: float) -> bool:
	if fx == null or fx.element_set() == null or fx.element_set().gather == null:
		return false
	if fx.element != null and fx.element.stream != null:
		if e.attack.data.leap:
			BeeStream.start(e, fx.element.stream)
		return true
	var f := Feedback.instance
	if f == null or f.fx == null:
		return false
	var r := fx.element_set().gather_r * size_k
	var at := e.global_position + Vector2.UP * fx.element_set().gather_lift * size_k
	var out := ElementStrokeFx.ring(f.fx, fx.element_set().gather, at, e.attack.aim_dir, r.x, r.y, tier, size_k)
	if fx.element_set().gather_through:
		spread(out, e.attack)
	return not out.is_empty()


## 모여드는 줄을 예고 끝까지 고르게 나눠 하나씩 (와키 12-22: 예고 처음 0.4초에 몰려 나머지가 멈춰 보였다). 마지막 줄이 치기 전에 다 마른다.
## 예고가 끊기면(무력화 등) 아직 안 나온 줄은 나오지 않는다.
static func spread(lines: Array[ElementStrokeFx], a: EnemyAttack) -> void:
	if lines.size() < 2 or a == null:
		return
	var span := maxf(a.windup_left() - lines[0].data.life(), 0.0)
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
		return ElementStrokeFx.band(f.fx, band, ax[0], (ax[1] as Vector2) - (ax[0] as Vector2), (ax[0] as Vector2).distance_to(ax[1]), float(ax[2])) != null
	if s == null or f == null or f.fx == null:
		return false
	if d.kind == EnemyAttackData.Kind.CONE:
		var side := float(d.sweep_side) if d.sweep_side != 0 else next_side(e)
		if fx.element_set().cone_flow:
			return FlowRibbonFx.cone(f.fx, fx.element_set().cone_flow, origin, e.attack.aim_dir, d.radius, d.angle_degrees, side) != null
		return not ElementStrokeFx.cone(f.fx, s, origin, e.attack.aim_dir, d.radius, d.angle_degrees, side, tier,
			size_k).is_empty()
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE:
		return not ElementStrokeFx.ring(f.fx, s, origin, e.attack.aim_dir, d.radius, d.ring_inner, tier,
			size_k).is_empty()
	if d.kind == EnemyAttackData.Kind.PULL:
		return not ElementStrokeFx.twist(f.fx, s, origin, e.attack.aim_dir, d.length, d.width, tier, size_k,
			e.target if is_instance_valid(e.target) else null).is_empty()
	if d.kind == EnemyAttackData.Kind.CHARGE and d.length > 1.0:  # 돌진: 띠 끝에서 몸 쪽으로 거꾸로 놓아 몸 → 끝으로 그어짐 (twist 길은 끝 → 원점)
		var a := e.attack.aim_dir.normalized()
		var tip := origin + a * d.length * s.radius_k
		return not ElementStrokeFx.twist(f.fx, s, tip, -a, d.length, d.width, tier, 1.0).is_empty()  # 굵기는 띠 폭 기준 (몸 배율 안 곱함: 띠 밖으로 안 나가게)
	if d.kind == EnemyAttackData.Kind.SLAM and d.radius > 1.0:  # 반지름 없는 표시 수(물때 등)는 표시가 그린다
		return not ElementStrokeFx.ring(f.fx, s, e.attack.target_point, e.attack.aim_dir, d.radius, 0.0, tier,
			size_k).is_empty()
	return false


const LEAP_FROM := &"leap_from"  # 뛴 자리 (예고 시작)


## 이 기술이 그래픽 터짐(BossElementSet.bursts)을 쓰면 그리고 true — 부르는 쪽은 다른 그림을 그리지 않는다. 쏠리는 쪽 = 던져진 쪽.
static func burst(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet) -> bool:
	if BossHitFx.strike(e, d, fx):
		return true
	var f := Feedback.instance
	if d.marks and d.marks.jaws and TrapSnapFx.hit(e):  # 놓아 둔 쇠덫이 맞물린다
		return true
	if on(fx) and fx.element_set().spike_leaps.has(move_id(d)) and not GameTime.clock.is_valid():
		var land := e.global_position
		var way: Vector2 = land - (e.get_meta(LEAP_FROM, land) as Vector2)
		LeapTrail.play(e.get_parent(), land - way.limit_length(300.0), land)
		return IceSpikes.burst(e.get_parent(), land, d.radius * 0.95, way.normalized()) != null
	if not on(fx) or f == null or f.fx == null or not fx.element_set().bursts.has(move_id(d)):
		return false
	var at := e.attack.target_point if d.kind == EnemyAttackData.Kind.SLAM and not EnemyAttackFx.lands_on_self(d) else e.global_position
	var aim := at - e.global_position
	return FlowBurstFx.play(f.fx, fx.element_set().bursts[move_id(d)], at, aim if aim.length() > 1.0 else Vector2.DOWN, d.radius) != null


## 둥근 자리를 후려친 길 (EnemyFxSet.hits에 ElementStrokeData, 30 오이당 앞발): 판정 원을 옆으로 가로지르는 나란한 세 줄 — 물갈퀴 손가락 셋이 긁고 갔다.
## 손이 온 쪽(track.side_px)에서 반대쪽으로. 자는 원 반지름: 휘두르는 축이 원 가운데에서 몸 쪽으로 물러난 만큼, 바깥 줄의 바깥 끝, 줄마다 몸 쪽으로 물러남.
const SWIPE_BACK := 0.9
const SWIPE_OUT := 1.32
const SWIPE_GAP := 0.37
## 줄마다 벌어진 각 (안쪽 줄은 원 안에 들게 짧다), 굵기 배, 늦음 (초).
const SWIPE_DEGS: Array[float] = [108.0, 92.0, 74.0]
const SWIPE_W: Array[float] = [1.0, 1.0, 0.9]
const SWIPE_LATE: Array[float] = [0.02, 0.0, 0.035]


static func swipe(e: Enemy, d: EnemyAttackData, look: ElementStrokeData, splash: BossHitData = null) -> bool:
	var f := Feedback.instance
	if f == null or f.fx == null:
		return false
	var aim := e.attack.target_point - e.global_position
	aim = aim.normalized() if aim.length() > 1.0 else Vector2.DOWN
	var side := signf(d.track.side_px) if d.track and d.track.side_px != 0.0 else next_side(e)
	for i in SWIPE_DEGS.size():
		var from := e.attack.target_point - aim * d.radius * (SWIPE_BACK + SWIPE_GAP * i)
		for s in ElementStrokeFx.cone(UnderBody.of(e), look, from, aim, d.radius * SWIPE_OUT, SWIPE_DEGS[i], side, 0, SWIPE_W[i]):
			s.delay = SWIPE_LATE[i]
	if splash:  # 손 앞머리가 멈출 때
		var head := swipe_head(e.attack.target_point, aim, d.radius, side)
		var who: WeakRef = weakref(e)
		var r := d.radius * 0.55
		TickDelay.after(f.fx, 0.1, func() -> void:
			var body := who.get_ref() as Enemy
			UnderBody.above(body, BossHitFx.play(splash, head, r, 0.0, body)))
	return true


## 긁는 손의 앞머리가 멈추는 자리 (가운데 줄의 끝 쪽, 순수): 진흙이 여기서 튀어 오른다.
static func swipe_head(at: Vector2, aim: Vector2, r: float, side: float) -> Vector2:
	return at - aim * r * (SWIPE_BACK + SWIPE_GAP) + aim.rotated(side * deg_to_rad(30.0)) * r * (SWIPE_OUT - 0.12)


## 덜어 내기 목록에서 찾는 이름 (move_name, 비었으면 resource_name).
static func move_id(d: EnemyAttackData) -> String:
	return d.move_name if d.move_name != "" else String(d.resource_name)


static var _no_echo := {}


## 잔향을 뺀 사본 (BossElementSet.no_echo): 틀이 세운 겹(밝은 심 → 잔향)에서 늦게 나오는 것만 뺀다. 목록에 없으면 그대로.
static func drop_echo(fx: EnemyFxSet, d: EnemyAttackData, v: SkillVfxData) -> SkillVfxData:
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
		_marks[key] = w
	return w


## 휘두름 칸이 빈 내려찍기에 원소 그림(slam_art)을 넣나: 제 맞닿음 그림이 있는 기술은 아님 — 둘이 겹쳐 판정보다 큰 초승달이
## 옆에 떴다 (모용희 방패 성벽, 12-22 메인).
static func fills_slam(fx: EnemyFxSet, d: EnemyAttackData) -> bool:
	return on(fx) and d != null and d.kind == EnemyAttackData.Kind.SLAM and d.impact_vfx == null


## 대장 제 띠 획 (BossElementSet.own_band): 제 원소를 가진 벌의 돌진·찌르기만 (빌린 무대 원소·돌진 칸이 있는 돌진은 null).
static func own_band(fx: EnemyFxSet, d: EnemyAttackData) -> ElementStrokeData:
	if fx == null or fx.element == null or d == null or d.length <= 1.0:
		return null
	if (d.kind == EnemyAttackData.Kind.THRUST and fx.element.own_band_thrust) or (d.kind == EnemyAttackData.Kind.CHARGE and fx.element.charge == null):
		return fx.element.own_band
	return null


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


## 친 뒤 바닥 자국 (BossElementSet.late, 12-22 효과 볼륨): 바닥 층에 시차를 두고 깔림.
static func late(fx: EnemyFxSet, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2, drawn: SkillVfxData = null) -> void:
	if not on(fx) or d == null or fx.element_set().late == null or clears_donut(fx, d, drawn):
		return
	if d.kind == EnemyAttackData.Kind.PULL:
		if not fx.element_set().pull_marks:
			return
		_late_band(fx.element_set(), d, origin, aim)
		return
	if d.radius <= 0.0 or late_stack(fx.element_set(), d) == null:
		return
	var pos: Variant = late_pos(fx.element_set(), d, origin, target, aim)
	var dec := ArtTrim.layer_or(EnemyAttackFx.floor_layer()) if pos != null else null
	if dec != null:
		var k := fx.element_set().late_k
		if d.kind == EnemyAttackData.Kind.CONE and fx.element_set().late_cone_k > 0.0:
			k = fx.element_set().late_cone_k
		VfxStack.play(late_stack(fx.element_set(), d), dec, pos, aim, d.radius * k)


## 이 기술 뒤에 깔 자국 (부채꼴은 late_cone이 있으면 그것). 손질한 기술(ArtTrim)은 late_cone 말고는 안 깐다 (null).
static func late_stack(s: BossElementSet, d: EnemyAttackData) -> VfxStackData:
	if s.late_cone and d.kind == EnemyAttackData.Kind.CONE:
		return s.late_cone
	return null if ArtTrim.listed(s, d) else s.late


## late 자리 (안 깔면 null): late_moves에 없는 기술·그 밖 모양은 null. 온 둘레(360°) 부채꼴은 몸 자리 (12-22 죽림공 대숲 낫질).
static func late_pos(s: BossElementSet, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2) -> Variant:
	if not s.late_moves.is_empty() and not s.late_moves.has(d.move_name):
		return null
	match int(d.kind):
		EnemyAttackData.Kind.SLAM:
			return target
		EnemyAttackData.Kind.CONE:
			return origin if d.angle_degrees >= 360.0 else origin + aim * d.radius * EnemyAttackFx.FAN_CENTER_K
		EnemyAttackData.Kind.SHOCKWAVE:
			return origin
	return null


## 이 적의 다음 쓸 쪽 (+1, -1, +1 …).
static func next_side(e: Node) -> float:
	var s := float(e.get_meta(SIDE_META)) if e.has_meta(SIDE_META) else -1.0
	s = -s
	e.set_meta(SIDE_META, s)
	return s


## 당기기 띠 late 자리 (12-22 갈고리 볼륨): late_moves에 든 당기기면 띠 길이를 따라 띠 폭 간격의 점들, 아니면 빈 배열.
## 반지름 = 띠 폭 반 (판정 띠 안에만).
static func late_band_points(s: BossElementSet, d: EnemyAttackData, origin: Vector2, aim: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if d.kind != EnemyAttackData.Kind.PULL or d.width <= 0.0 or d.length <= 0.0:
		return out
	if not s.late_moves.is_empty() and not s.late_moves.has(d.move_name):
		return out
	var dir := aim.normalized() if aim != Vector2.ZERO else Vector2.RIGHT
	var n := clampi(int(d.length / d.width), 1, 8)
	for i in n:
		out.append(origin + dir * d.length * (float(i) + 0.5) / float(n))
	return out


static func _late_band(s: BossElementSet, d: EnemyAttackData, origin: Vector2, aim: Vector2) -> void:
	var pts := late_band_points(s, d, origin, aim)
	var dec := EnemyAttackFx.floor_layer() if not pts.is_empty() else null
	if dec == null:
		return
	for p in pts:
		VfxStack.play(s.late, dec, p, aim, d.width * 0.5)


## 정예·중장 공용 기술 그림(MoveVfxTable) 색 띠 (12-22): 무대 원소를 빌리는 벌(제 원소 없음)이고 원소에 move_ramp가 있으면 그것,
## 아니면 군대 색(EnemyFxSet.move_ramp) 그대로.
static func move_ramp(fx: EnemyFxSet) -> VfxRamp:
	if fx == null:
		return null
	var el := _borrowed(fx)
	return el.move_ramp if el and el.move_ramp else fx.move_ramp


## 기술 그림 시간 배율 (빌린 무대 원소의 move_time, 서랍 번호마다, 없으면 1).
static func move_time_k(fx: EnemyFxSet, tag: StringName) -> float:
	var el := _borrowed(fx) if fx else null
	return el.move_time_k(tag) if el else 1.0


static func _borrowed(fx: EnemyFxSet) -> BossElementSet:
	return fx.element_set() if fx.element == null and on(fx) else null


static var _timed := {}


## 무대 원소를 빌리는 정예·중장 기술 그림 시간 (12-22 효과 볼륨): 틀(BossFxFrame)이 세운 본 그림·잔향·바닥 먹의 시간과 시차에
## move_time 배율 (그 공격의 서랍 번호). 크기·판정·예고는 그대로. 1이면 그대로 (한 번 만들어 둠).
static func timed(fx: EnemyFxSet, d: EnemyAttackData, v: SkillVfxData) -> SkillVfxData:
	if v == null or d == null:
		return v
	var k := move_time_k(fx, d.move_tag)
	if k == 1.0:
		return v
	var key := [v, k]
	var out: SkillVfxData = _timed.get(key)
	if out == null:
		out = _scaled(v, k)
		if v.stack:
			out.stack = v.stack.duplicate() as VfxStackData
			var ls: Array[SkillVfxData] = []
			for l in v.stack.layers:
				ls.append(_scaled(l, k) if l else null)
			out.stack.layers = ls
			var dl := PackedFloat32Array()
			for x in v.stack.delays:
				dl.append(x * k)
			out.stack.delays = dl
		_timed[key] = out
	return out


static func _scaled(v: SkillVfxData, k: float) -> SkillVfxData:
	var o := v.duplicate() as SkillVfxData
	for f in ["decal_time", "strip_time", "ground_time"]:
		o.set(f, float(o.get(f)) * k)
	return o
