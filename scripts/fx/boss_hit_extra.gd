class_name BossHitExtra
extends RefCounted
## 맞는 순간(BossHitFx)에 얹는 것 (33): 내려찍은 쪽으로 갈라지는 땅 (AxeSplitFx), 4단계의 한 겹 더, 표시 터짐의 등급 무게. 그림만.


static func after(n: BossHitFx, h: BossHitData, e: Enemy, at: Vector2, radius: float, inner: float, tier: int) -> void:
	if n == null or h == null:
		return
	var more := FxWeightData.data().again(tier)
	if more > 0:
		n.hit(at, radius * FxWeightData.data().again_radius, inner)
	if h.split == null:
		return
	var way := at - e.global_position
	n.add_child(AxeSplitFx.make(h.split, at, way if way.length() > 1.0 else e.attack.aim_dir, radius, more > 0))


## 표시가 터질 때: 친 적의 등급으로 (표시는 strike를 거치지 않아 33 첫 손질에서 빠졌다).
static func mark(h: BossHitData, at: Vector2, radius: float, source: Enemy) -> void:
	var tier := FxWeightData.tier_of(source, source.attack.data) if is_instance_valid(source) and source.attack and source.attack.data else 0
	var w := FxWeightData.data()
	var n := BossHitFx.play(w.hit(h, tier), at, radius)
	if n and w.again(tier) > 0:
		n.hit(at, radius * w.again_radius)


## 달린 길의 붓 한 획 (BossHitData.road): ax = long_axis [처음, 끝, 폭]. 발굽 흙(n)은 그대로 넘겨준다.
static func road(h: BossHitData, ax: Array, tier: int, n: BossHitFx) -> BossHitFx:
	var f := Feedback.instance
	if h.road and f and f.fx:
		var way: Vector2 = (ax[1] as Vector2) - (ax[0] as Vector2)
		ElementStrokeFx.band(f.fx, h.road, ax[0], way, way.length(), float(ax[2]), tier)
	return n


const LANE_PX := 420.0  ## 줄을 긋는 획 하나의 길이쯤 (한 장을 길게 늘이면 널판처럼 보인다, LaneBrush)


## 띠 표시를 붓 획으로 채운다 (BossHitData.road): 획 몇이 맞는 틀부터 줄에 다 그어져 있다. 자리들(spots)은 그대로 넘겨준다.
static func lane(m: BossMarkData, at: Vector2, dir: Vector2, length: float, source: Enemy, spots: PackedVector2Array) -> PackedVector2Array:
	var f := Feedback.instance
	if m.hit.road == null or f == null or f.fx == null:
		return spots
	var tier := FxWeightData.tier_of(source, source.attack.data) if is_instance_valid(source) and source.attack and source.attack.data else 0
	var flip := false
	for p in LaneBrush.parts(at, dir.normalized(), length, LANE_PX):
		var s := ElementStrokeFx.band(f.fx, m.hit.road, p["a"], dir.normalized(), p["len"], m.band_width, tier)
		if s and flip:
			s.uv = Rect2(0, 1, 1, -1)
		flip = not flip
	return spots


## 먼지 (한 겹): 확 밀려나며 가장 밝고, 식으며 넓게 옅어진다. 짙은 그늘을 다 깐 뒤 밝은 것 — 밝은 바닥에서도 덩이로 읽히게.
static func draw_dust(n: BossHitFx) -> void:
	n._strand.clear()
	var d := n.d
	var p := d.palette
	for low: bool in [true, false]:
		for h in n._puffs:
			var k := clampf((n._now - h.w) / d.dust_time, 0.0, 1.0)
			var out := ease(k, 0.22)
			var fade := d.dust_alpha * (1.0 - smoothstep(0.25, 1.0, k))
			for i in (d.dust if k > 0.0 and k < 1.0 else 0):
				var a := TAU * i / d.dust + fposmod(h.x * 0.37 + h.y * 0.21, TAU)
				var far := lerpf(d.from, d.reach, out) * (0.86 + 0.14 * sin(i * 2.4))
				var at := Vector2(h.x, h.y) + Vector2(cos(a), sin(a) * d.squash) * far * h.z
				var px := h.z * d.dust_size * lerpf(0.75, 1.15, out) * (0.8 + 0.2 * sin(i * 3.7))
				var up := h.z * d.dust_rise * out * (0.7 + 0.3 * cos(i * 1.7)) + px * 0.1
				var warm := p.core.lerp(p.hot, 0.45 * (1.0 - smoothstep(0.0, 0.2, k))).lerp(p.body, smoothstep(0.2, 0.8, k))
				n._strand.puff(at + Vector2(0, px * 0.16 if low else -up), px * (lerpf(1.18, 1.34, d.dust_rim) if low else 1.0), Color(p.deep.lerp(p.ink, lerpf(0.35, 1.0, d.dust_rim)), fade * lerpf(0.5, 1.2, d.dust_rim)) if low else Color(warm, fade * 0.62))
	n._strand.flush(n._dust)


## 떨어지는 것(살·창·침·먹비)을 맞기 LEAD초 전부터 떨어뜨려 맞는 틀에 꽂혀 있게 (36, BossHitData.shot_lead). 획의 StrikeLead와 같은 때.
## 그림의 시계만 앞당긴다: 판정·예고는 그대로, 예고가 끊기거나 겨눔이 바뀌면 지운다.
const LEAD := 0.12
const LEAD_ROLL := 0.03  ## 줄: 영웅 곁이 먼저, 끝은 이만큼(초) 늦게
const LEAD_R := 0.5  ## 줄에서 하나의 반지름 ÷ 줄 폭 (맞는 폭과 같게)
const SLIP := 12.0


## 이번 공격에 떨어질 것 [자료, 자리, 반지름, 늦음, 대장 몸] 모두.
static func falls(e: Enemy) -> Array:
	var out: Array = []
	var a := e.attack.data
	if a.leap or PilsalThreat.hides_tell(e.attack):
		return out
	var w := FxWeightData.data()
	var tier := FxWeightData.tier_of(e, a)
	var fx: EnemyFxSet = e.data.attack_fx if e.data else null
	if fx and a.kind == EnemyAttackData.Kind.SLAM and a.radius > 1.0 and EliteBrush.brush(e, a) == null:
		_add(out, w.hit(BossHitFx.pick(e, a, fx) as BossHitData, tier), BossHitFx.spot(e, a, BossHitFx.pick(e, a, fx) as BossHitData), a.radius, tier, e)
	if a.curtain_px > 0.0:
		_add(out, RainCurtain.SPLASH, RainCurtain.spot_of(e), a.curtain_radius, 0)
	var m := BossMark.marks_for(e)
	if m == null or m.hit == null or m.hit.shot_lead <= 0.0 or m.strike_delay > 0.0 or e.get_parent() == null:
		return out
	for c in e.get_parent().get_children():
		var k := c as BossMark
		if k == null or k.source != e or k.struck or k.data != m:
			continue
		if m.shape != BossMarkData.Shape.BAND:
			_add(out, w.hit(m.hit, tier), k.global_position, m.radius, tier)
			continue
		var spots := BossHitFx.along(k.global_position, k.dir, k.band_len(), m.band_width)
		var late := waits(spots, near(e, k.global_position))
		for i in spots.size():
			out.append([m.hit, spots[i], m.band_width * LEAD_R, late[i], null])
	return out


static func _add(out: Array, h: BossHitData, at: Vector2, r: float, tier: int, body: Enemy = null) -> void:
	if h == null or h.shots <= 0 or h.shot_lead <= 0.0:
		return
	out.append([h, at, r, 0.0, body])
	if FxWeightData.data().again(tier) > 0:
		out.append([h, at, r * FxWeightData.data().again_radius, 0.0, body])


## 줄에서 자리마다 늦는 초 (순수): near에 가장 가까운 자리가 먼저.
static func waits(spots: PackedVector2Array, from: Vector2) -> PackedFloat32Array:
	var far := 1.0
	for p in spots:
		far = maxf(far, p.distance_to(from))
	var out := PackedFloat32Array()
	for p in spots:
		out.append(LEAD_ROLL * p.distance_to(from) / far)
	return out


static func near(e: Enemy, or_else: Vector2) -> Vector2:
	var t := MetaRef.valid(e.target) as Node2D if is_instance_valid(e) else null
	return t.global_position if t else or_else


## 예고 시작 (BossHitFx.brace): 떨어질 것이 있는 공격이면 지켜볼 것을 건다. 표시는 아직 안 놓였을 수 있어 자료로만 본다.
static func arm(e: Enemy) -> void:
	var a := e.attack.data
	var m := BossMark.marks_for(e)
	var h := BossHitFx.pick(e, a, e.data.attack_fx) as BossHitData
	if (h and h.shot_lead > 0.0) or (m and m.hit and m.hit.shot_lead > 0.0) or a.curtain_px > 0.0:
		var f := Feedback.instance
		if f and f.fx and f.fx.is_inside_tree():
			f.fx.add_child(Lead.new(e))


## 미리 떨어뜨린 것 [노드, 표]들의 끝: 맞지 않은 것은 거두고, 맞은 것은 표만 지운다.
static func take_back(drops: Array) -> void:
	for k: Array in drops:
		var n := MetaRef.valid(k[0]) as BossHitFx
		if n == null:
			continue
		if not k[1][2] and n._shots.holds(k[1][1], k[1][3]):
			n._shots.drop(k[1][1])
		for i in range(n._fallen.size() - 1, -1, -1):
			if is_same(n._fallen[i], k[1]):
				n._fallen.remove_at(i)
	drops.clear()


## 한 번의 예고를 지켜본다: LEAD초 남으면 떨어뜨리고, 예고가 끝나면 맞지 않은 것(끊김·겨눔이 옮겨 감)을 거두고 사라진다.
class Lead extends Node:
	var _who: WeakRef
	var _serial := 0
	var _on := false
	var _drops: Array = []  # [노드, 표]

	func _init(e: Enemy) -> void:
		_who = weakref(e)
		_serial = e.attack.windup_serial

	func _process(_delta: float) -> void:
		var e := _who.get_ref() as Enemy
		if e == null or e.attack == null or e.health.is_dead() or e.attack.windup_serial != _serial or e.attack.state != EnemyAttack.State.WINDUP:
			_end()
			return
		var left := e.attack.strike_left()
		if _on or left > LEAD:
			return
		_on = true
		for f: Array in BossHitExtra.falls(e):
			var n := BossHitFx.seat(f[0], f[4])
			if n:
				_drops.append([n, n.drop_early(f[1], f[2], LEAD - left - float(f[3]))])

	func _end() -> void:
		BossHitExtra.take_back(_drops)
		set_process(false)
		queue_free()
